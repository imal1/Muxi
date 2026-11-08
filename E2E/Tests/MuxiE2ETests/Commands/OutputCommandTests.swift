import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// Everyday commands whose output is colour, alignment and box drawing — the
/// output a terminal is judged on at a glance.
final class OutputCommandTests: XCTestCase {
    private let notes = "the quick brown fox\njumps over\nthe lazy dog\nFOX again, and a fox\n"

    func testLsColourLongListing() throws {
        let s = try bashSession(files: ["a.txt": "a", "b.sh": "#!/bin/sh\n", "dir/c": ""])
        s.run("chmod +x b.sh; ln -s a.txt link; ls -la --color=always --time-style=+%Y")
        assertScreensMatch(s)
    }

    func testLsColumnsOfManyNames() throws {
        let s = try bashSession()
        s.run("ls -C --color=always /usr/bin | head -30")
        assertScreensMatch(s)
    }

    func testTreeDrawsBoxes() throws {
        try requireProgram("tree")
        let s = try bashSession(files: ["proj/src/main.c": "", "proj/src/util/str.c": "", "proj/docs/读我.md": "", "proj/README": ""])
        s.run("tree -C proj")
        assertScreensMatch(s)
    }

    /// grep follows every coloured match with `ESC [ K`, which must not erase the
    /// rest of the line it is on.
    func testGrepColourMatches() throws {
        let s = try bashSession(files: ["notes.txt": notes])
        s.run("grep --color=always -n -i fox notes.txt")
        assertScreensMatch(s)
    }

    func testDiffColourUnified() throws {
        let s = try bashSession(files: ["a.txt": "one\ntwo\nthree\nfour\n", "b.txt": "one\n2\nthree\nfour\nfive 中文\n"])
        s.run("diff --color=always -u a.txt b.txt")
        assertScreensMatch(s)
    }

    func testGitLogGraphAndStatus() throws {
        try requireProgram("git")
        let s = try bashSession()
        s.run("git -c init.defaultBranch=main init -q r && cd r && git config user.email e2e@muxi && git config user.name e2e", quiet: 0.3)
        s.run("for i in 1 2 3; do echo $i > f; git add f; git commit -qm \"commit $i\"; done; git checkout -qb side; echo s > s; git add s; git commit -qm 'side work 中文'; git checkout -q main; git merge -q --no-edit side", quiet: 0.5)
        s.run("clear; git -c color.ui=always --no-pager log --graph --oneline --decorate --all")
        assertScreensMatch(s, CompareOptions(), "log graph")
        s.run("echo changed >> f; echo new > untracked; git -c color.ui=always status")
        assertScreensMatch(s, CompareOptions(), "status")
    }

    func testJqColourJSON() throws {
        try requireProgram("jq")
        let s = try bashSession()
        s.run("echo '{\"name\":\"Muxi\",\"tags\":[\"终端\",1,true,null],\"nested\":{\"x\":1.5}}' | jq -C .")
        assertScreensMatch(s)
    }

    func testColumnAlignsWideText() throws {
        let s = try bashSession()
        s.run("printf 'name\\tsize\\n中文名字\\t12\\nemoji😀\\t3\\nplain\\t100\\n' | column -t -s $'\\t'")
        assertScreensMatch(s)
    }

    func testPrintfAndEchoEscapes() throws {
        let s = try bashSession()
        s.run("printf '\\e[1mbold\\e[0m \\e[4munder\\e[24m \\e[7mrev\\e[27m \\e[38;5;196mred\\e[0m \\e[48;2;0;95;135m truecolour \\e[0m\\n'")
        s.run("echo -e 'tab\\there\\tand\\vvertical\\fform feed\\a bell'")
        assertScreensMatch(s)
    }

    func testSystemListings() throws {
        let s = try bashSession(cols: 100, rows: 30)
        s.run("ps -o pid,tty,stat,comm --forest; free -h; df -h / | cat")
        assertScreensMatch(s)
    }

    func testTputDrawsAScreen() throws {
        let s = try bashSession()
        s.run("tput clear; tput cup 2 4; tput bold; tput setaf 2; printf 'Title'; tput sgr0; tput cup 4 4; tput rev; printf ' menu '; tput sgr0; tput cup 6 0; tput el; tput setab 4; tput el; tput sgr0; printf 'end\\n'")
        assertScreensMatch(s)
    }

    func testClearRemovesScrollback() throws {
        let s = try bashSession()
        s.run("seq 1 100", quiet: 0.3)
        s.run("clear")
        var options = CompareOptions()
        options.history = true
        assertScreensMatch(s, options)
    }

    func testLongOutputScrollsIntoHistory() throws {
        let s = try bashSession()
        s.run("yes 'output line 输出' | head -n 3000", quiet: 0.4)
        var options = CompareOptions()
        options.history = true
        assertScreensMatch(s, options)
    }

    func testWindowSizeAsTheShellSeesIt() throws {
        let s = try bashSession(cols: 72, rows: 20)
        s.run("stty size; tput cols; tput lines")
        assertScreensMatch(s)
        try s.resize(cols: 100, rows: 30)
        s.run("stty size; tput cols; tput lines")
        try s.waitFor("30 100")
        XCTAssertTrue(s.muxi.screen.text.contains("30 100"))
    }
}
