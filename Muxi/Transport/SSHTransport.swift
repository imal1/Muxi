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

    init() {
        var continuation: AsyncStream<TransportEvent>.Continuation!
        self.events = AsyncStream { continuation = $0 }
        self.continuation = continuation
    }

    func connect(_ profile: ConnectionProfile, window: TerminalWindowSize) async throws {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 1)
        self.group = group

        let bootstrap = ClientBootstrap(group: group)
            .channelInitializer { channel in
                channel.eventLoop.makeCompletedFuture {
                    let handler = NIOSSHHandler(
                        role: .client(.init(
                            userAuthDelegate: SimplePasswordDelegate(username: profile.username, password: profile.password),
                            serverAuthDelegate: AcceptAllHostKeysDelegate()
                        )),
                        allocator: channel.allocator,
                        inboundChildChannelInitializer: nil
                    )
                    try channel.pipeline.syncOperations.addHandler(handler)
                    try channel.pipeline.syncOperations.addHandler(TransportErrorHandler { [weak self] error in
                        self?.continuation.yield(.disconnected(error))
                    })
                }
            }
            .channelOption(ChannelOptions.socket(SocketOptionLevel(SOL_SOCKET), SO_REUSEADDR), value: 1)
            .channelOption(ChannelOptions.socket(SocketOptionLevel(IPPROTO_TCP), TCP_NODELAY), value: 1)

        let channel = try await bootstrap.connect(host: profile.host, port: profile.port).get()
        rootChannel = channel
        try await openShell(on: channel, profile: profile, window: window)
        continuation.yield(.connected)
    }

    func write(_ bytes: ArraySlice<UInt8>) {
        guard let shellChannel else { return }
        let data = Array(bytes)
        shellChannel.eventLoop.execute {
            var buffer = shellChannel.allocator.buffer(capacity: data.count)
            buffer.writeBytes(data)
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

        let child = try await promise.futureResult.get()
        shellChannel = child

        child.triggerUserOutboundEvent(
            SSHChannelRequestEvent.PseudoTerminalRequest(
                wantReply: false,
                term: profile.term,
                terminalCharacterWidth: window.cols,
                terminalRowHeight: window.rows,
                terminalPixelWidth: 0,
                terminalPixelHeight: 0,
                terminalModes: SSHTerminalModes([:])
            ),
            promise: nil
        )

        for (key, value) in profile.environment {
            child.triggerUserOutboundEvent(
                SSHChannelRequestEvent.EnvironmentRequest(wantReply: false, name: key, value: value),
                promise: nil
            )
        }

        child.triggerUserOutboundEvent(SSHChannelRequestEvent.ShellRequest(wantReply: false), promise: nil)
    }
}

private final class AcceptAllHostKeysDelegate: NIOSSHClientServerAuthenticationDelegate {
    func validateHostKey(hostKey: NIOSSHPublicKey, validationCompletePromise: EventLoopPromise<Void>) {
        validationCompletePromise.succeed(())
    }
}

private final class SSHInboundHandler: ChannelInboundHandler {
    typealias InboundIn = SSHChannelData
    private let onBytes: ([UInt8]) -> Void

    init(onBytes: @escaping ([UInt8]) -> Void) {
        self.onBytes = onBytes
    }

    func channelRead(context: ChannelHandlerContext, data: NIOAny) {
        let payload = unwrapInboundIn(data)
        guard case .byteBuffer(var buffer) = payload.data,
              let bytes = buffer.readBytes(length: buffer.readableBytes),
              !bytes.isEmpty else {
            return
        }
        onBytes(bytes)
    }
}

private final class TransportErrorHandler: ChannelInboundHandler {
    typealias InboundIn = Any
    private let onError: (Error) -> Void

    init(onError: @escaping (Error) -> Void) {
        self.onError = onError
    }

    func errorCaught(context: ChannelHandlerContext, error: Error) {
        onError(error)
        context.close(promise: nil)
    }
}
