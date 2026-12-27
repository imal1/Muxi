import Foundation
import NIOCore
import NIOPosix
import NIOSSH

final class SSHTransport: TerminalTransport {
    let events: AsyncStream<TransportEvent>
    private let continuation: AsyncStream<TransportEvent>.Continuation
    private var group: EventLoopGroup?
    private var rootChannel: Channel?
    private var shellChannel: Channel?
    private let knownHosts: KnownHostStore
    private let keys: SSHKeyStore

    init(knownHosts: KnownHostStore = .shared, keys: SSHKeyStore = .shared) {
        self.knownHosts = knownHosts
        self.keys = keys
        var continuation: AsyncStream<TransportEvent>.Continuation!
        self.events = AsyncStream { continuation = $0 }
        self.continuation = continuation
    }

    func connect(_ profile: ConnectionProfile, window: TerminalWindowSize) async throws {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 1)
        self.group = group

        let (channel, authenticated) = try await Self.openConnection(
            profile: profile,
            group: group,
            keys: keys,
            knownHosts: knownHosts,
            stage: { [weak self] stage in self?.continuation.yield(.stage(stage)) },
            onEnd: { [weak self] error in self?.continuation.yield(.disconnected(error)) }
        )
        rootChannel = channel
        try await authenticated.get()
        try await openShell(on: channel, profile: profile, window: window)
        continuation.yield(.connected)
    }

    /// Give both terminal and SFTP a channel they can close while waiting for
    /// login. Opening a child too early would turn a login error into a generic
    /// EOF when NIOSSH drains its queue of pending channels.
    static func openConnection(
        profile: ConnectionProfile,
        group: EventLoopGroup,
        keys: SSHKeyStore,
        knownHosts: KnownHostStore,
        stage: @escaping (String) -> Void = { _ in },
        onEnd: @escaping (Error?) -> Void
    ) async throws -> (Channel, EventLoopFuture<Void>) {
        let authDelegate = try authenticationDelegate(for: profile, keys: keys)
        let address = try await resolve(host: profile.host, port: profile.port)
        let authenticated = group.next().makePromise(of: Void.self)

        let bootstrap = ClientBootstrap(group: group)
            .channelInitializer { channel in
                channel.eventLoop.makeCompletedFuture {
                    let handler = NIOSSHHandler(
                        role: .client(.init(
                            userAuthDelegate: ProfileAuthentication(delegate: authDelegate),
                            serverAuthDelegate: KnownHostsAuthenticationDelegate(
                                host: profile.host,
                                port: profile.port,
                                store: knownHosts
                            )
                        )),
                        allocator: channel.allocator,
                        inboundChildChannelInitializer: nil
                    )
                    try channel.pipeline.syncOperations.addHandler(handler)
                    try channel.pipeline.syncOperations.addHandler(
                        TransportErrorHandler(authentication: authenticated, onEnd: onEnd)
                    )
                }
            }
            .channelOption(ChannelOptions.socket(SocketOptionLevel(SOL_SOCKET), SO_REUSEADDR), value: 1)
            .channelOption(ChannelOptions.socket(SocketOptionLevel(IPPROTO_TCP), TCP_NODELAY), value: 1)

        let channel: Channel
        do {
            if let address {
                stage("Name resolved")
                channel = try await bootstrap.connect(to: address).get()
            } else {
                channel = try await bootstrap.connect(host: profile.host, port: profile.port).get()
            }
        } catch {
            authenticated.fail(error)
            throw error
        }
        stage("TCP established")
        return (channel, authenticated.futureResult)
    }

    /// Password or key, decided before a socket is opened so a profile pointing at
    /// a key that is no longer in the Keychain fails with a sentence about the key
    /// rather than as a refused authentication.
    private static func authenticationDelegate(
        for profile: ConnectionProfile,
        keys: SSHKeyStore
    ) throws -> NIOSSHClientUserAuthenticationDelegate {
        switch profile.credential {
        case .password:
            return SimplePasswordDelegate(username: profile.username, password: profile.password)
        case .privateKey:
            guard let id = profile.keyID else { throw SSHTransportError.keyMissing }
            do {
                // Reading the key is where the Keychain asks for Face ID, so a
                // refused check stops the connection here, before a socket, with
                // the store's own sentence about why.
                let key = try keys.privateKey(id)
                return PrivateKeyAuthenticationDelegate(username: profile.username, key: key)
            } catch SSHKeyStoreError.missing {
                throw SSHTransportError.keyMissing
            }
        case .agent:
            throw SSHTransportError.credentialUnsupported(profile.credential.label)
        }
    }

    /// Nil when the host is already an address and there is nothing to resolve.
    ///
    /// The connecting screen shows name resolution as its own stage, which means
    /// somebody has to be able to see it finish; `ClientBootstrap.connect(host:)`
    /// resolves privately. The cost of doing it here is that the connection loses
    /// NIO's happy-eyeballs racing between the A and AAAA answers — it takes the
    /// first address `getaddrinfo` returns and connects to that one.
    static func resolve(host: String, port: Int) async throws -> SocketAddress? {
        if (try? SocketAddress(ipAddress: host, port: port)) != nil { return nil }
        return try await withCheckedThrowingContinuation { continuation in
            // `makeAddressResolvingHost` is a blocking `getaddrinfo`, so it must
            // not run on the cooperative pool.
            DispatchQueue.global().async {
                continuation.resume(with: Result {
                    try SocketAddress.makeAddressResolvingHost(host, port: port)
                })
            }
        }
    }

    func write(_ bytes: [UInt8]) {
        guard let shellChannel else { return }
        shellChannel.eventLoop.execute {
            var buffer = shellChannel.allocator.buffer(capacity: bytes.count)
            buffer.writeBytes(bytes)
            shellChannel.writeAndFlush(SSHChannelData(type: .channel, data: .byteBuffer(buffer)), promise: nil)
        }
    }

    func resize(_ window: TerminalWindowSize) {
        guard let shellChannel else { return }
        shellChannel.eventLoop.execute {
            shellChannel.triggerUserOutboundEvent(
                SSHChannelRequestEvent.WindowChangeRequest(
                    terminalCharacterWidth: window.cols,
                    terminalRowHeight: window.rows,
                    terminalPixelWidth: 0,
                    terminalPixelHeight: 0
                ),
                promise: nil
            )
        }
    }

    func run(_ command: String) async throws -> String {
        guard let rootChannel else { throw SSHTransportError.notConnected }
        let sshHandler = try await rootChannel.pipeline.handler(type: NIOSSHHandler.self).get()
        let promise = rootChannel.eventLoop.makePromise(of: Channel.self)
        let output = CollectedOutput()

        // On the event loop: once the connection is authenticated `createChannel`
        // opens the channel there and then, and it reads the handler's own channel
        // to do it — off the loop that is a trap, not an error.
        rootChannel.eventLoop.execute {
            sshHandler.createChannel(promise, channelType: .session) { childChannel, _ in
                childChannel.eventLoop.makeCompletedFuture {
                    try childChannel.pipeline.syncOperations.addHandler(SSHInboundHandler { bytes in
                        output.append(bytes)
                    })
                }
            }
        }

        let child = try await promise.futureResult.get()
        try await request(
            SSHChannelRequestEvent.ExecRequest(command: command, wantReply: true),
            on: child,
            failure: .execRefused
        )

        // The remote closes the channel when the command exits. A host that does
        // not must not hold this call open: the caller wants an answer or nothing,
        // and nothing is a legitimate answer here.
        let deadline = child.eventLoop.scheduleTask(in: .seconds(5)) { child.close(promise: nil) }
        try? await child.closeFuture.get()
        deadline.cancel()
        return output.text
    }

    func disconnect() {
        shellChannel?.close(promise: nil)
        rootChannel?.close(promise: nil)
        group?.shutdownGracefully { [weak self] _ in
            self?.continuation.yield(.disconnected(nil))
        }
        shellChannel = nil
        rootChannel = nil
        group = nil
    }

    private func openShell(on channel: Channel, profile: ConnectionProfile, window: TerminalWindowSize) async throws {
        let sshHandler = try await channel.pipeline.handler(type: NIOSSHHandler.self).get()
        let promise = channel.eventLoop.makePromise(of: Channel.self)

        channel.eventLoop.execute {
            sshHandler.createChannel(promise, channelType: .session) { [weak self] childChannel, _ in
                childChannel.eventLoop.makeCompletedFuture {
                    try childChannel.pipeline.syncOperations.addHandler(SSHInboundHandler { [weak self] bytes in
                        self?.continuation.yield(.data(bytes))
                    })
                    try childChannel.pipeline.syncOperations.addHandler(TransportErrorHandler { [weak self] error in
                        self?.continuation.yield(.disconnected(error))
                    })
                }
            }
        }

        let child = try await promise.futureResult.get()
        shellChannel = child
        continuation.yield(.stage("Authentication complete"))

        // A refused pseudo-terminal or shell is fatal to a terminal, so both are
        // sent expecting a reply and awaited. Environment requests are the one
        // case where no reply is genuinely fine: servers routinely reject
        // variables they do not allow and the shell still works.
        try await request(
            SSHChannelRequestEvent.PseudoTerminalRequest(
                wantReply: true,
                term: profile.term,
                terminalCharacterWidth: window.cols,
                terminalRowHeight: window.rows,
                terminalPixelWidth: 0,
                terminalPixelHeight: 0,
                terminalModes: SSHTerminalModes([:])
            ),
            on: child,
            failure: .pseudoTerminalRefused
        )

        for (key, value) in profile.environment {
            child.triggerUserOutboundEvent(
                SSHChannelRequestEvent.EnvironmentRequest(wantReply: false, name: key, value: value),
                promise: nil
            )
        }

        try await request(
            SSHChannelRequestEvent.ShellRequest(wantReply: true),
            on: child,
            failure: .shellRefused
        )
        continuation.yield(.stage("Shell open"))
    }

    private func request(_ event: Any, on channel: Channel, failure: SSHTransportError) async throws {
        let promise = channel.eventLoop.makePromise(of: Void.self)
        channel.triggerUserOutboundEvent(event, promise: promise)
        do {
            try await promise.futureResult.get()
        } catch {
            throw failure
        }
    }
}

/// Each profile has a single credential. A nil offer leaves NIOSSH waiting
/// indefinitely if the server permits another attempt. Fail that challenge
/// explicitly so the caller can ask the user for new credentials.
private struct ProfileAuthentication: NIOSSHClientUserAuthenticationDelegate {
    let delegate: NIOSSHClientUserAuthenticationDelegate

    func nextAuthenticationType(
        availableMethods: NIOSSHAvailableUserAuthenticationMethods,
        nextChallengePromise: EventLoopPromise<NIOSSHUserAuthenticationOffer?>
    ) {
        let offer = nextChallengePromise.futureResult.eventLoop.makePromise(of: NIOSSHUserAuthenticationOffer?.self)
        delegate.nextAuthenticationType(availableMethods: availableMethods, nextChallengePromise: offer)
        offer.futureResult.flatMapThrowing { proposal in
            guard proposal != nil else {
                throw SSHTransportError.authenticationRefused(passwordAllowed: availableMethods.contains(.password))
            }
            return proposal
        }.cascade(to: nextChallengePromise)
    }
}

enum SSHTransportError: LocalizedError {
    case authenticationRefused(passwordAllowed: Bool)
    case pseudoTerminalRefused
    case shellRefused
    case execRefused
    case notConnected
    case keyMissing
    case credentialUnsupported(String)
    case hostKeyChanged(expected: String, actual: String)

    var errorDescription: String? {
        switch self {
        case .authenticationRefused(let passwordAllowed):
            return passwordAllowed
                ? "The host refused these credentials. It accepts a password for this account."
                : "The host refused these credentials."
        case .pseudoTerminalRefused:
            return "The host refused to allocate a terminal."
        case .shellRefused:
            return "The host refused to start a shell."
        case .execRefused:
            return "The host refused to run the command."
        case .notConnected:
            return "There is no connection to run the command on."
        case .keyMissing:
            return "This profile authenticates with a key that is no longer stored on this device. Choose another key, or switch it back to a password."
        case .credentialUnsupported(let kind):
            return "\(kind) authentication is not built yet."
        case .hostKeyChanged(let expected, let actual):
            return """
            This host's key has changed. It was \(expected) and is now \(actual). \
            Someone may be answering in its place. Remove the stored key from \
            Known hosts only if you know why it changed.
            """
        }
    }
}

/// Gathers what a one-shot command wrote. Filled on the event loop and read once
/// the channel has closed, so the lock is what makes the handover legal rather
/// than merely likely.
private final class CollectedOutput {
    private let lock = NSLock()
    private var bytes: [UInt8] = []

    func append(_ more: [UInt8]) {
        lock.lock()
        defer { lock.unlock() }
        bytes.append(contentsOf: more)
    }

    var text: String {
        lock.lock()
        defer { lock.unlock() }
        return String(decoding: bytes, as: UTF8.self)
    }
}

final class SSHInboundHandler: ChannelInboundHandler {
    typealias InboundIn = SSHChannelData
    /// A shell's diagnostics belong on the screen with the rest of its output. A
    /// protocol's do not: a warning printed by the host's login scripts would be
    /// read as SFTP and end the conversation.
    private let includesStandardError: Bool
    private let onBytes: ([UInt8]) -> Void

    init(includesStandardError: Bool = true, onBytes: @escaping ([UInt8]) -> Void) {
        self.includesStandardError = includesStandardError
        self.onBytes = onBytes
    }

    func channelRead(context: ChannelHandlerContext, data: NIOAny) {
        let payload = unwrapInboundIn(data)
        guard includesStandardError || payload.type == .channel else { return }
        guard case .byteBuffer(var buffer) = payload.data,
              let bytes = buffer.readBytes(length: buffer.readableBytes),
              !bytes.isEmpty else {
            return
        }
        onBytes(bytes)
    }
}

/// Reports the link ending, however it ends. A host that closes the connection
/// cleanly raises no error at all, so without the inactive case the screen would
/// go on claiming to be connected to a shell that is gone.
final class TransportErrorHandler: ChannelInboundHandler {
    typealias InboundIn = Any
    private var authentication: EventLoopPromise<Void>?
    private var onEnd: ((Error?) -> Void)?

    init(authentication: EventLoopPromise<Void>? = nil, onEnd: @escaping (Error?) -> Void) {
        self.authentication = authentication
        self.onEnd = onEnd
    }

    func userInboundEventTriggered(context: ChannelHandlerContext, event: Any) {
        if event is UserAuthSuccessEvent {
            authentication?.succeed(())
            authentication = nil
        }
        context.fireUserInboundEventTriggered(event)
    }

    func errorCaught(context: ChannelHandlerContext, error: Error) {
        end(error)
        context.close(promise: nil)
    }

    func channelInactive(context: ChannelHandlerContext) {
        end(nil)
        context.fireChannelInactive()
    }

    func handlerRemoved(context: ChannelHandlerContext) {
        // NIOSSH consumes the parent channelInactive. A local cancellation
        // or a peer closing mid-login must still release the waiting caller.
        authentication?.fail(ChannelError.eof)
    }

    private func end(_ error: Error?) {
        // A login failure belongs to connect(). Its following channelInactive
        // must not replace the failure screen with a disconnected terminal.
        if let authentication {
            authentication.fail(error ?? ChannelError.eof)
        } else {
            onEnd?(error)
        }
        authentication = nil
        onEnd = nil
    }
}
