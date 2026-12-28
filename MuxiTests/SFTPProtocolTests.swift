import Synchronization
import XCTest
@testable import Muxi

final class SFTPProtocolTests: XCTestCase {
    private func expect<T>(
        _ expected: SFTPError, file: StaticString = #filePath, line: UInt = #line,
        _ operation: () async throws -> T
    ) async {
        do {
            _ = try await operation()
            XCTFail("Expected \(expected)", file: file, line: line)
        } catch {
            XCTAssertEqual(error as? SFTPError, expected, file: file, line: line)
        }
    }

    private func connect(_ host: SFTPHost) async throws -> SFTPClient {
        let client = SFTPClient { bytes in host.send(bytes) }
        host.client = client
        try await client.start()
        return client
    }

    func testFragmentedFramesAndUnsolicitedReplyKeepRequestsAligned() async throws {
        let host = SFTPHost()
        let client = try await connect(host)
        host.reply = { [weak client] _, id, _ in
            let frame = SFTPHost.names(id: id, entries: [.init(name: "/home/陈")])
            for byte in frame.prefix(7) { client?.receive([byte]) }
            return [Array(frame.dropFirst(7)) + SFTPHost.status(id: 999, code: 3)]
        }
        for _ in 0..<2 {
            let path = try await client.realPath(".")
            XCTAssertEqual(path, "/home/陈")
            XCTAssertTrue(client.isLive)
        }
    }

    func testSimultaneousStatsMatchByRequestIDWhenRepliesArriveInReverseOrder() async throws {
        let host = SFTPHost()
        let client = try await connect(host)
        let first = Mutex<[UInt8]?>(nil)
        host.reply = { type, id, packet in
            XCTAssertEqual(type, .stat)
            var reader = SFTPReader(Array(packet.dropFirst(9)))
            let name = try? reader.text()
            let reply = SFTPHost.attributes(id: id, size: name == "/a" ? 5 : 23, permissions: 0o600, modified: 0)
            return first.withLock { stored in
                if let stored { return [reply + stored] }
                stored = reply
                return []
            }
        }
        async let a = client.stat("/a")
        async let b = client.stat("/b")
        let responses = try await [a, b]
        XCTAssertEqual(responses.map(\.size), [5, 23])
        XCTAssertEqual(host.sent.count, 3)
    }

    func testShortVersionAndTransportFailureResolveNegotiation() async {
        for error in [SFTPError.malformedPacket, .disconnected] {
            let box = Mutex<SFTPClient?>(nil)
            let client = SFTPClient { _ in
                guard let client = box.withLock({ $0 }) else { return }
                if error == .malformedPacket {
                    client.receive([0, 0, 0, 2, SFTPPacketType.version.rawValue, 3])
                } else {
                    client.fail(error)
                }
            }
            box.withLock { $0 = client }
            await expect(error) { try await client.start() }
            XCTAssertFalse(client.isLive)
            box.withLock { $0 = nil }
        }
    }

    func testUnreadableReplyEndsConnectionAndPreventsNewRequests() async throws {
        let host = SFTPHost()
        let client = try await connect(host)
        host.reply = { _, _, _ in [[0, 0, 0, 5, 255, 0, 0, 0, 1]] }
        await expect(.malformedPacket) { try await client.stat("bad") }
        XCTAssertFalse(client.isLive)
        let count = host.sent.count
        await expect(.malformedPacket) { try await client.open("later") }
        XCTAssertEqual(host.sent.count, count)
    }

    func testRefusalsAndIncorrectReplyTypesAreDistinguishedPerOperation() async throws {
        for error in [SFTPError.status(code: 3, message: ""), .malformedPacket] {
            let host = SFTPHost()
            let client = try await connect(host)
            host.reply = { type, id, _ in
                if type == .opendir { return [SFTPHost.handle(id: id)] }
                if error == .malformedPacket {
                    return [type == .read ? SFTPHost.handle(id: id) : SFTPHost.data(id: id, bytes: [1])]
                }
                var writer = SFTPWriter()
                writer.uint32(id)
                writer.uint32(3) // No optional message or language.
                return [writer.packet(type: .status)]
            }
            await expect(error) { try await client.open("name") }
            await expect(error) { try await client.list("/") }
            await expect(error) { try await client.read([1], offset: 0) }
            await expect(error) { try await client.write([1], offset: 0, bytes: [42]) }
            await expect(error) { try await client.stat("name") }
            await expect(error) { try await client.realPath(".") }
            XCTAssertTrue(client.isLive)
        }
    }

    func testEmptyNameListEndsListingButCannotResolveAPath() async throws {
        let host = SFTPHost()
        let client = try await connect(host)
        host.reply = { type, id, _ in
            [type == .opendir ? SFTPHost.handle(id: id) : SFTPHost.names(id: id, entries: [])]
        }
        let entries = try await client.list("/")
        XCTAssertTrue(entries.isEmpty)
        await expect(.malformedPacket) { try await client.realPath(".") }
    }

    func testCreateDoesNotTruncateAndWritePreservesLargeOffsetsAndBinaryData() async throws {
        let host = SFTPHost()
        let client = try await connect(host)
        host.reply = { type, id, _ in
            [type == .open ? SFTPHost.handle(id: id) : SFTPHost.status(id: id, code: 0)]
        }
        let handle = try await client.create("/a b")
        var open = SFTPReader(Array(try XCTUnwrap(host.sent.last).dropFirst(9)))
        XCTAssertEqual(try open.text(), "/a b")
        XCTAssertEqual(try open.uint32(), 0x0a)
        XCTAssertEqual(try open.uint32(), 0)
        XCTAssertTrue(open.isAtEnd)
        try await client.write(handle, offset: 0x1_0000_0001, bytes: [0, 128, 255])
        let write = try XCTUnwrap(host.sent.last)
        XCTAssertEqual(SFTPHost.readOffset(write), 0x1_0000_0001)
        XCTAssertEqual(SFTPHost.writtenBytes(write), [0, 128, 255])
        await client.close(handle)
    }

    func testReaderSkipsOwnerAndExtensionsAndRejectsEveryTruncation() throws {
        var writer = SFTPWriter()
        writer.uint32(0x8000_000f)
        writer.uint64(UInt64.max)
        [501, 20, 0o040755, 1, 42, 1].forEach { writer.uint32($0) }
        writer.string("extension")
        writer.string([0, 255])
        let bytes = Array(writer.packet(type: .attributes).dropFirst(5))
        for count in 0..<bytes.count {
            var short = SFTPReader(Array(bytes.prefix(count)))
            XCTAssertThrowsError(try short.attributes(), "length \(count)") {
                XCTAssertEqual($0 as? SFTPError, .malformedPacket)
            }
        }
        var reader = SFTPReader(bytes)
        let entry = SFTPEntry(name: "dir", attributes: try reader.attributes())
        XCTAssertEqual(entry.id, "dir")
        XCTAssertTrue(entry.isDirectory)
        XCTAssertEqual(entry.size, UInt64.max)
        XCTAssertEqual(entry.modified, Date(timeIntervalSince1970: 42))
        XCTAssertTrue(reader.isAtEnd)
        XCTAssertThrowsError(try reader.uint8())
    }

    func testErrorMessagesPreferTheServerAndExplainUnknownStatuses() {
        let cases: [(SFTPError, String)] = [
            (.status(code: 2, message: ""), "no such file"),
            (.status(code: 3, message: ""), "permission denied"),
            (.status(code: 8, message: ""), "support"),
            (.status(code: 912, message: ""), "912"),
            (.status(code: 3, message: "read only"), "read only"),
            (.unsupportedVersion(6), "version 6"),
            (.malformedPacket, "packet"),
            (.subsystemRefused, "sftp"),
            (.disconnected, "connection")
        ]
        for (error, phrase) in cases {
            XCTAssertTrue(error.localizedDescription.lowercased().contains(phrase), "\(error)")
        }
    }
}
