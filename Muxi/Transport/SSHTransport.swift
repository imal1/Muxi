import Foundation
import Network
import NIOCore
import NIOSSH
import NIOTransportServices
import Synchronization

final class SSHTransport: TerminalTransport, Sendable {
    private struct ConnectionState {
        var rootChannel: Channel?
        var shellChannel: Channel?
    }

    private enum ResolvedCredential: Sendable {
        case password(username: String, password: String)
        case privateKey(username: String, key: NIOSSHPrivateKey)

        func makeDelegate() -> NIOSSHClientUserAuthenticationDelegate {
            switch self {
            case .password(let username, let password):
                return SimplePasswordDelegate(username: username, password: password)
            case .privateKey(let username, let key):
                return PrivateKeyAuthenticationDelegate(username: username, key: key)
            }
        }
    }

    let events: AsyncStream<TransportEvent>
    private let continuation: AsyncStream<TransportEvent>.Continuation
    private let state = Mutex(ConnectionState())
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
        let (channel, authenticated) = try await Self.openConnection(
            profile: profile,
            group: NIOTSEventLoopGroup.singleton,
            keys: keys,
            knownHosts: knownHosts,
            stage: { [weak self] stage in self?.continuation.yield(.stage(stage)) },
            onEnd: { [weak self] error in self?.continuation.yield(.disconnected(error)) }
        )
        state.withLock { $0.rootChannel = channel }
        try await authenticated.get()
        try await openShell(on: channel, profile: profile, window: window)
        continuation.yield(.connected)
    }

    /// Opens an SSH connection over Apple's native `Network.framework` (`NIOTS`)
    /// sharing `NIOTSEventLoopGroup.singleton` for Happy Eyeballs IPv4/IPv6 racing,
    /// Wi-Fi/5G mobility, VPN/system-proxy awareness, and minimal thread overhead.
    static func openConnection(
        profile: ConnectionProfile,
        group: NIOTSEventLoopGroup = .singleton,
        keys: SSHKeyStore,
        knownHosts: KnownHostStore,
        stage: @escaping @Sendable (String) -> Void = { _ in },
        onEnd: @escaping @Sendable (Error?) -> Void
    ) async throws -> (Channel, EventLoopFuture<Void>) {
        let credential = try resolveCredential(for: profile, keys: keys)
        let isHostname = (try? SocketAddress(ipAddress: profile.host, port: profile.port)) == nil
        let authenticated = group.next().makePromise(of: Void.self)

        let tcpOptions = NWProtocolTCP.Options()
        tcpOptions.noDelay = true
        tcpOptions.enableKeepalive = true
        tcpOptions.keepaliveIdle = 30
        tcpOptions.connectionTimeout = 15

        let bootstrap = NIOTSConnectionBootstrap(group: group)
            .tcpOptions(tcpOptions)
            .channelOption(NIOTSChannelOptions.waitForActivity, value: false)
            .channelInitializer { channel in
                channel.eventLoop.makeCompletedFuture {
                    let handler = NIOSSHHandler(
                        role: .client(.init(
                            userAuthDelegate: ProfileAuthentication(delegate: credential.makeDelegate()),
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

        let channel: Channel
        do {
            channel = try await bootstrap.connect(host: profile.host, port: profile.port).get()
        } catch {
            authenticated.fail(error)
            throw error
        }
        if isHostname {
            stage("Name resolved")
        }
        stage("TCP established")
        return (channel, authenticated.futureResult)
    }

    /// Password or key, decided before a socket is opened so a profile pointing at
    /// a key that is no longer in the Keychain fails with a sentence about the key
    /// rather than as a refused authentication.
    private static func resolveCredential(
        for profile: ConnectionProfile,
        keys: SSHKeyStore
    ) throws -> ResolvedCredential {
        switch profile.credential {
        case .password:
            return .password(username: profile.username, password: profile.password)
        case .privateKey:
            guard let id = profile.keyID else { throw SSHTransportError.keyMissing }
            do {
                let key = try keys.privateKey(id)
                return .privateKey(username: profile.username, key: key)
            } catch SSHKeyStoreError.missing {
                throw SSHTransportError.keyMissing
            }
        case .agent:
            throw SSHTransportError.credentialUnsupported(profile.credential.label)
        }
    }

    /// Nil when the host is already an IP literal; resolves hostnames off the cooperative pool.
    static func resolve(host: String, port: Int) async throws -> SocketAddress? {
        if (try? SocketAddress(ipAddress: host, port: port)) != nil { return nil }
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global().async {
                continuation.resume(with: Result {
                    try SocketAddress.makeAddressResolvingHost(host, port: port)
                })
            }
        }
    }

    func write(_ bytes: [UInt8]) {
        guard let shellChannel = state.withLock({ $0.shellChannel }) else { return }
        shellChannel.eventLoop.execute {
            var buffer = shellChannel.allocator.buffer(capacity: bytes.count)
            buffer.writeBytes(bytes)
            shellChannel.writeAndFlush(SSHChannelData(type: .channel, data: .byteBuffer(buffer)), promise: nil)
        }
    }

    func resize(_ window: TerminalWindowSize) {
        guard let shellChannel = state.withLock({ $0.shellChannel }) else { return }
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
        guard let rootChannel = state.withLock({ $0.rootChannel }) else { throw SSHTransportError.notConnected }
        let promise = rootChannel.eventLoop.makePromise(of: Channel.self)
        let output = CollectedOutput()

        rootChannel.eventLoop.execute {
            do {
                let sshHandler = try rootChannel.pipeline.syncOperations.handler(type: NIOSSHHandler.self)
                sshHandler.createChannel(promise, channelType: .session) { childChannel, _ in
                    childChannel.eventLoop.makeCompletedFuture {
                        try childChannel.pipeline.syncOperations.addHandler(SSHInboundHandler { bytes in
                            output.append(bytes)
                        })
                    }
                }
            } catch {
                promise.fail(error)
            }
        }

        let child = try await promise.futureResult.get()
        try await request(
            SSHChannelRequestEvent.ExecRequest(command: command, wantReply: true),
            on: child,
            failure: .execRefused
        )

        let deadline = child.eventLoop.scheduleTask(in: .seconds(5)) { child.close(promise: nil) }
        try? await child.closeFuture.get()
        deadline.cancel()
        return output.text
    }

    func disconnect() {
        let (shellChannel, rootChannel) = state.withLock { state -> (Channel?, Channel?) in
            let snapshot = (state.shellChannel, state.rootChannel)
            state.shellChannel = nil
            state.rootChannel = nil
            return snapshot
        }
        shellChannel?.close(promise: nil)
        let continuation = self.continuation
        if let rootChannel {
            rootChannel.close().whenComplete { _ in
                continuation.yield(.disconnected(nil))
            }
        } else {
            continuation.yield(.disconnected(nil))
        }
    }

    private func openShell(on channel: Channel, profile: ConnectionProfile, window: TerminalWindowSize) async throws {
        let promise = channel.eventLoop.makePromise(of: Channel.self)
        let continuation = self.continuation

        channel.eventLoop.execute {
            do {
                let sshHandler = try channel.pipeline.syncOperations.handler(type: NIOSSHHandler.self)
                sshHandler.createChannel(promise, channelType: .session) { childChannel, _ in
                    childChannel.eventLoop.makeCompletedFuture {
                        try childChannel.pipeline.syncOperations.addHandler(SSHInboundHandler { bytes in
                            continuation.yield(.data(bytes))
                        })
                        try childChannel.pipeline.syncOperations.addHandler(TransportErrorHandler { error in
                            continuation.yield(.disconnected(error))
                        })
                    }
                }
            } catch {
                promise.fail(error)
            }
        }

        let child = try await promise.futureResult.get()
        state.withLock { $0.shellChannel = child }
        continuation.yield(.stage("Authentication complete"))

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

    private func request<Event: Sendable>(_ event: Event, on channel: Channel, failure: SSHTransportError) async throws {
        let promise = channel.eventLoop.makePromise(of: Void.self)
        channel.triggerUserOutboundEvent(event, promise: promise)
        do {
            try await promise.futureResult.get()
        } catch {
            throw failure
        }
    }
}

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

enum SSHTransportError: LocalizedError, Equatable, Sendable {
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

private final class CollectedOutput: Sendable {
    private let bytes = Mutex<[UInt8]>([])

    func append(_ more: [UInt8]) {
        bytes.withLock { $0.append(contentsOf: more) }
    }

    var text: String {
        bytes.withLock { String(decoding: $0, as: UTF8.self) }
    }
}

final class SSHInboundHandler: ChannelInboundHandler {
    typealias InboundIn = SSHChannelData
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
        authentication?.fail(ChannelError.eof)
    }

    private func end(_ error: Error?) {
        if let authentication {
            authentication.fail(error ?? ChannelError.eof)
        } else {
            onEnd?(error)
        }
        authentication = nil
        onEnd = nil
    }
}
