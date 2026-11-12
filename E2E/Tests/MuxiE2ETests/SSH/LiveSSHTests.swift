import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// The whole way through: Muxi's own `SSHTransport` to an OpenSSH server, a
/// pseudo-terminal there, programs edited through it, and the result read back
/// from the server. The screen is checked against tmux replaying exactly the
/// bytes Muxi received.
final class LiveSSHTests: XCTestCase {
    private var host: SSHBenchHost!

    override func setUpWithError() throws {
        host = SSHBenchHost.configured
        guard host.isReachable else {
            throw XCTSkip("no SSH server at \(host.host):\(host.port); run the suite with E2E/run-in-bench.sh, or set MUXI_E2E_SSH_*")
        }
    }

    private func session(cols: Int = 80, rows: Int = 24) async throws -> LiveSSHSession {
        let s = LiveSSHSession(cols: cols, rows: rows)
        try await s.connect(host)
        s.pump(quiet: 0.4)
        // A known prompt, and no history file, so every run starts the same way.
        s.send(.type("export PS1='$ ' HISTFILE=/dev/null; cd ~ && rm -rf e2e && mkdir e2e && cd e2e && clear"), .softReturn, quiet: 0.4)
        return s
    }

    private func assertMatchesReplay(_ s: LiveSSHSession, _ options: CompareOptions = CompareOptions(), _ context: String = "", file: StaticString = #filePath, line: UInt = #line) {
        guard Tmux.shared != nil else { return }
        do {
            let diff = ScreenDiff.compare(expected: try s.oracle(), actual: s.muxi.screen, options: options)
            if !diff.isEmpty {
                XCTFail("\(context): Muxi differs from tmux replaying the same bytes\n\(diff)\n— muxi —\n\(s.muxi.screen.text)", file: file, line: line)
            }
        } catch {
            XCTFail("oracle failed: \(error)", file: file, line: line)
        }
    }

    // MARK: Establishment

    func testConnectReportsStagesAndOpensAShell() async throws {
        let s = try await session()
        XCTAssertTrue(s.connected)
        let expected = ["TCP established", "Authentication complete", "Shell open"]
        XCTAssertEqual(s.stages.filter(expected.contains), expected, "stages arrive in order: \(s.stages)")
        s.send(.type("echo ready"), .softReturn)
        try s.waitFor("ready")
        assertMatchesReplay(s)
    }

    func testWrongPasswordIsRefused() async throws {
        var wrong = host!
        wrong.password = "not-the-password"
        let s = LiveSSHSession()
        do {
            try await s.connect(wrong)
            XCTFail("a wrong password connected")
        } catch {
            XCTAssertFalse(s.connected)
        }
    }

    func testHostKeyIsPinnedAndAChangedKeyIsRefused() async throws {
        let defaults = UserDefaults(suiteName: "muxi-e2e-pin-\(UUID().uuidString)")!
        let store = KnownHostStore(defaults: defaults)
        let first = LiveSSHSession(knownHosts: store)
        try await first.connect(host)
        XCTAssertEqual(store.hosts.count, 1, "the first key seen is recorded")
        first.transport.disconnect()

        var known = store.hosts[0]
        store.forget(known)
        known.fingerprint = "SHA256:not-this-hosts-key"
        defaults.set(try JSONEncoder().encode([known.id: known]), forKey: "dev.imali.Muxi.knownHosts")
        let second = LiveSSHSession(knownHosts: store)
        do {
            try await second.connect(host)
            XCTFail("a changed host key was accepted")
        } catch SSHTransportError.hostKeyChanged {
        } catch {
            XCTFail("expected hostKeyChanged, got \(error)")
        }
    }

    // MARK: The pseudo-terminal

    /// The profile's environment is sent with the session. LANG itself is not
    /// checked: Ubuntu's PAM sets it from /etc/default/locale after sshd has
    /// applied the client's, so an `LC_` variable is what shows it arrived.
    func testPTYHasTheWindowSizeTermAndEnvironment() async throws {
        let s = LiveSSHSession(cols: 100, rows: 30)
        try await s.connect(host, environment: ["LANG": "en_US.UTF-8", "LC_MUXI_E2E": "sent"])
        s.pump(quiet: 0.4)
        s.send(.type("stty size; echo \"$TERM $LC_MUXI_E2E\"; stty -a | grep -o iutf8"), .softReturn)
        try s.waitFor("xterm-256color")
        XCTAssertTrue(s.muxi.screen.text.contains("30 100"), s.muxi.screen.text)
        XCTAssertTrue(s.muxi.screen.text.contains("xterm-256color sent"), s.muxi.screen.text)
        XCTAssertTrue(s.muxi.screen.textLines.contains("iutf8"), "the pseudo-terminal knows its input is UTF-8")
    }

    func testResizeReachesTheHost() async throws {
        let s = try await session()
        s.muxi.resize(cols: 60, rows: 20)
        s.transport.resize(TerminalWindowSize(cols: 60, rows: 20))
        s.pump(quiet: 0.2)
        s.send(.type("stty size"), .softReturn)
        try s.waitFor("20 60")
    }

    /// The host's line discipline does the editing in cooked mode — `cat`,
    /// `read`, a password prompt. Without IUTF8 it erases one byte of a
    /// three-byte character and leaves the other two behind.
    func testCookedModeBackspaceErasesAWholeChineseCharacter() async throws {
        let s = try await session()
        s.send(.type("cat > cooked.txt"), .softReturn)
        s.send(.type("中文"), .backspace, .softReturn, .ctrl("d"), quiet: 0.3)
        let contents = try await s.run("cat ~/e2e/cooked.txt | od -An -tx1")
        XCTAssertEqual(contents.split(separator: " ").joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines), "e4 b8 ad 0a", "expected 中 and a newline")
    }

    func testControlCInterruptsAForegroundJob() async throws {
        let s = try await session()
        s.send(.type("sleep 30; echo not-interrupted"), .softReturn)
        let started = Date()
        s.send(.ctrl("c"), .type("echo back"), .softReturn)
        try s.waitFor("back")
        XCTAssertLessThan(Date().timeIntervalSince(started), 10)
        XCTAssertFalse(s.muxi.screen.textLines.contains("not-interrupted"), "the rest of the line was abandoned")
    }

    // MARK: Editing over SSH

    func testVimEditAndSaveOverSSH() async throws {
        let s = try await session()
        s.send(.type("printf 'one\\ntwo\\nthree\\n' > v.txt && vim -u DEFAULTS -i NONE -n v.txt"), .softReturn, quiet: 0.6)
        try s.waitFor("v.txt")
        s.send(.key(.down), .type("A"), .type(" 中文 ✅"), .key(.escape))
        assertMatchesReplay(s, CompareOptions(), "after editing in vim")
        s.send(.type("o"), .type("four"), .key(.escape), .type(":wq"), .softReturn, quiet: 0.5)
        let saved = try await s.run("cat ~/e2e/v.txt")
        XCTAssertEqual(saved, "one\ntwo 中文 ✅\nfour\nthree\n")
        assertMatchesReplay(s, CompareOptions(), "back at the shell")
    }

    func testVimArrowKeysOverSSH() async throws {
        let s = try await session()
        s.send(.type("printf 'abc\\ndef\\n' > a.txt && vim -u DEFAULTS -i NONE -n a.txt"), .softReturn, quiet: 0.6)
        try s.waitFor("a.txt")
        s.send(.type("i"), .key(.down), .key(.right), .type("X"), .key(.escape), .type(":wq"), .softReturn, quiet: 0.5)
        let saved = try await s.run("cat ~/e2e/a.txt")
        XCTAssertEqual(saved, "abc\ndXef\n")
    }

    func testNanoSoftReturnOverSSH() async throws {
        let s = try await session()
        s.send(.type("nano --ignorercfiles n.txt"), .softReturn, quiet: 0.6)
        try s.waitFor("n.txt")
        s.send(.type("first"), .softReturn, .type("second"))
        assertMatchesReplay(s, CompareOptions(), "typing in nano")
        s.send(.ctrl("o"))
        s.send(.softReturn, quiet: 0.3)
        s.send(.ctrl("x"), quiet: 0.4)
        let saved = try await s.run("cat ~/e2e/n.txt 2>&1")
        XCTAssertEqual(saved, "first\nsecond\n")
    }

    func testPasteIntoShellIsBracketed() async throws {
        let s = try await session()
        s.send(.paste("echo pasted-one\necho pasted-two"), quiet: 0.3)
        XCTAssertFalse(s.muxi.screen.text.contains("\npasted-one"), "a bracketed paste does not run line by line")
        s.send(.softReturn)
        try s.waitFor("pasted-two")
    }

    // MARK: Output

    func testLargeOutputBurst() async throws {
        let s = try await session()
        s.send(.type("seq 1 20000"), .softReturn, quiet: 0.5)
        try s.waitFor("20000")
        var options = CompareOptions()
        options.history = true
        assertMatchesReplay(s, options, "after 20000 lines")
        XCTAssertEqual(s.muxi.screen.history.count, 5000, "scrollback is bounded")
    }

    func testUnicodeAndColourOutput() async throws {
        let s = try await session()
        s.send(.type("printf '\\033[1;31m红色\\033[0m \\033[7m反显\\033[0m 😀 e\\xcc\\x81 ok\\n'"), .softReturn)
        try s.waitFor("ok")
        assertMatchesReplay(s)
    }

    func testTerminalAnswersCursorPositionQuery() async throws {
        let s = try await session()
        s.send(.type("printf '\\033[5;9H\\033[6n'; IFS= read -rsdR -t 2 pos; echo \"[${pos#*[}]\""), .softReturn, quiet: 0.5)
        try s.waitFor("[5;9]")
    }

    func testSideChannelCommandLeavesTheScreenAlone() async throws {
        let s = try await session()
        s.send(.type("echo on-screen"), .softReturn)
        let before = s.muxi.screen.text
        let output = try await s.run("echo from-the-side")
        s.pump(quiet: 0.2)
        XCTAssertEqual(output, "from-the-side\n")
        XCTAssertEqual(s.muxi.screen.text, before)
    }

    func testExitDisconnects() async throws {
        let s = try await session()
        s.send(.type("exit"), .softReturn, quiet: 0.5)
        let start = Date()
        while !s.disconnected, Date().timeIntervalSince(start) < 5 {
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        XCTAssertTrue(s.disconnected, "the host closing the channel reaches the session")
    }
}
