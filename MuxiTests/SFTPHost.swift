import Foundation
import Synchronization
@testable import Muxi

/// A host that answers inside the client's own `send`, so every test is a
/// synchronous exchange of encoded packets with no scheduling in it.
final class SFTPHost: Sendable {
    private struct State {
        var packets: [[UInt8]] = []
        var version: UInt32 = 3
        var reply: @Sendable (SFTPPacketType, UInt32, [UInt8]) -> [[UInt8]] = { _, _, _ in [] }
        weak var client: SFTPClient?
    }

    private let state = Mutex(State())
    var sent: [[UInt8]] { state.withLock { $0.packets } }
    var version: UInt32 {
        get { state.withLock { $0.version } }
        set { state.withLock { $0.version = newValue } }
    }
    /// The type, the request id, and the whole packet — a reply that depends on
    /// what was asked for, such as the offset of a read, decodes it from the last.
    var reply: @Sendable (SFTPPacketType, UInt32, [UInt8]) -> [[UInt8]] {
        get { state.withLock { $0.reply } }
        set { state.withLock { $0.reply = newValue } }
    }
    var client: SFTPClient! {
        get { state.withLock { $0.client } }
        set { state.withLock { $0.client = newValue } }
    }

    func send(_ packet: [UInt8]) {
        let (version, reply, client) = state.withLock { state -> (UInt32, @Sendable (SFTPPacketType, UInt32, [UInt8]) -> [[UInt8]], SFTPClient?) in
            state.packets.append(packet)
            return (state.version, state.reply, state.client)
        }
        guard let client else { return }
        var reader = SFTPReader(Array(packet.dropFirst(4)))
        guard let raw = try? reader.uint8(), let type = SFTPPacketType(rawValue: raw) else { return }

        if type == .initialise {
            var writer = SFTPWriter()
            writer.uint32(version)
            client.receive(writer.packet(type: .version))
            return
        }

        guard let id = try? reader.uint32() else { return }
        // Closing is answered by every real host and by this one, so no test leaves
        // the client waiting on one.
        if type == .close {
            client.receive(Self.status(id: id, code: 0))
            return
        }
        reply(type, id, packet).forEach { client.receive($0) }
    }

    // MARK: Packets

    struct Entry {
        var name: String
        var size: UInt64 = 0
        var permissions: UInt32 = 0o100644
        var modified: UInt32 = 0
    }

    static func handle(id: UInt32, handle: String = "h") -> [UInt8] {
        var writer = SFTPWriter()
        writer.uint32(id)
        writer.string(handle)
        return writer.packet(type: .handle)
    }

    static func data(id: UInt32, bytes: [UInt8]) -> [UInt8] {
        var writer = SFTPWriter()
        writer.uint32(id)
        writer.string(bytes)
        return writer.packet(type: .data)
    }

    static func status(id: UInt32, code: UInt32, message: String = "") -> [UInt8] {
        var writer = SFTPWriter()
        writer.uint32(id)
        writer.uint32(code)
        writer.string(message)
        writer.string("")
        return writer.packet(type: .status)
    }

    static func names(id: UInt32, entries: [Entry]) -> [UInt8] {
        var writer = SFTPWriter()
        writer.uint32(id)
        writer.uint32(UInt32(entries.count))
        for entry in entries {
            writer.string(entry.name)
            writer.string("-rw-r--r-- 1 root root \(entry.size) Jan 1 00:00 \(entry.name)")
            attributes(&writer, size: entry.size, permissions: entry.permissions, modified: entry.modified)
        }
        return writer.packet(type: .name)
    }

    static func attributes(id: UInt32, size: UInt64, permissions: UInt32, modified: UInt32) -> [UInt8] {
        var writer = SFTPWriter()
        writer.uint32(id)
        attributes(&writer, size: size, permissions: permissions, modified: modified)
        return writer.packet(type: .attributes)
    }

    private static func attributes(
        _ writer: inout SFTPWriter,
        size: UInt64,
        permissions: UInt32,
        modified: UInt32
    ) {
        writer.uint32(0x1 | 0x4 | 0x8)  // SIZE, PERMISSIONS, ACMODTIME
        writer.uint64(size)
        writer.uint32(permissions)
        writer.uint32(modified)  // atime
        writer.uint32(modified)
    }

    // MARK: Reading what was sent

    /// Past the length, the type, the request id and the handle.
    private static func readBody(_ packet: [UInt8]) -> SFTPReader {
        var reader = SFTPReader(Array(packet.dropFirst(5)))
        _ = try? reader.uint32()
        _ = try? reader.string()
        return reader
    }

    static func readOffset(_ packet: [UInt8]) -> UInt64? {
        var reader = readBody(packet)
        return try? reader.uint64()
    }

    static func readLength(_ packet: [UInt8]) -> UInt32? {
        var reader = readBody(packet)
        _ = try? reader.uint64()
        return try? reader.uint32()
    }

    /// The payload of an `SSH_FXP_WRITE`, which sits where a read's length does.
    static func writtenBytes(_ packet: [UInt8]) -> [UInt8]? {
        var reader = readBody(packet)
        _ = try? reader.uint64()
        return try? reader.string()
    }
}
