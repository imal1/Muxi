import XCTest
@testable import Muxi

@MainActor
final class TerminalSessionTests: XCTestCase {
    func testConnectWriteAndDisconnectRunAgainstTheDouble() async {
        let transport = FakeTransport()
        let session = makeSession(transport)

        await session.connect()
        XCTAssertEqual(transport.connectedProfiles.count, 1)
        XCTAssertEqual(transport.connectedProfiles.first?.host, "example.test")

        session.write([0x68, 0x69])
        XCTAssertEqual(transport.writes, [[0x68, 0x69]])

        session.disconnect()
        XCTAssertEqual(transport.disconnectCount, 1)
        XCTAssertEqual(session.state, .disconnected)
    }

    func testStagesAreForwardedInOrderAndConnectedComesLast() async {
        let transport = FakeTransport()
        let session = makeSession(transport)

        await session.connect()
        transport.emit(.stage("TCP established"))
        transport.emit(.stage("Authentication complete"))
        await settle { session.stages.count == 2 }
        XCTAssertEqual(session.stages, ["TCP established", "Authentication complete"])
        XCTAssertNotEqual(session.state, .connected)

        transport.emit(.stage("Shell open"))
        transport.emit(.connected)
        await settle { session.state == .connected }
        XCTAssertEqual(session.stages, ["TCP established", "Authentication complete", "Shell open"])
        XCTAssertNotNil(session.connectedAt)
    }

    func testEstablishmentFailureSurfacesRatherThanReportingConnected() async {
        let transport = FakeTransport()
        transport.connectError = SSHTransportError.shellRefused
        let session = makeSession(transport)

        await session.connect()

        guard case .failed(let failure) = session.state else {
            return XCTFail("expected a failure, got \(session.state)")
        }
        XCTAssertEqual(failure.kind, .terminalRefused)
        XCTAssertTrue(failure.summary.contains("refused to start a shell"), "got \(failure.summary)")
    }

    func testHostKeyChangeReadsDifferentlyFromAnAuthenticationFailure() async {
        let transport = FakeTransport()
        transport.connectError = SSHTransportError.hostKeyChanged(expected: "SHA256:aaa", actual: "SHA256:bbb")
        let session = makeSession(transport)

        await session.connect()

        guard case .failed(let failure) = session.state else {
            return XCTFail("expected a failure, got \(session.state)")
        }
        XCTAssertEqual(failure.kind, .hostKeyChanged)
        XCTAssertTrue(failure.summary.contains("key has changed"), "got \(failure.summary)")
    }

    /// A real transport both throws from `connect` and reports the connection
    /// ending, in either order. The end must not overwrite the reason: it used
    /// to turn a changed host key into a plain "Disconnected".
    func testTheEndOfAFailedConnectionDoesNotHideWhyItFailed() async {
        let transport = FakeTransport()
        let changed = SSHTransportError.hostKeyChanged(expected: "SHA256:aaa", actual: "SHA256:bbb")
        transport.connectError = changed
        let session = makeSession(transport)

        await session.connect()
        transport.emit(.disconnected(changed))
        try? await Task.sleep(for: .milliseconds(50))

        guard case .failed(let failure) = session.state else {
            return XCTFail("expected the failure to survive the disconnect, got \(session.state)")
        }
        XCTAssertEqual(failure.kind, .hostKeyChanged)
    }

    /// The host's output used to reach the view without passing through the
    /// session, so the drawer never learned bracketed paste was on.
    func testHostOutputUpdatesBracketedPasteForTheDrawer() async {
        let transport = FakeTransport()
        let session = makeSession(transport)

        await session.connect()
        transport.emit(.connected)
        transport.emit(.data(Array("\u{1b}[?2004h".utf8)))
        await settle { session.bracketedPasteEnabled }
    }

    func testTheTerminalAnswersACursorPositionQuery() async {
        let transport = FakeTransport()
        let session = makeSession(transport)

        await session.connect()
        transport.emit(.connected)
        transport.emit(.data(Array("\u{1b}[3;5H\u{1b}[6n".utf8)))
        await settle { transport.writes.contains(Array("\u{1b}[3;5R".utf8)) }
    }

    /// vim and less switch on application cursor keys and then read an arrow as
    /// `ESC O A`; the `ESC [ A` form in vim's insert mode leaves the mode and
    /// types a letter.
    func testCursorKeysFollowApplicationCursorMode() async {
        let transport = FakeTransport()
        let session = makeSession(transport)

        await session.connect()
        transport.emit(.connected)
        // The position report is the sign the snapshot carrying the mode arrived.
        transport.emit(.data(Array("\u{1b}[?1h\u{1b}[6n".utf8)))
        await settle { transport.writes.contains(Array("\u{1b}[1;1R".utf8)) }

        session.write(TerminalInputEncoder.bytes(for: .up))
        XCTAssertEqual(transport.writes.last, [0x1b, 0x4f, 0x41])
        session.write(Array("\u{1b}[Ax".utf8))
        XCTAssertEqual(transport.writes.last, Array("\u{1b}[Ax".utf8), "only an exact key is rewritten")
    }

    func testABurstOfSizeChangesReachesTheTransportOnce() async {
        let transport = FakeTransport()
        let session = makeSession(transport, resizeDebounce: .milliseconds(20))

        await session.connect()
        session.resize(cols: 100, rows: 30)
        session.resize(cols: 90, rows: 28)
        session.resize(cols: 80, rows: 24)

        XCTAssertTrue(transport.resizes.isEmpty, "no resize should be sent while the burst is still arriving")
        await settle { !transport.resizes.isEmpty }
        XCTAssertEqual(transport.resizes, [TerminalWindowSize(cols: 80, rows: 24)])
    }

    func testExceedingTheBackgroundGraceDisconnectsAndKeepsTheLastScreen() async {
        let transport = FakeTransport()
        let session = makeSession(transport, backgroundGrace: 0.02)

        await session.connect()
        transport.emit(.connected)
        transport.emit(.data(Array("hello".utf8)))
        await settle { session.state == .connected }

        session.enterBackground()
        await settle { session.state == .disconnected }

        session.refreshPreview()
        await settle { session.preview.first?.text == "hello" }
        XCTAssertEqual(session.preview.map(\.text), ["hello"], "the last screen is kept, not cleared")
    }

    func testReturningWithinTheGraceWindowLeavesTheSessionAlone() async {
        let transport = FakeTransport()
        let session = makeSession(transport, backgroundGrace: 0.2)

        await session.connect()
        transport.emit(.connected)
        await settle { session.state == .connected }

        session.enterBackground()
        session.returnToForeground()
        try? await Task.sleep(for: .milliseconds(250))

        XCTAssertEqual(session.state, .connected)
        XCTAssertEqual(transport.disconnectCount, 0)
    }

    func testALongTripAwayDisconnectsOnReturnEvenIfNoTimerFired() async {
        // The app stops being scheduled while backgrounded, so how long the trip
        // took is what decides — not whether a timer got to run.
        let transport = FakeTransport()
        let session = makeSession(transport, backgroundGrace: 0.05)

        await session.connect()
        transport.emit(.connected)
        await settle { session.state == .connected }

        session.enterBackground()
        try? await Task.sleep(for: .milliseconds(80))
        session.returnToForeground()

        XCTAssertEqual(session.state, .disconnected)
    }

    func testOnlyTheDisplayedSessionReconnectsOnReturn() async {
        let displayedTransport = FakeTransport()
        let otherTransport = FakeTransport()
        let store = SessionStore(makeSession: { profile in
            let transport = profile.host == "displayed.test" ? displayedTransport : otherTransport
            return TerminalSession(
                profile: profile,
                makeTransport: { transport },
                backgroundGrace: 0.01
            )
        })

        let other = store.start(ConnectionProfile.test(host: "other.test"))
        let displayed = store.start(ConnectionProfile.test(host: "displayed.test"))
        await other.connect()
        otherTransport.emit(.connected)
        await displayed.connect()
        displayedTransport.emit(.connected)
        await settle { other.state == .connected && displayed.state == .connected }

        store.enterBackground()
        await settle { other.state == .disconnected && displayed.state == .disconnected }

        store.returnToForeground()
        await settle { displayedTransport.connectedProfiles.count == 2 }
        XCTAssertEqual(other.state, .disconnected, "a session the user cannot see waits to be asked")
        XCTAssertEqual(otherTransport.connectedProfiles.count, 1)
    }

    func testTmuxAttachIsWrittenAsTheFirstCommandRatherThanAStage() async {
        let transport = FakeTransport()
        var profile = ConnectionProfile.test()
        profile.attachesTmux = true
        let session = TerminalSession(profile: profile, makeTransport: { transport })

        await session.connect()
        transport.emit(.connected)
        await settle { !transport.writes.isEmpty }

        XCTAssertEqual(transport.writes.first.map { String(decoding: $0, as: UTF8.self) }, "tmux new -A -s 'muxi'\n")
        XCTAssertFalse(session.stages.contains { $0.localizedCaseInsensitiveContains("tmux") })
    }

    /// The attach command and the window count both paste the profile's session
    /// name into a shell, and that name is the user's own text.
    func testTheTmuxSessionNameIsQuotedBeforeItReachesAShell() async {
        let transport = FakeTransport()
        var profile = ConnectionProfile.test()
        profile.attachesTmux = true
        profile.tmuxSession = "a'; rm -rf ~; echo '"
        let session = TerminalSession(profile: profile, makeTransport: { transport })

        await session.connect()
        transport.emit(.connected)
        await settle { !transport.writes.isEmpty }

        let written = transport.writes.first.map { String(decoding: $0, as: UTF8.self) }
        XCTAssertEqual(written, "tmux new -A -s 'a'\\''; rm -rf ~; echo '\\'''\n")
    }

    func testTheWindowCountIsReadFromTmux() async {
        let transport = FakeTransport()
        transport.commandOutput = "      3\n"
        var profile = ConnectionProfile.test()
        profile.attachesTmux = true
        let session = TerminalSession(profile: profile, makeTransport: { transport })

        await session.connect()
        transport.emit(.connected)
        await settle { session.state == .connected }
        await session.refreshTmuxWindows()

        XCTAssertEqual(session.tmuxWindows, 3)
        XCTAssertEqual(transport.commands.last, "tmux list-windows -t 'muxi' -F x | wc -l")
    }

    /// `wc -l` counts nothing when the session is not up, and nothing is not zero
    /// windows — the footer has to be able to say it does not know yet.
    func testAnUnansweredWindowCountStaysUnknown() async {
        let transport = FakeTransport()
        transport.commandOutput = "0\n"
        var profile = ConnectionProfile.test()
        profile.attachesTmux = true
        let session = TerminalSession(profile: profile, makeTransport: { transport })

        await session.connect()
        transport.emit(.connected)
        await settle { session.state == .connected }
        await session.refreshTmuxWindows()

        XCTAssertNil(session.tmuxWindows)
    }

    /// The count has to be asked for after the session connects. A card appears
    /// while its session is still connecting, so the store's refresh — which runs
    /// again whenever the list comes back into view — is what has to do the asking.
    func testRefreshingTheListAsksEveryConnectedSession() async {
        let transport = FakeTransport()
        transport.commandOutput = "2\n"
        var profile = ConnectionProfile.test()
        profile.attachesTmux = true
        let store = SessionStore(makeSession: { TerminalSession(profile: $0, makeTransport: { transport }) })
        let session = store.start(profile)

        await store.refreshPreviews()
        XCTAssertNil(session.tmuxWindows, "nothing to count before the session is up")

        await session.connect()
        transport.emit(.connected)
        await settle { session.state == .connected }
        await store.refreshPreviews()

        XCTAssertEqual(session.tmuxWindows, 2)
    }

    func testAProfileThatDoesNotAttachTmuxIsNeverAsked() async {
        let transport = FakeTransport()
        transport.commandOutput = "2\n"
        let session = TerminalSession(profile: .test(), makeTransport: { transport })

        await session.connect()
        transport.emit(.connected)
        await settle { session.state == .connected }
        await session.refreshTmuxWindows()

        XCTAssertTrue(transport.commands.isEmpty)
        XCTAssertNil(session.tmuxWindows)
    }

    /// One step per tap, and the run stays where it was left in between. Nothing
    /// advances on output arriving: the user is the one who decides a step is
    /// finished.
    func testARunbookWritesOneStepPerAdvance() async {
        let transport = FakeTransport()
        let session = makeSession(transport)
        await session.connect()

        let runbook = Runbook(name: "Deploy api", steps: [
            "git pull --ff-only",
            "make build && make test",
            "sudo systemctl restart api"
        ])
        session.startRunbook(runbook)
        XCTAssertEqual(transport.writes, [], "starting a run writes nothing on its own")

        session.advanceRunbook()
        XCTAssertEqual(transport.writes.count, 1)
        XCTAssertEqual(transport.writes.last, Array("git pull --ff-only\r".utf8))
        XCTAssertEqual(session.runbookStep, 1)

        session.advanceRunbook()
        session.advanceRunbook()
        XCTAssertEqual(transport.writes.count, 3)
        XCTAssertEqual(transport.writes.last, Array("sudo systemctl restart api\r".utf8))

        // Past the last step there is nothing left to write, and asking again
        // must not repeat one.
        session.advanceRunbook()
        XCTAssertEqual(transport.writes.count, 3)
        XCTAssertEqual(session.runbookStep, 3)

        session.stopRunbook()
        XCTAssertNil(session.runbook)
        XCTAssertEqual(transport.writes.count, 3, "stopping rolls nothing back")
    }

    private func makeSession(
        _ transport: FakeTransport,
        resizeDebounce: Duration = .milliseconds(5),
        backgroundGrace: TimeInterval = 28
    ) -> TerminalSession {
        TerminalSession(
            profile: .test(),
            makeTransport: { transport },
            resizeDebounce: resizeDebounce,
            backgroundGrace: backgroundGrace
        )
    }

    /// Spins until the condition holds rather than sleeping for a fixed period,
    /// so the suite does not trade time for reliability.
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

extension ConnectionProfile {
    static func test(host: String = "example.test") -> ConnectionProfile {
        ConnectionProfile(host: host, port: 22, username: "user", password: "secret")
    }
}
