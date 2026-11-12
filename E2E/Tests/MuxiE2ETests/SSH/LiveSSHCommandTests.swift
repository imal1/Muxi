import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// The commands most likely to go wrong, run over SSH with Muxi as the only
/// terminal: nothing answers a program's queries on Muxi's behalf here, so a
/// program that waits for an answer waits on Muxi. The screen is checked against
/// tmux replaying the bytes Muxi received.
final class LiveSSHCommandTests: XCTestCase {
    private var host: SSHBenchHost!

    override func setUpWithError() throws {
        host = SSHBenchHost.configured
        guard host.isReachable else {
            throw XCTSkip("no SSH server at \(host.host):\(host.port); run the suite with Scripts/e2e.sh, or set MUXI_E2E_SSH_*")
        }
    }

    private func session(cols: Int = 100, rows: Int = 30) async throws -> LiveSSHSession {
        let s = LiveSSHSession(cols: cols, rows: rows)
        try await s.connect(host)
        s.pump(quiet: 0.4)
        s.send(.type("export PS1='$ ' HISTFILE=/dev/null; cd ~ && rm -rf e2e && mkdir e2e && cd e2e && clear"), .softReturn, quiet: 0.4)
        return s
    }

    private func assertMatchesReplay(_ s: LiveSSHSession, _ context: String, file: StaticString = #filePath, line: UInt = #line) {
        guard Tmux.shared != nil else { return }
        do {
            let diff = ScreenDiff.compare(expected: try s.oracle(), actual: s.muxi.screen)
            if !diff.isEmpty {
                XCTFail("\(context): Muxi differs from tmux replaying the same bytes\n\(diff)\n— muxi —\n\(s.muxi.screen.text)", file: file, line: line)
            }
        } catch {
            XCTFail("oracle failed: \(error)", file: file, line: line)
        }
    }

    /// How long a program takes to put its first screen up. A program that asks
    /// the terminal something and waits for the answer shows here as a delay.
    private func timeToScreen(_ s: LiveSSHSession, _ command: String, showing text: String) throws -> TimeInterval {
        let start = Date()
        s.send(.type(command), .softReturn, quiet: 0.05)
        try s.waitFor(text, timeout: 10)
        return Date().timeIntervalSince(start)
    }

    func testTopOverSSH() async throws {
        let s = try await session()
        XCTAssertLessThan(try timeToScreen(s, "top -d 60", showing: "Tasks:"), 2)
        s.pump(quiet: 0.3)
        assertMatchesReplay(s, "top")
        s.send(.type("q"), quiet: 0.3)
        assertMatchesReplay(s, "after top")
    }

    func testHtopOverSSH() async throws {
        let s = try await session()
        XCTAssertLessThan(try timeToScreen(s, "htop -d 600", showing: "F10"), 2)
        s.pump(quiet: 0.3)
        assertMatchesReplay(s, "htop")
        s.send(.key(.function(5)), quiet: 0.3)
        assertMatchesReplay(s, "tree view")
        s.send(.key(.function(10)), quiet: 0.3)
        assertMatchesReplay(s, "after htop")
    }

    func testMidnightCommanderOverSSH() async throws {
        let s = try await session()
        s.send(.type("mkdir -p d/sub && touch d/a d/b && cd d"), .softReturn)
        XCTAssertLessThan(try timeToScreen(s, "mc -u", showing: "Quit"), 3)
        s.pump(quiet: 0.5)
        assertMatchesReplay(s, "mc")
        s.send(.key(.function(10)), quiet: 0.3)
        s.send(.key(.enter), quiet: 0.4)
    }

    /// Emacs asks an xterm for its version and colours and waits for the answers;
    /// unanswered, each wait is a timeout before the first screen.
    func testEmacsStartsPromptlyAndSavesOverSSH() async throws {
        let s = try await session()
        s.send(.type("printf 'first\\n' > e.txt"), .softReturn)
        XCTAssertLessThan(try timeToScreen(s, "emacs -nw -Q e.txt", showing: "e.txt"), 2.5)
        s.pump(quiet: 0.5)
        assertMatchesReplay(s, "emacs")
        s.send(.type("typed over ssh 中文"), .softReturn, .ctrl("x"), .ctrl("s"), quiet: 0.4)
        try s.waitFor("Wrote")
        s.send(.ctrl("x"), .ctrl("c"), quiet: 0.5)
        let saved = try await s.run("cat ~/e2e/e.txt")
        XCTAssertEqual(saved, "typed over ssh 中文\nfirst\n")
    }

    func testPythonREPLOverSSH() async throws {
        let s = try await session()
        s.send(.type("python3 -q"), .softReturn)
        try s.waitFor(">>>")
        s.send(.type("sum(range(10)), '中文'"), .softReturn)
        try s.waitFor("(45, '中文')")
        s.send(.key(.up), quiet: 0.2)
        assertMatchesReplay(s, "history recalled")
        s.send(.ctrl("u"), .ctrl("d"), quiet: 0.3)
    }

    func testPasswordPromptOverSSH() async throws {
        let s = try await session()
        s.send(.type("read -s -p 'Password: ' pw; echo; echo \"len=${#pw}\""), .softReturn)
        try s.waitFor("Password:")
        s.send(.type("s3cr3t-口令"), .softReturn)
        try s.waitFor("len=9")
        XCTAssertFalse(s.muxi.screen.text.contains("s3cr3t"))
        assertMatchesReplay(s, "after the prompt")
    }

    func testSuspendAndResumeOverSSH() async throws {
        let s = try await session()
        s.send(.type("seq 1 5 > n.txt; echo before; vim -u DEFAULTS -i NONE -n n.txt"), .softReturn, quiet: 0.6)
        try s.waitFor("n.txt")
        s.send(.type("dd"), .ctrl("z"), quiet: 0.4)
        try s.waitFor("Stopped")
        assertMatchesReplay(s, "suspended")
        s.send(.type("fg"), .softReturn, quiet: 0.5)
        assertMatchesReplay(s, "resumed")
        s.send(.type(":wq"), .softReturn, quiet: 0.4)
        let saved = try await s.run("cat ~/e2e/n.txt")
        XCTAssertEqual(saved, "2\n3\n4\n5\n")
    }

    func testPagerOverSSH() async throws {
        let s = try await session()
        s.send(.type("seq 1 400 | sed 's/$/ 行/' | less"), .softReturn, quiet: 0.4)
        try s.waitFor("1 行")
        s.send(.type(" "), .type(" "), .type("b"), .type("/250"), .softReturn, quiet: 0.3)
        assertMatchesReplay(s, "less")
        s.send(.type("q"), quiet: 0.3)
    }

    func testColourListingOverSSH() async throws {
        let s = try await session()
        s.send(.type("mkdir -p x/y && touch a b.sh && chmod +x b.sh && ls -la --color=always --time-style=+%Y; ls -C --color=always /usr/bin | head -20"), .softReturn, quiet: 0.4)
        assertMatchesReplay(s, "listings")
    }
}
