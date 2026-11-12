import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// The places where a user types into something other than an editor: REPLs,
/// password prompts, the other shells, and the shell's own line-editing modes —
/// plus getting the terminal back after something wrecked it.
final class PromptAndShellCommandTests: XCTestCase {
    func testPythonREPL() throws {
        try requireProgram("python3")
        let s = try bashSession()
        s.run("python3 -q")
        try s.waitFor(">>>")
        s.run("1 + 2")
        s.run("print('中文 😀', 'ok')")
        s.run("def f(x):")
        s.run("    return x * 2")
        s.send(.softReturn)
        s.run("f(21)")
        assertScreensMatch(s, CompareOptions(), "expressions and a function")
        s.send(.key(.up))
        assertScreensMatch(s, CompareOptions(), "history recalled")
        s.send(.ctrl("u"), .ctrl("d"), quiet: 0.3)
        assertScreensMatch(s, CompareOptions(), "back at the shell")
        XCTAssertTrue(s.oracle.text.contains("42"))
    }

    func testBcCalculator() throws {
        try requireProgram("bc")
        let s = try bashSession()
        s.run("bc -lq")
        s.run("scale=6; 4*a(1)")
        s.run("2^64")
        try s.waitFor("18446744073709551616")
        assertScreensMatch(s)
        s.run("quit")
    }

    func testSqliteBoxTable() throws {
        try requireProgram("sqlite3")
        let s = try bashSession()
        s.run("sqlite3")
        s.run(".mode box")
        s.run("select 1 as id, '终端' as name union all select 2, 'muxi';")
        try s.waitFor("muxi")
        assertScreensMatch(s)
        s.run(".quit")
    }

    /// What `sudo` and `ssh` do: echo off, read, echo on. Nothing typed may
    /// appear — not on the screen, not anywhere Muxi draws from.
    func testHiddenPasswordPrompt() throws {
        let s = try bashSession()
        s.run("read -s -p 'Password: ' pw; echo; echo \"got ${#pw} chars\"")
        try s.waitFor("Password:")
        s.send(.type("hunter2"), .softReturn)
        try s.waitFor("got 7 chars")
        assertScreensMatch(s)
        XCTAssertFalse(s.muxi.screen.text.contains("hunter2"))
        XCTAssertFalse(s.muxi.screen.history.joined().contains("hunter2"))
    }

    func testEchoOffWithStty() throws {
        let s = try bashSession()
        s.run("stty -echo; read line; stty echo; echo \"[$line]\"")
        s.send(.type("not shown"), .softReturn)
        try s.waitFor("[not shown]")
        assertScreensMatch(s)
    }

    func testReverseHistorySearch() throws {
        let s = try bashSession()
        s.run("echo alpha-one")
        s.run("echo beta-two")
        s.send(.ctrl("r"), .type("alp"))
        assertScreensMatch(s, CompareOptions(), "reverse-i-search")
        s.send(.softReturn)
        assertScreensMatch(s)
    }

    func testViModeLineEditing() throws {
        let s = try bashSession()
        s.run("set -o vi")
        s.send(.type("echo hello world"), .key(.escape), .type("b"), .type("cw"), .type("there"), .softReturn)
        try s.waitFor("hello there")
        assertScreensMatch(s)
    }

    /// zsh's prompt: a right prompt, and PROMPT_SP — the inverse `%` it prints
    /// after output that did not end in a newline, which leans on exactly how the
    /// terminal wraps at the margin.
    func testZshPromptsAndMenuCompletion() throws {
        try requireProgram("zsh")
        let s = try bashSession(files: [
            ".zshrc": "PROMPT='%# '\nRPROMPT='[%?]'\nautoload -U compinit; compinit -u\nzstyle ':completion:*' menu select\n",
            "alpha.txt": "", "alpine.txt": "", "beta.txt": "",
        ])
        s.run("zsh")
        try s.waitFor("[0]")
        s.run("echo zsh-ok; false")
        assertScreensMatch(s, CompareOptions(), "right prompt shows the status")
        s.run("printf 'no newline at the end'")
        assertScreensMatch(s, CompareOptions(), "PROMPT_SP marker")
        s.send(.type("ls al"), .key(.tab), .key(.tab), quiet: 0.3)
        assertScreensMatch(s, CompareOptions(), "menu completion")
        s.send(.ctrl("c"))
        s.send(.type("echo " + String(repeating: "long-", count: 30)), quiet: 0.2)
        assertScreensMatch(s, CompareOptions(), "a line that wraps")
        s.send(.ctrl("c"), .type("exit"), .softReturn, quiet: 0.3)
    }

    /// fish recolours the line as it is typed and shows a suggestion after the
    /// cursor in a dim colour.
    func testFishHighlightingAndAutosuggestion() throws {
        try requireProgram("fish")
        let s = try bashSession()
        s.run("fish --no-config -C 'set -g fish_greeting; function fish_prompt; echo -n \"fish> \"; end'")
        try s.waitFor("fish>")
        s.run("echo fish-one")
        s.send(.type("ech"))
        assertScreensMatch(s, CompareOptions(), "an unknown command, coloured as one")
        s.send(.type("o"))
        assertScreensMatch(s, CompareOptions(), "a known command and its suggestion")
        s.send(.key(.right))
        assertScreensMatch(s, CompareOptions(), "suggestion accepted")
        s.send(.softReturn, .type("exit"), .softReturn, quiet: 0.3)
    }

    /// `cat` of a binary file leaves a terminal in whatever state its bytes
    /// asked for — line drawing, inverse, the alternate screen — and `reset`
    /// is how the user gets it back. Muxi must survive the bytes and come back.
    func testResetAfterBinaryGarbage() throws {
        try requireProgram("python3")
        let s = try bashSession()
        s.run("python3 -c 'import random,sys; random.seed(7); sys.stdout.buffer.write(bytes(random.randrange(256) for _ in range(6000)))'", quiet: 0.5)
        s.send(.ctrl("c"), .ctrl("u"))
        s.run("reset", quiet: 1.5)
        s.run("echo terminal-is-back 中文")
        try s.waitFor("terminal-is-back")
        assertScreensMatch(s, CompareOptions(), "after reset")
        let modes = s.muxi.screen.modes
        XCTAssertEqual(modes.alternateScreen, false)
        XCTAssertEqual(modes.insertMode, false)
        XCTAssertEqual(modes.autowrap, true)
        XCTAssertEqual(modes.cursorVisible, true)
    }
}
