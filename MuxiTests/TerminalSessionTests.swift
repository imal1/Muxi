import XCTest
@testable import Muxi

@MainActor
final class TerminalSessionTests: XCTestCase {
    func testConnectWriteAndDisconnectRunAgainstTheDouble() async {
        let transport = FakeTransport()
        let session = TerminalSession(makeTransport: { transport }, resizeDebounce: .milliseconds(5))

        await session.connect(.test)
        XCTAssertEqual(transport.connectedProfiles.count, 1)
        XCTAssertEqual(transport.connectedProfiles.first?.host, "example.test")

        session.write([0x68, 0x69])
        XCTAssertEqual(transport.writes, [[0x68, 0x69]])

        session.disconnect()
        XCTAssertEqual(transport.disconnectCount, 1)
        XCTAssertEqual(session.status, "Disconnected")
    }

    func testStagesAreForwardedInOrderAndConnectedComesLast() async {
        let transport = FakeTransport()
        let session = TerminalSession(makeTransport: { transport }, resizeDebounce: .milliseconds(5))

        await session.connect(.test)
        transport.emit(.stage("TCP established"))
        transport.emit(.stage("Authentication complete"))
        await settle { session.stages.count == 2 }
        XCTAssertEqual(session.stages, ["TCP established", "Authentication complete"])
        XCTAssertNotEqual(session.status, "Connected")

        transport.emit(.stage("Shell open"))
        transport.emit(.connected)
        await settle { session.status == "Connected" }
        XCTAssertEqual(session.stages, ["TCP established", "Authentication complete", "Shell open"])
    }

    func testEstablishmentFailureSurfacesRatherThanReportingConnected() async {
        let transport = FakeTransport()
        transport.connectError = SSHTransportError.shellRefused
        let session = TerminalSession(makeTransport: { transport }, resizeDebounce: .milliseconds(5))

        await session.connect(.test)

        XCTAssertTrue(session.status.hasPrefix("Failed:"), "got \(session.status)")
        XCTAssertTrue(session.status.contains("refused to start a shell"), "got \(session.status)")
    }

    func testHostKeyChangeReadsDifferentlyFromAnAuthenticationFailure() async {
        let transport = FakeTransport()
        transport.connectError = SSHTransportError.hostKeyChanged(expected: "SHA256:aaa", actual: "SHA256:bbb")
        let session = TerminalSession(makeTransport: { transport }, resizeDebounce: .milliseconds(5))

        await session.connect(.test)

        XCTAssertTrue(session.status.contains("key has changed"), "got \(session.status)")
        XCTAssertFalse(session.status.localizedCaseInsensitiveContains("password"))
    }

    func testABurstOfSizeChangesReachesTheTransportOnce() async {
        let transport = FakeTransport()
        let session = TerminalSession(makeTransport: { transport }, resizeDebounce: .milliseconds(20))

        await session.connect(.test)
        session.resize(cols: 100, rows: 30)
        session.resize(cols: 90, rows: 28)
        session.resize(cols: 80, rows: 24)

        XCTAssertTrue(transport.resizes.isEmpty, "no resize should be sent while the burst is still arriving")
        await settle { !transport.resizes.isEmpty }
        XCTAssertEqual(transport.resizes, [TerminalWindowSize(cols: 80, rows: 24)])
    }

    /// Spins the runloop until the condition holds rather than sleeping for a
    /// fixed period, so the suite does not trade time for reliability.
    private func settle(
        _ condition: @escaping () -> Bool,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async {
        for _ in 0..<2000 {
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(1))
        }
        XCTFail("condition never became true", file: file, line: line)
    }
}

private extension ConnectionProfile {
    static let test = ConnectionProfile(
        host: "example.test",
        port: 22,
        username: "user",
        password: "secret"
    )
}
