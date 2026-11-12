import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// Full-screen programs with boxes, colours, menus and their own key handling:
/// installers' dialogs, file managers, fuzzy finders, other editors, and a
/// second multiplexer.
final class InteractiveProgramTests: XCTestCase {
    func testDialogMenu() throws {
        try requireProgram("dialog")
        let s = try bashSession()
        s.run("dialog --menu 'Pick one 选一个' 14 44 4 1 Alpha 2 Bravo 3 Charlie 4 中文选项 2> choice.txt; clear")
        try s.waitFor("Pick one")
        assertScreensMatch(s, CompareOptions(), "menu")
        s.send(.key(.down), .key(.down))
        assertScreensMatch(s, CompareOptions(), "third item selected")
        s.send(.key(.enter), quiet: 0.3)
        XCTAssertEqual(s.file("choice.txt"), "3")
    }

    func testDialogChecklist() throws {
        try requireProgram("dialog")
        let s = try bashSession()
        s.run("dialog --checklist 'Choose' 12 40 3 a Apple off b Banana on c Cherry off 2> picks.txt; clear")
        try s.waitFor("Choose")
        s.send(.type(" "))
        assertScreensMatch(s, CompareOptions(), "toggled the first box")
        s.send(.key(.enter), quiet: 0.3)
        XCTAssertEqual(s.file("picks.txt")?.split(separator: " ").sorted(), ["a", "b"])
    }

    /// newt draws with the DEC line-drawing set, switched in and out per box.
    func testWhiptailYesNo() throws {
        try requireProgram("whiptail")
        let s = try bashSession()
        s.run("whiptail --yesno 'Proceed with the install?' 10 44; echo \"answer=$?\"")
        try s.waitFor("Proceed")
        assertScreensMatch(s, CompareOptions(), "yes/no box")
        s.send(.key(.tab))
        assertScreensMatch(s, CompareOptions(), "No focused")
        s.send(.key(.enter), quiet: 0.3)
        try s.waitFor("answer=1")
    }

    func testMidnightCommander() throws {
        try requireProgram("mc")
        let s = try bashSession(cols: 100, rows: 30, files: ["left/a.txt": "a", "left/b.txt": "b", "left/sub/c.txt": "c"])
        s.run("cd left && mc -u")
        try s.waitFor("Quit")
        s.pump(quiet: 0.5)
        assertScreensMatch(s, CompareOptions(), "two panels")
        s.send(.key(.down), .key(.down))
        assertScreensMatch(s, CompareOptions(), "moved down the panel")
        s.send(.key(.tab))
        assertScreensMatch(s, CompareOptions(), "the other panel")
        s.send(.key(.function(10)))
        assertScreensMatch(s, CompareOptions(), "quit confirmation")
        s.send(.key(.enter), quiet: 0.4)
    }

    func testFzfFiltersAndPicks() throws {
        try requireProgram("fzf")
        let s = try bashSession()
        s.run("printf 'apple\\nbanana\\ncherry\\ndate\\n中文条目\\n' | fzf > pick.txt")
        try s.waitFor("5/5")
        assertScreensMatch(s, CompareOptions(), "fzf")
        s.send(.type("an"))
        assertScreensMatch(s, CompareOptions(), "filtered")
        s.send(.key(.enter), quiet: 0.3)
        XCTAssertEqual(s.file("pick.txt"), "banana\n")
    }

    func testEmacsEditAndSave() throws {
        try requireProgram("emacs")
        let s = try bashSession(files: ["notes.txt": "existing line\n"])
        s.run("emacs -nw -Q notes.txt")
        try s.waitFor("notes.txt")
        s.pump(quiet: 0.4)
        assertScreensMatch(s, CompareOptions(), "emacs")
        s.send(.type("Hello from emacs 你好"), .softReturn)
        assertScreensMatch(s, CompareOptions(), "typed a line")
        s.send(.ctrl("x"), .ctrl("s"))
        try s.waitFor("Wrote")
        assertScreensMatch(s, CompareOptions(), "saved")
        s.send(.ctrl("x"), .ctrl("c"), quiet: 0.4)
        XCTAssertEqual(s.file("notes.txt"), "Hello from emacs 你好\nexisting line\n")
    }

    func testVimdiffColours() throws {
        try requireProgram("vim")
        let s = try bashSession(files: [
            "a.txt": (1...30).map { "line \($0)" }.joined(separator: "\n") + "\n",
            "b.txt": (1...30).map { $0 == 7 ? "line seven changed" : ($0 == 20 ? "line 20\nan added line" : "line \($0)") }.joined(separator: "\n") + "\n",
        ])
        s.run("vim -d -u DEFAULTS -i NONE -n a.txt b.txt")
        try s.waitFor("a.txt")
        assertScreensMatch(s, CompareOptions(), "diff")
        s.send(.type("]c"))
        assertScreensMatch(s, CompareOptions(), "next change")
        s.send(.type(":qa"), .softReturn, quiet: 0.3)
    }

    func testGnuScreenWindowsAndSplit() throws {
        try requireProgram("screen")
        let s = try bashSession(files: [".screenrc": "startup_message off\n"])
        s.run("screen")
        try s.waitFor("$")
        s.run("echo in-screen 第一")
        assertScreensMatch(s, CompareOptions(), "inside screen")
        s.send(.ctrl("a"), .type("c"), quiet: 0.3)
        s.run("echo second window")
        assertScreensMatch(s, CompareOptions(), "second window")
        s.send(.ctrl("a"), .type("S"), quiet: 0.3)
        assertScreensMatch(s, CompareOptions(), "split")
        s.send(.ctrl("a"), .type("\\"), quiet: 0.3)
        s.send(.type("y"), quiet: 0.4)
    }

    /// Ctrl-Z out of a full-screen program and back: the program leaves the
    /// alternate screen, the shell's screen comes back, and `fg` repaints.
    func testSuspendAndResumeVim() throws {
        try requireProgram("vim")
        let s = try bashSession(files: ["notes.txt": (1...10).map { "row \($0)" }.joined(separator: "\n") + "\n"])
        s.run("echo before-vim")
        s.run("vim -u DEFAULTS -i NONE -n notes.txt")
        try s.waitFor("notes.txt")
        s.send(.type("jjx"), .ctrl("z"), quiet: 0.3)
        try s.waitFor("Stopped")
        assertScreensMatch(s, CompareOptions(), "suspended")
        s.run("fg", quiet: 0.4)
        assertScreensMatch(s, CompareOptions(), "resumed")
        s.send(.type(":wq"), .softReturn, quiet: 0.3)
        XCTAssertEqual(s.file("notes.txt")?.components(separatedBy: "\n")[2], "ow 3")
    }
}
