import XCTest
@testable import Muxi

final class SFTPClientTests: XCTestCase {
    private var host: SFTPHost!
    private var client: SFTPClient!

    override func setUp() {
        super.setUp()
        host = SFTPHost()
        client = SFTPClient { [host] bytes in host?.send(bytes) }
        host.client = client
    }

    // MARK: Negotiation

    func testVersionThreeIsAskedForBeforeAnythingElse() async throws {
        try await client.start()
        XCTAssertEqual(host.sent.first, [0, 0, 0, 5, 1, 0, 0, 0, 3])
    }

    func testAHostSpeakingAnotherVersionIsRefused() async throws {
        host.version = 6
        do {
            try await client.start()
            XCTFail("a version this client cannot read must not be accepted")
        } catch {
            XCTAssertEqual(error as? SFTPError, .unsupportedVersion(6))
        }
    }

    // MARK: Listing

    func testAListingSpansAsManyReaddirPacketsAsTheHostSends() async throws {
        try await client.start()

        var readdirs = 0
        host.reply = { type, id in
            switch type {
            case .opendir:
                return [SFTPHost.handle(id: id)]
            case .readdir:
                readdirs += 1
                switch readdirs {
                case 1:
                    return [SFTPHost.names(id: id, entries: [
                        SFTPHost.Entry(name: ".", permissions: 0o040755),
                        SFTPHost.Entry(name: "..", permissions: 0o040755),
                        SFTPHost.Entry(name: "with space.log", size: 12, modified: 1_700_000_000),
                    ])]
                case 2:
                    return [SFTPHost.names(id: id, entries: [
                        SFTPHost.Entry(name: "line\nbreak", size: 3),
                        SFTPHost.Entry(name: "文件.txt", size: 9),
                        SFTPHost.Entry(name: "logs", permissions: 0o040755),
                    ])]
                default:
                    return [SFTPHost.status(id: id, code: 1)]
                }
            default:
                return []
            }
        }

        let entries = try await client.list("/srv")

        XCTAssertEqual(entries.map(\.name), ["with space.log", "line\nbreak", "文件.txt", "logs"])
        XCTAssertEqual(entries.map(\.size), [12, 3, 9, 0])
        XCTAssertEqual(entries.map(\.isDirectory), [false, false, false, true])
        XCTAssertEqual(entries.first?.modified, Date(timeIntervalSince1970: 1_700_000_000))
        XCTAssertEqual(readdirs, 3, "the client must keep asking until the host says EOF")
    }

    func testAListingThatTheHostRefusesIsAnErrorRatherThanAnEmptyDirectory() async throws {
        try await client.start()
        host.reply = { _, id in [SFTPHost.status(id: id, code: 3, message: "Permission denied")] }

        do {
            _ = try await client.list("/root")
            XCTFail("a refused listing must not read as a directory with nothing in it")
        } catch {
            XCTAssertEqual(error as? SFTPError, .status(code: 3, message: "Permission denied"))
        }
    }

    // MARK: Reading

    func testAReadResumesFromTheOffsetItIsGiven() async throws {
        try await client.start()
        host.reply = { type, id in
            switch type {
            case .open: return [SFTPHost.handle(id: id)]
            case .read: return [SFTPHost.data(id: id, bytes: Array("second".utf8))]
            default: return []
            }
        }

        let bytes = try await client.read("/srv/api.log", offset: 5, length: 6)

        XCTAssertEqual(String(decoding: bytes, as: UTF8.self), "second")
        let read = try XCTUnwrap(host.sent.last(where: { $0[4] == SFTPPacketType.read.rawValue }))
        XCTAssertEqual(SFTPHost.readOffset(read), 5, "the offset the caller gave must reach the host")
        XCTAssertEqual(SFTPHost.readLength(read), 6)
    }

    func testTheEndOfAFileReadsAsNoBytesRatherThanAsAFailure() async throws {
        try await client.start()
        host.reply = { type, id in
            switch type {
            case .open: return [SFTPHost.handle(id: id)]
            case .read: return [SFTPHost.status(id: id, code: 1)]
            default: return []
            }
        }

        let bytes = try await client.read("/srv/api.log", offset: 128)
        XCTAssertEqual(bytes, [])
    }

    func testAMissingFileSurfacesAsATypedError() async throws {
        try await client.start()
        host.reply = { _, id in [SFTPHost.status(id: id, code: 2, message: "No such file")] }

        do {
            _ = try await client.read("/srv/gone.log", offset: 0)
            XCTFail("a missing file must not read as an empty one")
        } catch {
            XCTAssertEqual(error as? SFTPError, .status(code: 2, message: "No such file"))
        }
    }

    // MARK: Attributes

    func testStatReadsSizeTimeAndWhetherItIsADirectory() async throws {
        try await client.start()
        host.reply = { _, id in
            [SFTPHost.attributes(id: id, size: 4096, permissions: 0o040755, modified: 1_699_999_999)]
        }

        let attributes = try await client.stat("/srv")

        XCTAssertEqual(attributes.size, 4096)
        XCTAssertTrue(attributes.isDirectory)
        XCTAssertEqual(attributes.modified, Date(timeIntervalSince1970: 1_699_999_999))
    }

    // MARK: Failure

    func testALostConnectionEndsTheRequestsWaitingOnIt() async throws {
        try await client.start()
        let client = self.client!
        // The channel dies with the request on it, rather than after it: waiting
        // for a scheduled failure would only test the scheduler.
        host.reply = { _, _ in
            client.fail(SFTPError.disconnected)
            return []
        }

        do {
            _ = try await client.list("/srv")
            XCTFail("a request cannot outlive the connection it was sent on")
        } catch {
            XCTAssertEqual(error as? SFTPError, .disconnected)
        }
    }
}

/// A host that answers inside the client's own `send`, so every test is a
/// synchronous exchange of encoded packets with no scheduling in it.
private final class SFTPHost {
    private(set) var sent: [[UInt8]] = []
    var version: UInt32 = 3
    var reply: (SFTPPacketType, UInt32) -> [[UInt8]] = { _, _ in [] }
    var client: SFTPClient!

    func send(_ packet: [UInt8]) {
        sent.append(packet)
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
        reply(type, id).forEach { client.receive($0) }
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
}
