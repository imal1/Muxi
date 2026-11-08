import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// Pagers: man, git's pager, less in its other modes, and the shell's own
/// `--More--`. They scroll with reverse index and scroll regions, and draw bold
/// and underline from overstrikes.
final class PagerCommandTests: XCTestCase {
    private static let manPage = """
    .TH DEMO 1 "2026" "Muxi" "Bench Manual"
    .SH NAME
    demo \\- a page for the bench to read
    .SH SYNOPSIS
    .B demo
    [\\fB\\-v\\fR] [\\fB\\-\\-width\\fR=\\fIcols\\fR] \\fIfile\\fR ...
    .SH DESCRIPTION
    .B demo
    reads each \\fIfile\\fR and does nothing with it, at length.
    .PP
    \(String(repeating: "This paragraph exists to be long enough to wrap and to push the page past one screen. ", count: 4))
    .SH OPTIONS
    .TP
    .B \\-v
    Be verbose.
    .TP
    .BI \\-\\-width= cols
    Lay the output out in \\fIcols\\fR columns.
    .SH 中文
    支持中文段落，粗体\\fB加粗\\fR与\\fI下划线\\fR。
    .SH SEE ALSO
    .BR less (1),
    .BR man (1)

    """

    func testManPageBoldUnderlineAndScrolling() throws {
        try requireProgram("man")
        let s = try bashSession(files: ["demo.1": Self.manPage])
        s.run("MANPAGER=less MANWIDTH=78 man -l demo.1")
        try s.waitFor("DEMO(1)")
        assertScreensMatch(s, CompareOptions(), "first page")
        s.send(.type(" "))
        assertScreensMatch(s, CompareOptions(), "next page")
        s.send(.type("k"), .type("k"), .type("k"))
        assertScreensMatch(s, CompareOptions(), "back three lines")
        s.send(.type("/width"), .softReturn)
        assertScreensMatch(s, CompareOptions(), "search")
        s.send(.type("q"))
        assertScreensMatch(s, CompareOptions(), "back at the shell")
    }

    func testGitLogInThePager() throws {
        try requireProgram("git")
        let s = try bashSession()
        s.run("git -c init.defaultBranch=main init -q r && cd r && git config user.email e2e@muxi && git config user.name e2e && for i in $(seq 1 40); do echo $i > f; git add f; git commit -qm \"commit number $i\"; done; clear", quiet: 1)
        s.run("git -c color.ui=always -c core.pager='less -R' log")
        try s.waitFor("commit number 40")
        assertScreensMatch(s, CompareOptions(), "first page")
        s.send(.type(" "), .type(" "))
        assertScreensMatch(s, CompareOptions(), "two pages on")
        s.send(.type("b"))
        assertScreensMatch(s, CompareOptions(), "a page back")
        s.send(.type("q"))
        assertScreensMatch(s)
    }

    func testGitDiffInThePager() throws {
        try requireProgram("git")
        let s = try bashSession()
        s.run("git -c init.defaultBranch=main init -q r && cd r && git config user.email e2e@muxi && git config user.name e2e && seq 1 60 > f && git add f && git commit -qm base && seq 1 60 | sed 's/^1/one/' > f; clear", quiet: 0.5)
        s.run("git -c color.ui=always -c core.pager='less -R' diff")
        try s.waitFor("diff --git")
        assertScreensMatch(s, CompareOptions(), "diff")
        s.send(.key(.pageDown))
        assertScreensMatch(s, CompareOptions(), "page down")
        s.send(.type("q"))
    }

    func testLessChopsLongLinesAndScrollsSideways() throws {
        let long = (1...40).map { "\($0): " + String(repeating: "wide-\($0) ", count: 20) }.joined(separator: "\n")
        let s = try bashSession(files: ["long.txt": long])
        s.run("less -S long.txt")
        try s.waitFor("long.txt")
        assertScreensMatch(s, CompareOptions(), "chopped")
        s.send(.key(.right), .key(.right))
        assertScreensMatch(s, CompareOptions(), "scrolled right")
        s.send(.key(.left))
        assertScreensMatch(s, CompareOptions(), "scrolled back")
        s.send(.type("q"))
    }

    func testLessFollowsAGrowingFile() throws {
        let s = try bashSession(files: ["log.txt": (1...30).map { "boot \($0)" }.joined(separator: "\n") + "\n"])
        s.run("less +F log.txt")
        try s.waitFor("Waiting for data")
        try s.append((1...5).map { "new entry \($0)" }.joined(separator: "\n") + "\n", to: "log.txt")
        s.pump(quiet: 1.5, timeout: 4)
        assertScreensMatch(s, CompareOptions(), "followed new lines")
        s.send(.ctrl("c"), .type("q"))
    }

    func testTailFollow() throws {
        let s = try bashSession(files: ["log.txt": "first\n"])
        s.run("tail -f log.txt")
        for batch in 1...3 {
            try s.append((1...4).map { "batch \(batch) line \($0) 日志" }.joined(separator: "\n") + "\n", to: "log.txt")
            s.pump(quiet: 1.2, timeout: 4)
        }
        assertScreensMatch(s, CompareOptions(), "tail -f")
        s.send(.ctrl("c"))
        assertScreensMatch(s)
    }

    /// The shell's own pager: completing with hundreds of candidates asks first,
    /// then shows them a screen at a time.
    func testCompletionListAndMorePrompt() throws {
        let s = try bashSession()
        s.send(.type("ls /usr/bin/"), .key(.tab), .key(.tab), quiet: 0.3)
        assertScreensMatch(s, CompareOptions(), "asked whether to show them all")
        s.send(.type("y"), quiet: 0.3)
        assertScreensMatch(s, CompareOptions(), "the first screen of candidates")
        s.send(.type(" "), quiet: 0.3)
        assertScreensMatch(s, CompareOptions(), "the next screen")
        s.send(.type("q"), .ctrl("u"))
        assertScreensMatch(s)
    }
}
