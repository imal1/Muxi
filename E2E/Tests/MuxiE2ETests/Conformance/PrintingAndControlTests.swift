import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// Printing, wrapping and the C0 controls — the ground every editor's repaint
/// stands on. Each case is checked against tmux, cut three ways.
final class PrintingAndControlTests: XCTestCase {
    func testPlainText() throws { try assertRendersLikeOracle("hello, world") }
    func testCarriageReturnOverwrites() throws { try assertRendersLikeOracle("abcdef\rXY") }
    func testLineFeedKeepsColumn() throws { try assertRendersLikeOracle("abc\ndef") }
    func testCRLF() throws { try assertRendersLikeOracle("one\r\ntwo\r\nthree") }
    func testBackspaceMovesLeftWithoutErasing() throws { try assertRendersLikeOracle("abc\u{8}\u{8}X") }
    func testBackspaceAtColumnZeroStays() throws { try assertRendersLikeOracle("\u{8}\u{8}A") }
    func testBackspaceSpaceBackspaceErases() throws { try assertRendersLikeOracle("abc\u{8} \u{8}") }

    // Autowrap and the pending-wrap state at the right margin.
    func testExactWidthLineLeavesWrapPending() throws { try assertRendersLikeOracle(String(repeating: "x", count: 24)) }
    func testWrapsOnTheNextCharacter() throws { try assertRendersLikeOracle(String(repeating: "x", count: 24) + "Y") }
    func testCarriageReturnCancelsPendingWrap() throws { try assertRendersLikeOracle(String(repeating: "x", count: 24) + "\rY") }
    func testLongLineWrapsAcrossRows() throws { try assertRendersLikeOracle(String(repeating: "0123456789", count: 6)) }
    func testWrapAtBottomScrolls() throws { try assertRendersLikeOracle(String(repeating: "abcdefghijklmnopqrstuvwxyz", count: 9)) }
    func testLineFeedAtBottomScrolls() throws { try assertRendersLikeOracle((1...12).map { "line \($0)" }.joined(separator: "\r\n")) }
    func testAutowrapOff() throws { try assertRendersLikeOracle("\(CSI)?7l" + String(repeating: "x", count: 30) + "END") }
    func testAutowrapBackOn() throws { try assertRendersLikeOracle("\(CSI)?7l" + String(repeating: "x", count: 30) + "\(CSI)?7h\r\n" + String(repeating: "y", count: 30)) }

    // Tabs move; they never paint. ncurses uses them for cursor motion, so a tab
    // that writes spaces wipes whatever the program is moving over.
    func testTabMovesToNextStop() throws { try assertRendersLikeOracle("a\tb\tc") }
    func testTabDoesNotEraseWhatItCrosses() throws { try assertRendersLikeOracle("0123456789ABCDEF\r\tX") }
    func testTabStopsAtLastColumn() throws { try assertRendersLikeOracle("\t\t\t\t\tZ") }
    func testSetAndClearTabStops() throws { try assertRendersLikeOracle("\(CSI)3g\(CSI)1;5H\(ESC)H\r\tA\r\n\tB") }
    func testCursorBackwardTabulation() throws { try assertRendersLikeOracle("\(CSI)1;20H\(CSI)Zx\(CSI)2Zy") }

    // Controls a terminal acts on or ignores.
    func testVerticalTabAndFormFeedAreLineFeeds() throws { try assertRendersLikeOracle("a\u{0b}b\u{0c}c") }
    func testBellIsSilent() throws { try assertRendersLikeOracle("a\u{07}b") }
    func testNulIsIgnored() throws { try assertRendersLikeOracle("a\u{0}b") }
    func testDeleteIsIgnored() throws { try assertRendersLikeOracle("a\u{7f}b") }
    func testShiftOutAndInDoNotPrint() throws { try assertRendersLikeOracle("a\u{0e}b\u{0f}c") }
    func testCancelAbortsAnEscapeSequence() throws { try assertRendersLikeOracle("a\(CSI)3\u{18}b") }
    func testControlInsideCSIIsExecuted() throws { try assertRendersLikeOracle("abc\(CSI)2\u{8}Dx") }

    // Index, next line, reverse index.
    func testIndex() throws { try assertRendersLikeOracle("ab\(ESC)Dcd") }
    func testIndexAtBottomScrolls() throws { try assertRendersLikeOracle("top\(CSI)8;1Hbottom\(ESC)Dx") }
    func testNextLine() throws { try assertRendersLikeOracle("ab\(ESC)Ecd") }
    func testReverseIndexAtTopScrollsDown() throws { try assertRendersLikeOracle("one\r\ntwo\(CSI)H\(ESC)Mzero") }

    func testFullReset() throws { try assertRendersLikeOracle("\(CSI)1;31mjunk\(CSI)?7l\(CSI)3;5r\(ESC)cclean") }
    func testScreenAlignment() throws { try assertRendersLikeOracle("\(ESC)#8") }
}
