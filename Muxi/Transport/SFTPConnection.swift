import Foundation
import NIOCore
import NIOSSH
import NIOTransportServices
import Synchronization

/// An `SFTPClient` on a dedicated `Network.framework` (`NIOTS`) SSH connection
/// sharing `NIOTSEventLoopGroup.singleton` (preserving ADR-0005 while eliminating
/// per-connection event-loop thread creation).
final class SFTPConnection: Sendable {
    private struct ConnectionState {
        var rootChannel: Channel?
        var channel: Channel?
    }

    private let profile: ConnectionProfile
    private let keys: SSHKeyStore
    private let knownHosts: KnownHostStore
    private let state = Mutex(ConnectionState())

    init(profile: ConnectionProfile, keys: SSHKeyStore = .shared, knownHosts: KnownHostStore = .shared) {
        self.profile = profile
        self.keys = keys
        self.knownHosts = knownHosts
    }

    func connect() async throws -> SFTPClient {
        let client = SFTPClient { [weak self] bytes in self?.write(bytes) }
        let (root, authenticated) = try await SSHTransport.openConnection(
            profile: profile,
            group: NIOTSEventLoopGroup.singleton,
            keys: keys,
            knownHosts: knownHosts,
            onEnd: { error in client.fail(error ?? SFTPError.disconnected) }
        )
        state.withLock { $0.rootChannel = root }
        try await authenticated.get()

        let promise = root.eventLoop.makePromise(of: Channel.self)
        root.eventLoop.execute {
            do {
                let sshHandler = try root.pipeline.syncOperations.handler(type: NIOSSHHandler.self)
                sshHandler.createChannel(promise, channelType: .session) { child, _ in
                    child.eventLoop.makeCompletedFuture {
                        try child.pipeline.syncOperations.addHandler(
                            SSHInboundHandler(includesStandardError: false) { bytes in client.receive(bytes) }
                        )
                        try child.pipeline.syncOperations.addHandler(
                            TransportErrorHandler { error in client.fail(error ?? SFTPError.disconnected) }
                        )
                    }
                }
            } catch {
                promise.fail(error)
            }
        }

        let child = try await promise.futureResult.get()
        state.withLock { $0.channel = child }

        let requested = child.eventLoop.makePromise(of: Void.self)
        child.triggerUserOutboundEvent(
            SSHChannelRequestEvent.SubsystemRequest(subsystem: "sftp", wantReply: true),
            promise: requested
        )
        do {
            try await requested.futureResult.get()
        } catch {
            throw SFTPError.subsystemRefused
        }

        try await client.start()
        return client
    }

    func disconnect() {
        let (channel, rootChannel) = state.withLock { state -> (Channel?, Channel?) in
            let snapshot = (state.channel, state.rootChannel)
            state.channel = nil
            state.rootChannel = nil
            return snapshot
        }
        channel?.close(promise: nil)
        rootChannel?.close(promise: nil)
    }

    private func write(_ bytes: [UInt8]) {
        guard let channel = state.withLock({ $0.channel }) else { return }
        channel.eventLoop.execute {
            var buffer = channel.allocator.buffer(capacity: bytes.count)
            buffer.writeBytes(bytes)
            channel.writeAndFlush(SSHChannelData(type: .channel, data: .byteBuffer(buffer)), promise: nil)
        }
    }
}
