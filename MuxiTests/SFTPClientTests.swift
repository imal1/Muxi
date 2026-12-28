import Synchronization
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

        let readdirs = Mutex(0)
        host.reply = { type, id, _ in
            switch type {
            case .opendir:
                return [SFTPHost.handle(id: id)]
            case .readdir:
                let call = readdirs.withLock { value -> Int in
                    value += 1
                    return value
                }
                switch call {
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
        XCTAssertEqual(readdirs.withLock { $0 }, 3, "the client must keep asking until the host says EOF")
    }

    func testAListingThatTheHostRefusesIsAnErrorRatherThanAnEmptyDirectory() async throws {
        try await client.start()
        host.reply = { _, id, _ in [SFTPHost.status(id: id, code: 3, message: "Permission denied")] }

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
        host.reply = { type, id, _ in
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
        host.reply = { type, id, _ in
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
        host.reply = { _, id, _ in [SFTPHost.status(id: id, code: 2, message: "No such file")] }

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
        host.reply = { _, id, _ in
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
        host.reply = { _, _, _ in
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
