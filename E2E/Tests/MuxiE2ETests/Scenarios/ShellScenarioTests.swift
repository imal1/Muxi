import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// The shell itself: readline is the editor a user is in most of the time, and
/// it edits a line in place with relative cursor motion, so a column lost here
/// shows up as a prompt that wanders.
final class ShellScenarioTests: XCTestCase {
    private func bash(cols: Int = 80, rows: Int = 24) throws -> EditorSession {
        _ = try requireTmux()
        let s = try EditorSession(
            // bash takes no prompt from the environment, and the bench runs as
            // root, so the prompt is set by an rc file to be the same everywhere.
            "bash --noprofile --rcfile .e2erc -i",
            cols: cols,
            rows: rows,
            environment: ["HISTFILE": "/dev/null", "INPUTRC": "/dev/null", "TMUX": ""],
            files: [".e2erc": "PS1='$ '\n", "alpha.txt": "a\n", "beta.txt": "b\n", "gamma-中文.txt": "g\n"]
        )
        try s.waitFor("$")
        return s
    }

    func testPromptAndCommandOutput() throws {
        let s = try bash()
        s.send(.type("echo hello; printf '%s\\n' 中文 ok"), .softReturn)
        assertScreensMatch(s)
    }

    func testLineEditingWithArrowsAndInsert() throws {
        let s = try bash()
        s.send(.type("echo world"), .key(.left), .key(.left), .key(.left), .key(.left), .key(.left), .type("hello "))
        assertScreensMatch(s, CompareOptions(), "inserted in the middle of the line")
        s.send(.key(.home), .key(.deleteForward), .type("E"), .key(.end), .type("!"))
        assertScreensMatch(s, CompareOptions(), "home, delete, end")
        s.send(.softReturn)
        assertScreensMatch(s)
    }

    func testReadlineControlChords() throws {
        let s = try bash()
        s.send(.type("one two three"), .ctrl("w"))
        assertScreensMatch(s, CompareOptions(), "ctrl-w")
        s.send(.ctrl("a"), .type("# "), .ctrl("e"), .type(" four"))
        assertScreensMatch(s, CompareOptions(), "ctrl-a / ctrl-e")
        s.send(.ctrl("u"))
        assertScreensMatch(s, CompareOptions(), "ctrl-u")
    }

    func testMetaChordsFromTheToolbar() throws {
        let s = try bash()
        s.send(.type("alpha beta gamma"), .alt("b"), .alt("b"), .alt("d"))
        assertScreensMatch(s)
    }

    func testLongLineWrapsAndBackspacesAcrossTheWrap() throws {
        let s = try bash(cols: 40, rows: 12)
        s.send(.type("echo " + String(repeating: "x", count: 34) + "yyyyyy"))
        assertScreensMatch(s, CompareOptions(), "wrapped at the margin")
        s.send(.backspace, .backspace, .backspace, .backspace, .backspace, .backspace, .backspace)
        assertScreensMatch(s, CompareOptions(), "backspaced back across the wrap")
        s.send(.key(.left), .key(.left), .type("ZZ"))
        assertScreensMatch(s, CompareOptions(), "edited before the wrap")
    }

    func testChineseInputAndBackspace() throws {
        let s = try bash()
        s.send(.type("echo 你好世界"), .backspace, .backspace, .type("中文"))
        assertScreensMatch(s, CompareOptions(), "before running")
        s.send(.softReturn)
        assertScreensMatch(s)
    }

    func testHistoryWithArrows() throws {
        let s = try bash()
        s.send(.type("echo first"), .softReturn, .type("echo second"), .softReturn, .key(.up), .key(.up))
        assertScreensMatch(s, CompareOptions(), "recalled the first command")
        s.send(.key(.down), .softReturn)
        assertScreensMatch(s)
    }

    /// A completion with nothing to complete rings the bell. A bell that prints
    /// as a character puts junk on the line every time the user presses tab.
    func testTabCompletionBellLeavesNoMark() throws {
        let s = try bash()
        s.send(.type("cat zzz"), .key(.tab))
        assertScreensMatch(s, CompareOptions(), "after a bell")
        s.send(.ctrl("u"), .type("cat al"), .key(.tab))
        assertScreensMatch(s, CompareOptions(), "after a completion")
        s.send(.ctrl("u"), .type("ls "), .key(.tab), .key(.tab))
        assertScreensMatch(s, CompareOptions(), "after listing candidates")
    }

    func testClearScreen() throws {
        let s = try bash()
        s.send(.type("seq 1 50"), .softReturn)
        s.send(.ctrl("l"))
        assertScreensMatch(s, CompareOptions(), "ctrl-l")
        s.send(.type("printf '\\033[H\\033[2J'"), .softReturn)
        assertScreensMatch(s, CompareOptions(), "clear by escape")
    }

    func testInterruptWithControlC() throws {
        let s = try bash()
        s.send(.type("sleep 30"), .softReturn, .ctrl("c"))
        assertScreensMatch(s)
    }

    func testColouredLsOutput() throws {
        let s = try bash()
        s.send(.type("mkdir -p dir && ls --color=always -F"), .softReturn)
        assertScreensMatch(s)
    }

    func testScrollbackAfterLongOutput() throws {
        let s = try bash()
        s.send(.type("seq 1 120"), .softReturn, quiet: 0.3)
        var options = CompareOptions()
        options.history = true
        assertScreensMatch(s, options)
    }

    func testLessPager() throws {
        guard Command.exists("less") else { throw XCTSkip("less is not installed") }
        let s = try bash()
        s.send(.type("seq 1 500 | sed 's/$/ some text/' > long.txt && LESS= less long.txt"), .softReturn)
        try s.waitFor("long.txt")
        for (keys, label) in [
            ([Keystroke.type(" ")], "page forward"), ([.type("j"), .type("j")], "line forward"),
            ([.type("b")], "page back"), ([.key(.down), .key(.down)], "arrow down"), ([.type("G")], "end"),
            ([.type("/77"), .softReturn], "search"), ([.type("g")], "start"),
        ] {
            s.send(keys)
            assertScreensMatch(s, CompareOptions(), label)
        }
        s.send(.type("q"))
        assertScreensMatch(s, CompareOptions(), "back at the shell")
    }

    func testVimFromTheShellRestoresTheShellScreen() throws {
        guard Command.exists("vim") else { throw XCTSkip("vim is not installed") }
        let s = try bash()
        s.send(.type("echo before"), .softReturn, .type("vim -u DEFAULTS -i NONE -n alpha.txt"), .softReturn)
        try s.waitFor("alpha.txt")
        s.send(.type(":q"), .softReturn, quiet: 0.3)
        assertScreensMatch(s, CompareOptions(), "after quitting vim")
        s.send(.type("echo after"), .softReturn)
        assertScreensMatch(s)
    }

    func testNestedTmux() throws {
        let s = try bash()
        s.send(.type("env -u TMUX tmux -L inner -f /dev/null new-session"), .softReturn, quiet: 0.5)
        assertScreensMatch(s, CompareOptions(), "inner tmux with its status line")
        s.send(.ctrl("b"), .type("%"), quiet: 0.4)
        assertScreensMatch(s, CompareOptions(), "split side by side")
        s.send(.type("printf '%s\\n' left-pane 中文"), .softReturn, .ctrl("b"), .key(.left))
        assertScreensMatch(s, CompareOptions(), "typed in a pane")
        s.send(.ctrl("b"), .type("\""), quiet: 0.4)
        assertScreensMatch(s, CompareOptions(), "split again")
        s.send(.type("seq 1 40"), .softReturn)
        assertScreensMatch(s, CompareOptions(), "output scrolled inside a split pane")
        s.send(.type("tmux -L inner kill-server"), .softReturn, quiet: 0.4)
    }
}
