import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// vim, driven the way a phone drives it: the system keyboard for text, the
/// toolbar for escape, arrows and ctrl. Every step's screen is compared with
/// tmux's, and what vim wrote to disk is read back at the end.
final class VimScenarioTests: XCTestCase {
    private let notes = (1...30).map { "line \($0): the quick brown fox" }.joined(separator: "\n") + "\n"

    private func vim(_ file: String = "notes.txt", files: [String: String]? = nil, setup: String = "", ready: String? = nil, cols: Int = 80, rows: Int = 24) throws -> EditorSession {
        _ = try requireTmux()
        guard Command.exists("vim") else { throw XCTSkip("vim is not installed") }
        let config = setup.isEmpty ? "" : " -c '\(setup)'"
        let session = try EditorSession(
            "vim -u DEFAULTS -i NONE -n --noplugin -c 'set ttimeoutlen=30'\(config) \(file)",
            cols: cols,
            rows: rows,
            files: files ?? [file: notes]
        )
        // The file's name is on the last line until a setup command's own output
        // replaces it; the empty-line tildes are there either way.
        try session.waitFor(ready ?? (setup.isEmpty ? file : "~"))
        return session
    }

    private func quit(_ session: EditorSession, _ command: String = "wq") {
        session.send(.key(.escape), .type(":\(command)"), .softReturn, quiet: 0.3)
    }

    func testOpensFile() throws {
        let s = try vim()
        assertScreensMatch(s, CompareOptions(), "after opening")
    }

    func testInsertTextAndSave() throws {
        let s = try vim()
        s.send(.type("O"), .type("Hello from Muxi"), .key(.escape))
        assertScreensMatch(s, CompareOptions(), "after inserting a line")
        quit(s)
        XCTAssertEqual(s.file("notes.txt")?.components(separatedBy: "\n").first, "Hello from Muxi")
    }

    func testSoftReturnSplitsLineInInsertMode() throws {
        let s = try vim(files: ["notes.txt": ""])
        s.send(.type("i"), .type("first"), .softReturn, .type("second"), .key(.escape))
        assertScreensMatch(s)
        quit(s)
        XCTAssertEqual(s.file("notes.txt"), "first\nsecond\n")
    }

    func testSoftReturnInNormalModeMovesToFirstNonBlank() throws {
        let s = try vim(files: ["notes.txt": "    alpha\n    beta\n"])
        s.send(.type("$"), .softReturn, .type("x"))
        assertScreensMatch(s)
        quit(s)
        XCTAssertEqual(s.file("notes.txt"), "    alpha\n    eta\n", "Return in normal mode lands on the first non-blank of the next line")
    }

    func testToolbarArrowsMoveInNormalMode() throws {
        let s = try vim()
        s.send(.key(.down), .key(.down), .key(.right), .key(.right), .key(.right), .type("x"))
        assertScreensMatch(s)
        quit(s)
        XCTAssertEqual(s.file("notes.txt")?.components(separatedBy: "\n")[2], "lin 3: the quick brown fox")
    }

    func testToolbarArrowsMoveInInsertMode() throws {
        let s = try vim(files: ["notes.txt": "abc\ndef\n"])
        s.send(.type("i"), .key(.down), .key(.right), .type("X"), .key(.up), .type("Y"), .key(.escape))
        assertScreensMatch(s)
        quit(s)
        // Up from column 2 of the second line keeps the column.
        XCTAssertEqual(s.file("notes.txt"), "abYc\ndXef\n", "an arrow in insert mode moves; it does not leave escape-letter debris")
    }

    func testHomeAndEndKeys() throws {
        let s = try vim(files: ["notes.txt": "middle of the line\n"])
        s.send(.type("5l"), .key(.end), .type("a!"), .key(.escape), .key(.home), .type("i>"), .key(.escape))
        assertScreensMatch(s)
        quit(s)
        XCTAssertEqual(s.file("notes.txt"), ">middle of the line!\n")
    }

    func testBackspaceInInsertMode() throws {
        let s = try vim(files: ["notes.txt": ""])
        s.send(.type("i"), .type("typo"), .backspace, .backspace, .type("ed"), .key(.escape))
        assertScreensMatch(s)
        quit(s)
        XCTAssertEqual(s.file("notes.txt"), "tyed\n")
    }

    func testChineseTextAndCursorAcrossWideCharacters() throws {
        let s = try vim(files: ["notes.txt": ""])
        s.send(.type("i"), .type("中文输入测试 abc"), .key(.escape))
        assertScreensMatch(s, CompareOptions(), "after typing CJK")
        s.send(.type("0"), .type("ll"), .type("x"))
        assertScreensMatch(s, CompareOptions(), "after moving over wide characters and deleting one")
        s.send(.type("i"), .type("改"), .key(.escape))
        assertScreensMatch(s, CompareOptions(), "after inserting between wide characters")
        quit(s)
        XCTAssertEqual(s.file("notes.txt"), "中文改入测试 abc\n", "ll steps two characters, wide or not; x deletes 输; i inserts before 入")
    }

    func testBackspaceOverChineseInInsertMode() throws {
        let s = try vim(files: ["notes.txt": ""])
        s.send(.type("i"), .type("中文ab"), .backspace, .backspace, .backspace, .key(.escape))
        assertScreensMatch(s)
        quit(s)
        XCTAssertEqual(s.file("notes.txt"), "中\n")
    }

    func testEmojiLine() throws {
        let s = try vim(files: ["notes.txt": "status: ✅ done 🎉 next\n"])
        s.send(.type("f"), .type("n"), .type("x"))
        assertScreensMatch(s)
        quit(s)
        XCTAssertEqual(s.file("notes.txt"), "status: ✅ doe 🎉 next\n")
    }

    func testVisualSelectionIsHighlighted() throws {
        let s = try vim()
        s.send(.type("V"), .type("jj"))
        assertScreensMatch(s, CompareOptions(), "visual line selection")
        s.send(.key(.escape), .ctrl("v"), .type("3l2j"))
        assertScreensMatch(s, CompareOptions(), "visual block selection")
        s.send(.type("d"))
        quit(s)
        // The block starts where the line selection left the cursor, on line 3.
        XCTAssertEqual(s.file("notes.txt")?.components(separatedBy: "\n")[2], " 3: the quick brown fox")
    }

    func testStatusLineAndRuler() throws {
        let s = try vim(setup: "set laststatus=2 ruler showmode", ready: "line 1")
        s.send(.type("i"))
        assertScreensMatch(s, CompareOptions(), "insert-mode status")
        s.send(.key(.escape))
        assertScreensMatch(s)
    }

    func testCommandLineEditing() throws {
        let s = try vim()
        s.send(.type(":s/quick/slow"), .key(.left), .key(.left), .backspace, .type("O"))
        assertScreensMatch(s, CompareOptions(), "editing on the command line")
        s.send(.softReturn)
        quit(s)
        XCTAssertEqual(s.file("notes.txt")?.components(separatedBy: "\n").first, "line 1: the sOow brown fox", "two lefts from the end, a backspace and an O")
    }

    func testScrollingDownAndUp() throws {
        let long = (1...300).map { "row \($0)" }.joined(separator: "\n") + "\n"
        let s = try vim(files: ["notes.txt": long])
        for (keys, label) in [
            ([Keystroke.ctrl("f")], "page down"), ([.ctrl("d")], "half page down"), ([.type("40j")], "40 lines down"),
            ([.ctrl("e"), .ctrl("e")], "scroll one line twice"), ([.ctrl("b")], "page up"), ([.ctrl("y")], "scroll back a line"),
            ([.type("G")], "end of file"), ([.type("gg")], "top of file"),
        ] {
            s.send(keys)
            assertScreensMatch(s, CompareOptions(), label)
        }
    }

    func testSearchHighlight() throws {
        let s = try vim(setup: "set hlsearch", ready: "line 1")
        s.send(.type("/brown"), .softReturn)
        assertScreensMatch(s, CompareOptions(), "hlsearch")
        s.send(.type("n"), .type("n"))
        assertScreensMatch(s)
    }

    func testSyntaxColoursAndLineNumbers() throws {
        let python = """
        import sys

        def greet(name: str) -> str:
            # A comment
            return f"hello, {name}!"

        if __name__ == "__main__":
            print(greet(sys.argv[1] if len(sys.argv) > 1 else "world"))

        """
        let s = try vim("sample.py", files: ["sample.py": python], setup: "set number cursorline")
        assertScreensMatch(s, CompareOptions(), "syntax highlighted python")
        s.send(.type("jjj"))
        assertScreensMatch(s, CompareOptions(), "cursorline moved")
    }

    func testTrueColourScheme() throws {
        let s = try vim("sample.c", files: ["sample.c": "int main(void) {\n    return 0; /* ok */\n}\n"], setup: "set termguicolors | hi Normal guifg=#d0d0d0 guibg=#1c1c1c | hi Comment guifg=#87af87", ready: "int main")
        assertScreensMatch(s)
    }

    func testSplitWindows() throws {
        let s = try vim()
        s.send(.type(":vsplit"), .softReturn)
        assertScreensMatch(s, CompareOptions(), "vertical split")
        s.send(.type(":split"), .softReturn)
        assertScreensMatch(s, CompareOptions(), "and a horizontal split")
        s.send(.ctrl("w"), .type("l"), .type("5j"))
        assertScreensMatch(s, CompareOptions(), "moved to the right window and down")
    }

    func testUndoRedo() throws {
        let s = try vim()
        s.send(.type("dd"), .type("dd"), .type("u"))
        assertScreensMatch(s, CompareOptions(), "after undo")
        s.send(.ctrl("r"))
        assertScreensMatch(s, CompareOptions(), "after redo")
        quit(s)
        XCTAssertEqual(s.file("notes.txt")?.components(separatedBy: "\n").first, "line 3: the quick brown fox")
    }

    func testBracketedPasteInInsertMode() throws {
        let s = try vim(files: ["notes.txt": ""], setup: "set autoindent")
        let pasted = "def f():\n    if x:\n        return 1\n    return 2"
        s.send(.type("i"), .paste(pasted), .key(.escape))
        assertScreensMatch(s)
        quit(s)
        XCTAssertEqual(s.file("notes.txt"), pasted + "\n", "a bracketed paste is inserted verbatim, with no auto-indent staircase")
    }

    func testLongLinesWrap() throws {
        let line = (1...40).map { "w\($0)" }.joined(separator: " ")
        let s = try vim(files: ["notes.txt": line + "\nshort\n"])
        s.send(.type("$"))
        assertScreensMatch(s, CompareOptions(), "at the end of a wrapped line")
        s.send(.type("j"), .type("k"), .type("0"))
        assertScreensMatch(s)
    }

    func testReplaceModeOverWideCharacters() throws {
        let s = try vim(files: ["notes.txt": "汉字abc汉字\n"])
        s.send(.type("l"), .type("R"), .type("xy"), .key(.escape))
        assertScreensMatch(s)
        quit(s)
        XCTAssertEqual(s.file("notes.txt"), "汉xybc汉字\n", "R replaces one character per character typed, whatever its width")
    }

    func testQuitWithoutSavingKeepsFile() throws {
        let s = try vim()
        s.send(.type("ggdG"))
        quit(s, "q!")
        XCTAssertEqual(s.file("notes.txt"), notes)
    }

    func testResizeRedraw() throws {
        let s = try vim()
        try s.tmux.raw(["resize-window", "-t", s.name, "-x", "60", "-y", "20"])
        s.muxi.resize(cols: 60, rows: 20)
        s.pump(quiet: 0.3)
        let diff = ScreenDiff.compare(
            expected: try s.tmux.capture(pane: s.pane, cols: 60, rows: 20),
            actual: s.muxi.screen
        )
        XCTAssertTrue(diff.isEmpty, "after resizing to 60x20:\n\(diff)")
    }
}
