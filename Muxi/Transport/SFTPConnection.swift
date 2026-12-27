import Foundation
import NIOCore
import NIOPosix
import NIOSSH

/// An `SFTPClient` on a real SSH connection of its own.
///
/// Its own, rather than the Session's: a NIO child channel belongs to the
/// connection that opened it, and `SSHTransport` gives no way to hand one out
/// without making the terminal's connection an object other screens hold. See
/// ADR-0005 for why the design's "transfers ride the same connection" is not what
/// ships. The cost is a second authentication, which for a key means a second
/// Face ID check.
final class SFTPConnection {
    private let profile: ConnectionProfile
    private let keys: SSHKeyStore
    private let knownHosts: KnownHostStore
    private var group: EventLoopGroup?
    private var rootChannel: Channel?
    private var channel: Channel?

    init(profile: ConnectionProfile, keys: SSHKeyStore = .shared, knownHosts: KnownHostStore = .shared) {
        self.profile = profile
        self.keys = keys
        self.knownHosts = knownHosts
    }

    func connect() async throws -> SFTPClient {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 1)
        self.group = group

        let client = SFTPClient { [weak self] bytes in self?.write(bytes) }
        let (root, authenticated) = try await SSHTransport.openConnection(
            profile: profile,
            group: group,
            keys: keys,
            knownHosts: knownHosts,
            onEnd: { error in client.fail(error ?? SFTPError.disconnected) }
        )
        rootChannel = root
        try await authenticated.get()

        let sshHandler = try await root.pipeline.handler(type: NIOSSHHandler.self).get()
        let promise = root.eventLoop.makePromise(of: Channel.self)
        // On the event loop: `createChannel` reads the handler's own channel to
        // open the child, and the connection is only authenticated by the time it
        // does.
        root.eventLoop.execute {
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
        }

        let child = try await promise.futureResult.get()
        channel = child

        // A host with no sftp subsystem refuses here, which is the one place the
        // difference between "no SFTP" and "no connection" can still be told.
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
        channel?.close(promise: nil)
        rootChannel?.close(promise: nil)
        group?.shutdownGracefully { _ in }
        channel = nil
        rootChannel = nil
        group = nil
    }

    private func write(_ bytes: [UInt8]) {
        guard let channel else { return }
        channel.eventLoop.execute {
            var buffer = channel.allocator.buffer(capacity: bytes.count)
            buffer.writeBytes(bytes)
            channel.writeAndFlush(SSHChannelData(type: .channel, data: .byteBuffer(buffer)), promise: nil)
        }
    }
}
