import SwiftUI
import Synchronization
import XCTest
@testable import Muxi

@MainActor
final class FileTransferTests: XCTestCase {
    private var host: SFTPHost!
    private var client: SFTPClient!
    private var destination: URL!

    override func setUp() {
        super.setUp()
        host = SFTPHost()
        client = SFTPClient { [host] bytes in host?.send(bytes) }
        host.client = client
        destination = FileManager.default.temporaryDirectory
            .appendingPathComponent("transfer-\(UUID().uuidString).log")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: destination)
        super.tearDown()
    }

    /// The whole resumption story: what is already on disk is what the transfer
    /// asks the host to carry on from, so a drop costs no bytes twice.
    func testATransferAsksForTheBytesItDoesNotAlreadyHave() async throws {
        try await client.start()
        let contents = Array("0123456789abcdef".utf8)
        try Data(contents.prefix(5)).write(to: destination)
        serve(contents)

        let transfer = FileTransfer(
            name: "api.log",
            path: "/srv/api.log",
            total: UInt64(contents.count),
            destination: destination,
            client: { [client] in client! }
        )
        await transfer.run()

        let read = try XCTUnwrap(host.sent.first(where: { $0[4] == SFTPPacketType.read.rawValue }))
        XCTAssertEqual(SFTPHost.readOffset(read), 5, "the five bytes already written must not be fetched again")
        XCTAssertEqual(try Data(contentsOf: destination), Data(contents))
        XCTAssertEqual(transfer.state, .finished)
        XCTAssertEqual(transfer.received, UInt64(contents.count))
    }

    func testAnInterruptedTransferKeepsWhatArrivedAndSaysWhy() async throws {
        try await client.start()
        let contents = Array("0123456789abcdef".utf8)
        serve(contents, failingAfter: 1)

        let transfer = FileTransfer(
            name: "api.log",
            path: "/srv/api.log",
            total: UInt64(contents.count),
            destination: destination,
            client: { [client] in client! }
        )
        await transfer.run()

        XCTAssertEqual(transfer.state, .interrupted(SFTPError.disconnected.localizedDescription))
        XCTAssertEqual(try Data(contentsOf: destination), Data(contents.prefix(4)))
        XCTAssertTrue(transfer.state.isInterrupted)
    }

    func testRateAndETAUseTheLastSuccessfulChunkWhenAStreamIsInterrupted() async throws {
        try await client.start()
        let waitingForSecondChunk = expectation(description: "first chunk has been written")
        host.reply = { [weak client] type, id, packet in
            switch type {
            case .open:
                return [SFTPHost.handle(id: id)]
            case .read where SFTPHost.readOffset(packet) == 0:
                // Wait for the transfer's one-second sampling window without blocking its executor.
                DispatchQueue.global().asyncAfter(deadline: .now() + 1.1) { [weak client] in
                    client?.receive(SFTPHost.data(id: id, bytes: [1, 2, 3, 4]))
                }
                return []
            case .read:
                waitingForSecondChunk.fulfill()
                return []
            default:
                return []
            }
        }
        let transfer = FileTransfer(name: "part", path: "/part", total: 12, destination: destination) { [client] in
            client!
        }
        XCTAssertNil(transfer.speed)
        XCTAssertNil(transfer.remaining)
        let download = Task { await transfer.run() }
        await fulfillment(of: [waitingForSecondChunk], timeout: 8)
        func card() -> Data? {
            let content = TransferCard(transfer: transfer, theme: .night) {}.frame(width: 360)
            return ImageRenderer(content: content).uiImage?.pngData()
        }
        XCTAssertEqual(transfer.state, .running)
        let progress = card()
        let sampled = transfer.speed
        client.fail(SFTPError.disconnected)
        await download.value
        XCTAssertTrue(transfer.state.isInterrupted)
        XCTAssertNotEqual(try XCTUnwrap(card()), try XCTUnwrap(progress))
        XCTAssertEqual(transfer.speed, sampled)
        XCTAssertEqual(transfer.fraction, 1.0 / 3, accuracy: 0.0001)
        let speed = try XCTUnwrap(transfer.speed)
        XCTAssertGreaterThan(speed, 0)
        XCTAssertEqual(try XCTUnwrap(transfer.remaining) * speed, 8, accuracy: 0.001)
    }

    func testCancellingDiscardsThePartialFile() async throws {
        try Data("half".utf8).write(to: destination)
        let transfer = FileTransfer(
            name: "api.log",
            path: "/srv/api.log",
            total: 16,
            destination: destination,
            client: { [client] in client! }
        )

        transfer.cancel()

        // A partial file under the name of a whole one is the one a user opens a
        // week later and believes.
        XCTAssertFalse(FileManager.default.fileExists(atPath: destination.path))
    }

    /// The same resumption story the other way up: the host is asked how much it
    /// already has, and only the rest is sent.
    func testAnUploadSendsOnlyWhatTheHostDoesNotAlreadyHave() async throws {
        try await client.start()
        let contents = Array("0123456789abcdef".utf8)
        try Data(contents).write(to: destination)

        let written = Mutex<[UInt8]>([])
        host.reply = { type, id, packet in
            switch type {
            case .stat:
                return [SFTPHost.attributes(id: id, size: 5, permissions: 0o100_644, modified: 0)]
            case .open:
                return [SFTPHost.handle(id: id)]
            case .write:
                written.withLock { $0 += SFTPHost.writtenBytes(packet) ?? [] }
                return [SFTPHost.status(id: id, code: 0)]
            default:
                return []
            }
        }

        let transfer = FileTransfer(
            name: "api.log",
            path: "/srv/api.log",
            total: UInt64(contents.count),
            direction: .upload,
            destination: destination,
            client: { [client] in client! }
        )
        await transfer.run()

        XCTAssertEqual(written.withLock { $0 }, Array(contents.dropFirst(5)), "the five bytes the host has must not be sent again")
        XCTAssertEqual(transfer.state, .finished)
        XCTAssertEqual(transfer.received, UInt64(contents.count))
    }

    /// A cancelled upload leaves the user's own file where it is.
    func testCancellingAnUploadKeepsTheLocalFile() throws {
        try Data("half".utf8).write(to: destination)
        let transfer = FileTransfer(
            name: "api.log",
            path: "/srv/api.log",
            total: 16,
            direction: .upload,
            destination: destination,
            client: { [client] in client! }
        )

        transfer.cancel()

        XCTAssertTrue(FileManager.default.fileExists(atPath: destination.path))
    }

    /// Four bytes a read, from the offset the client asks for.
    private func serve(_ contents: [UInt8], failingAfter chunks: Int = .max) {
        let served = Mutex(0)
        host.reply = { [weak client] type, id, packet in
            switch type {
            case .open:
                return [SFTPHost.handle(id: id)]
            case .read:
                let count = served.withLock { value -> Int in
                    value += 1
                    return value
                }
                if count > chunks {
                    client!.fail(SFTPError.disconnected)
                    return []
                }
                let offset = Int(SFTPHost.readOffset(packet) ?? 0)
                guard offset < contents.count else { return [SFTPHost.status(id: id, code: 1)] }
                let end = min(offset + 4, contents.count)
                return [SFTPHost.data(id: id, bytes: Array(contents[offset..<end]))]
            default:
                return []
            }
        }
    }
}
