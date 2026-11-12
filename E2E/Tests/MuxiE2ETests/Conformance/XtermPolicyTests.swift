import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// The handful of cases where tmux is not the reference. Muxi advertises
/// xterm-256color, so where tmux and xterm disagree xterm is what a program
/// written against that description expects, and these say so explicitly.
final class XtermPolicyTests: XCTestCase {
    private func muxi(_ text: String, cols: Int = 24, rows: Int = 4) -> MuxiTerminal {
        let terminal = MuxiTerminal(cols: cols, rows: rows)
        terminal.feed(text)
        return terminal
    }

    private func bytes(_ bytes: [UInt8], cols: Int = 24, rows: Int = 4) -> MuxiTerminal {
        let terminal = MuxiTerminal(cols: cols, rows: rows)
        terminal.feed(bytes, chunking: .bytewise)
        return terminal
    }

    // Pending wrap. xterm keeps the cursor on the last column with a flag;
    // tmux parks it one column further, so the two step back differently.
    func testBackspaceFromPendingWrapLandsOnSecondToLastColumn() {
        let t = muxi(String(repeating: "x", count: 24) + "\u{8}Y")
        XCTAssertEqual(t.screen.text(row: 0), String(repeating: "x", count: 22) + "Yx")
        XCTAssertEqual(t.screen.cursorRow, 0)
    }

    func testCursorBackFromPendingWrapLandsOnSecondToLastColumn() {
        let t = muxi(String(repeating: "x", count: 24) + "\(CSI)DY")
        XCTAssertEqual(t.screen.text(row: 0), String(repeating: "x", count: 22) + "Yx")
    }

    // Invalid UTF-8 shows as U+FFFD, one per bad sequence, as in xterm; tmux
    // drops it. Showing something is how the user learns the bytes were bad.
    func testInvalidByteShowsReplacement() {
        XCTAssertEqual(bytes([0x61, 0xff, 0x62]).screen.text(row: 0), "a\u{fffd}b")
    }

    func testTruncatedSequenceShowsOneReplacement() {
        let t = bytes([0x61, 0xe4, 0xb8] + Array("\(CSI)1mb".utf8))
        XCTAssertEqual(t.screen.text(row: 0), "a\u{fffd}b")
        XCTAssertTrue(t.screen.lines[0][2].style.bold, "the escape after the bad bytes still applies")
    }

    func testOverlongAndSurrogateEncodingsAreRejected() {
        let t = bytes([0xc0, 0xaf, 0x61, 0xed, 0xa0, 0x80, 0x62])
        XCTAssertFalse(t.screen.text(row: 0).contains("/"), "an overlong slash must not decode to a slash")
        XCTAssertTrue(t.screen.text(row: 0).contains("a"))
        XCTAssertTrue(t.screen.text(row: 0).hasSuffix("b"))
    }

    // A variation selector takes no column of its own: wcwidth gives it zero, and
    // so does every program on the host laying out the line.
    func testVariationSelectorTakesNoColumn() {
        let t = muxi("☺\u{fe0f}x")
        XCTAssertEqual(t.screen.cursorCol, 2)
    }

    // A stack of combining marks stays on its base character, however many there
    // are and whether or not they compose.
    func testStackedCombiningMarksTakeNoColumns() {
        let t = muxi("a\u{300}\u{316}b")
        XCTAssertEqual(t.screen.cursorCol, 2)
        XCTAssertEqual(t.screen.lines[0][1].text, "b")
    }

    // xterm's 1048 saves and restores the cursor; tmux does not implement it.
    func testMode1048SavesAndRestoresCursor() {
        let t = muxi("\(CSI)3;3H\(CSI)?1048h\(CSI)Hx\(CSI)?1048lY")
        XCTAssertEqual(t.screen.text(row: 0), "x")
        XCTAssertEqual(t.screen.text(row: 2), "  Y")
    }

    // Answers to queries. tmux answers for the program inside it, so these are
    // checked against what Muxi itself writes back.
    func testCursorPositionReport() {
        let t = muxi("\(CSI)3;7H\(CSI)6n")
        XCTAssertEqual(String(decoding: t.replies, as: UTF8.self), "\(CSI)3;7R")
    }

    func testCursorPositionReportInOriginMode() {
        let t = muxi("\(CSI)2;4r\(CSI)?6h\(CSI)2;2H\(CSI)6n")
        XCTAssertEqual(String(decoding: t.replies, as: UTF8.self), "\(CSI)2;2R")
    }

    func testDeviceStatusReport() {
        XCTAssertEqual(String(decoding: muxi("\(CSI)5n").replies, as: UTF8.self), "\(CSI)0n")
    }

    func testPrimaryDeviceAttributes() {
        let reply = String(decoding: muxi("\(CSI)c").replies, as: UTF8.self)
        XCTAssertTrue(reply.hasPrefix("\(CSI)?") && reply.hasSuffix("c"), reply)
    }

    func testQueriesThatAreNotAnsweredWriteNothing() {
        XCTAssertTrue(muxi("\(CSI)>c\(CSI)>0q\(OSC)11;?\(BEL)\(ESC)P+q436f\(ST)").replies.isEmpty)
    }

    func testRepliesAreHandedOutOnce() {
        let t = MuxiTerminal(cols: 10, rows: 3)
        t.feed("\(CSI)6n")
        t.feed("x")
        XCTAssertEqual(String(decoding: t.replies, as: UTF8.self), "\(CSI)1;1R")
    }

    // Sequences xterm implements and tmux does not, or implements differently.
    func testCursorForwardTabulation() {
        let t = muxi("\(CSI)2Ix")
        XCTAssertEqual(t.screen.cursorCol, 17)
    }

    func testHorizontalAndVerticalPositionRelative() {
        let t = muxi("ab\(CSI)3ax\(CSI)2ey")
        XCTAssertEqual(t.screen.text(row: 0), "ab   x")
        XCTAssertEqual(t.screen.text(row: 2), "      y")
    }

    func testRepeatWideCharacter() {
        XCTAssertEqual(muxi("中\(CSI)3b|").screen.text(row: 0), "中中中中|")
    }

    func testSoftResetClearsAttributesAndModes() {
        let t = muxi("\(CSI)7m\(CSI)4h\(CSI)?7l\(CSI)?1h\(CSI)!pplain")
        XCTAssertFalse(t.screen.lines[0][0].style.reverse)
        XCTAssertEqual(t.screen.modes.insertMode, false)
        XCTAssertEqual(t.screen.modes.autowrap, true)
        XCTAssertEqual(t.screen.modes.applicationCursorKeys, false, "the cursor keys go back to normal mode")
    }

    func testInsertLinesOutsideTheRegionIsIgnored() {
        let t = muxi("1\r\n2\r\n3\r\n4\(CSI)1;2r\(CSI)4;1H\(CSI)L")
        XCTAssertEqual(t.screen.textLines, ["1", "2", "3", "4"])
    }

    // Writing into either half of a wide character destroys the whole of it —
    // what the host, which measured the line, assumes happened.
    func testOverwritingTheRightHalfOfAWideCharacter() {
        XCTAssertEqual(muxi("中文\(CSI)1;2Hx").screen.text(row: 0), " x文")
    }

    func testErasingFromTheRightHalfOfAWideCharacter() {
        XCTAssertEqual(muxi("中文中文\(CSI)1;4H\(CSI)K").screen.text(row: 0), "中")
    }

    // A parameter is the host's to choose; a huge one must clamp, not trap.
    func testHugeParametersDoNotCrash() {
        let t = muxi("\(CSI)99999999999999999999999999;99999999999999999999Hx\(CSI)99999999999999999999@\(CSI)99999999999999999999b")
        XCTAssertEqual(t.screen.cursorRow, 3)
    }

    func testManyParametersDoNotGrowWithoutBound() {
        let t = muxi("\(CSI)" + String(repeating: "1;", count: 10_000) + "31mx")
        XCTAssertEqual(t.screen.text(row: 0), "x")
    }

    func testUnterminatedStringDoesNotSwallowTheScreenForever() {
        let t = muxi("\(ESC)Pnever terminated\(ESC)[1mbold")
        XCTAssertEqual(t.screen.text(row: 0), "bold")
        XCTAssertTrue(t.screen.lines[0][0].style.bold)
    }
}
