import CryptoKit
import Foundation
import NIOCore
import NIOPosix
import NIOSSH
import Synchronization

/// Each test binds an ephemeral loopback port with its own host key. No request
/// runs a process or reads the machine's shell, SSH configuration or filesystem.
final class LoopbackSSHServer: Sendable {
    static let username = "tester"
    static let password = "muxitest"
    let host: String
    let port: Int
    var hostKey: NIOSSHPrivateKey { log.hostKey }
    private let group = MultiThreadedEventLoopGroup(numberOfThreads: 1)
    private let listener: Channel
    private let log = Transcript()

    func rotateHostKey() {
        log.rotateHostKey()
    }

    enum PasswordPolicy {
        case closeOnRejection
        case allowRetry
        case withholdReply
    }

    struct Events: Sendable {
        var terminal: String?
        var shellCount = 0
        var environment: [String: String] = [:]
        var size: [Int] = []
        var input = [UInt8]()
        var commands = [String]()
        var upload = [UInt8]()
        var passwordAttempts = 0
        var rejectedPasswords = 0
    }

    fileprivate final class Transcript: Sendable {
        private struct State {
            var events = Events()
            var hostKey = NIOSSHPrivateKey(ed25519Key: Curve25519.Signing.PrivateKey())
            weak var shell: Channel?
        }

        private let state = Mutex(State())

        var snapshot: Events { state.withLock { $0.events } }
        var hostKey: NIOSSHPrivateKey { state.withLock { $0.hostKey } }
        func rotateHostKey() {
            state.withLock { $0.hostKey = NIOSSHPrivateKey(ed25519Key: Curve25519.Signing.PrivateKey()) }
        }
        func update(_ change: (inout Events) -> Void) { state.withLock { change(&$0.events) } }
        func opened(_ channel: Channel) {
            state.withLock {
                $0.shell = channel
                $0.events.shellCount += 1
            }
        }
        var currentShell: Channel? { state.withLock { $0.shell } }
    }

    var events: Events { log.snapshot }

    func closeShell() async throws {
        guard let shell = log.currentShell else { throw ChannelError.ioOnClosedChannel }
        try await shell.close().get()
    }

    init(authorizedKey: NIOSSHPublicKey? = nil, passwordPolicy: PasswordPolicy = .closeOnRejection,
         namedLoopback: Bool = false) async throws {
        host = namedLoopback ? "localhost" : "127.0.0.1"
        let bootstrap = ServerBootstrap(group: group).childChannelInitializer { [log] channel in
            channel.eventLoop.makeCompletedFuture {
                let currentKey = log.hostKey
                let auth = Auth(key: authorizedKey) { accepted, promise in
                    log.update { $0.passwordAttempts += 1 }
                    if passwordPolicy == .withholdReply {
                        // Leave authentication in progress until the client cancels.
                        channel.closeFuture.whenComplete { _ in promise.fail(ChannelError.eof) }
                        return
                    }
                    if !accepted { log.update { $0.rejectedPasswords += 1 } }
                    promise.succeed(accepted ? .success : .failure)
                    if !accepted, passwordPolicy == .closeOnRejection {
                        channel.eventLoop.execute { channel.close(promise: nil) }
                    }
                }
                let handler = NIOSSHHandler(
                    role: .server(.init(hostKeys: [currentKey], userAuthDelegate: auth)),
                    allocator: channel.allocator
                ) { child, kind in
                    child.eventLoop.makeCompletedFuture {
                        guard kind == .session else { throw ChannelError.operationUnsupported }
                        try child.pipeline.syncOperations.addHandler(Endpoint(log: log))
                    }
                }
                try channel.pipeline.syncOperations.addHandler(handler)
            }
        }
        do {
            listener = try await bootstrap.bind(host: host, port: 0).get()
            guard let assigned = listener.localAddress?.port else { throw ChannelError.ioOnClosedChannel }
            port = assigned
        } catch {
            try? await group.shutdownGracefully()
            throw error
        }
    }

    func stop() async throws {
        try await listener.close().get()
        try await group.shutdownGracefully()
    }

    private final class Auth: NIOSSHServerUserAuthenticationDelegate {
        let key: NIOSSHPublicKey?
        let respondToPassword: (Bool, EventLoopPromise<NIOSSHUserAuthenticationOutcome>) -> Void
        init(key: NIOSSHPublicKey?,
             respondToPassword: @escaping (Bool, EventLoopPromise<NIOSSHUserAuthenticationOutcome>) -> Void) {
            self.key = key
            self.respondToPassword = respondToPassword
        }
        var supportedAuthenticationMethods: NIOSSHAvailableUserAuthenticationMethods {
            key == nil ? .password : .publicKey
        }

        func requestReceived(
            request: NIOSSHUserAuthenticationRequest,
            responsePromise: EventLoopPromise<NIOSSHUserAuthenticationOutcome>
        ) {
            let validUser = request.username == LoopbackSSHServer.username
            switch request.request {
            case .password(let supplied):
                respondToPassword(validUser && key == nil && supplied.password == LoopbackSSHServer.password, responsePromise)
            case .publicKey(let supplied):
                responsePromise.succeed(validUser && supplied.publicKey == key ? .success : .failure)
            default:
                responsePromise.succeed(.failure)
            }
        }
    }
}

private final class Endpoint: ChannelInboundHandler {
    typealias InboundIn = SSHChannelData
    typealias OutboundOut = SSHChannelData
    let log: LoopbackSSHServer.Transcript
    var sftp: SFTPFixture?

    init(log: LoopbackSSHServer.Transcript) { self.log = log }

    func userInboundEventTriggered(context: ChannelHandlerContext, event: Any) {
        let channel = context.channel
        switch event {
        case let request as SSHChannelRequestEvent.PseudoTerminalRequest:
            log.update {
                $0.terminal = request.term
                $0.size = [request.terminalCharacterWidth, request.terminalRowHeight]
            }
            channel.triggerUserOutboundEvent(ChannelSuccessEvent(), promise: nil)
        case let request as SSHChannelRequestEvent.EnvironmentRequest:
            log.update { $0.environment[request.name] = request.value }
        case let request as SSHChannelRequestEvent.WindowChangeRequest:
            log.update { $0.size = [request.terminalCharacterWidth, request.terminalRowHeight] }
        case is SSHChannelRequestEvent.ShellRequest:
            log.opened(channel)
            channel.triggerUserOutboundEvent(ChannelSuccessEvent(), promise: nil)
            let greeting = "\u{1b}]2;/home/tester\u{7}\u{1b}[?2004h\u{1b}[32mready\u{1b}[0m\r\n$ "
            write(ByteBuffer(string: greeting), to: context)
        case let request as SSHChannelRequestEvent.ExecRequest:
            log.update { $0.commands.append(request.command) }
            channel.triggerUserOutboundEvent(ChannelSuccessEvent(), promise: nil)
            let output = request.command.hasPrefix("tmux list-windows") ? "3\n" : "reply\n"
            write(ByteBuffer(string: output), to: context)
            channel.close(promise: nil)
        case let request as SSHChannelRequestEvent.SubsystemRequest where request.subsystem == "sftp":
            sftp = SFTPFixture()
            channel.triggerUserOutboundEvent(ChannelSuccessEvent(), promise: nil)
            // The binary decoder must never see a diagnostic on stderr.
            write(ByteBuffer(string: "test banner\n"), to: context, diagnostic: true)
        default:
            context.fireUserInboundEventTriggered(event)
        }
    }

    func channelRead(context: ChannelHandlerContext, data: NIOAny) {
        guard case .byteBuffer(let buffer) = unwrapInboundIn(data).data else { return }
        if let sftp {
            sftp.receive(buffer, uploaded: { bytes in
                self.log.update { $0.upload += bytes }
            }, reply: { self.write($0, to: context) })
        } else {
            log.update { $0.input += buffer.readableBytesView }
            write(buffer, to: context)
        }
    }

    private func write(_ buffer: ByteBuffer, to context: ChannelHandlerContext, diagnostic: Bool = false) {
        let payload = SSHChannelData(type: diagnostic ? .stdErr : .channel, data: .byteBuffer(buffer))
        context.writeAndFlush(wrapOutboundOut(payload), promise: nil)
    }
}
