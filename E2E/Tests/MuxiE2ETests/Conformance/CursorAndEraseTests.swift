import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// Cursor addressing and erasure: how every full-screen program places text.
final class CursorAndEraseTests: XCTestCase {
    private let grid = (1...8).map { "row\($0)-abcdefghijklmnop" }.joined(separator: "\r\n")

    func testCursorUp() throws { try assertRendersLikeOracle("\(CSI)5;5H\(CSI)2Ax") }
    func testCursorUpClampsAtTop() throws { try assertRendersLikeOracle("\(CSI)3;3H\(CSI)99Ax") }
    func testCursorDown() throws { try assertRendersLikeOracle("\(CSI)2Bx\(CSI)Bx") }
    func testCursorDownClampsAtBottom() throws { try assertRendersLikeOracle("\(CSI)99Bx") }
    func testCursorForward() throws { try assertRendersLikeOracle("\(CSI)5Cx\(CSI)Cy") }
    func testCursorForwardClampsAtMargin() throws { try assertRendersLikeOracle("\(CSI)99Cx") }
    func testCursorBack() throws { try assertRendersLikeOracle("abcdef\(CSI)3Dx") }
    func testZeroParameterMeansOne() throws { try assertRendersLikeOracle("abcdef\(CSI)0Dx\(CSI)0Ay") }
    func testCursorPositionDefaultsHome() throws { try assertRendersLikeOracle("abc\(CSI)Hx") }
    func testCursorPosition() throws { try assertRendersLikeOracle("\(CSI)4;10Hx\(CSI)8;24Hy") }
    func testCursorPositionClamps() throws { try assertRendersLikeOracle("\(CSI)99;99Hx") }
    func testCursorPositionMissingRow() throws { try assertRendersLikeOracle("\(CSI);7Hx") }
    func testHorizontalVerticalPosition() throws { try assertRendersLikeOracle("\(CSI)3;3fx") }
    func testCursorHorizontalAbsolute() throws { try assertRendersLikeOracle("abcdefgh\(CSI)3Gx\(CSI)Gy") }
    func testVerticalPositionAbsolute() throws { try assertRendersLikeOracle("abc\(CSI)5dx") }
    func testHorizontalPositionAbsolute() throws { try assertRendersLikeOracle("\(CSI)2;1H\(CSI)10`x") }
    func testCursorNextLine() throws { try assertRendersLikeOracle("abcdef\(CSI)2Ex") }
    func testCursorPrecedingLine() throws { try assertRendersLikeOracle("\(CSI)6;6H\(CSI)3Fx") }
    func testSaveRestoreCursorESC() throws { try assertRendersLikeOracle("\(CSI)3;4H\(ESC)7\(CSI)Hmoved\(ESC)8X") }
    func testSaveRestoreCursorCSI() throws { try assertRendersLikeOracle("\(CSI)3;4H\(CSI)s\(CSI)Hmoved\(CSI)uX") }
    func testSaveRestoreKeepsAttributes() throws { try assertRendersLikeOracle("\(CSI)1;31m\(ESC)7\(CSI)0mplain\(ESC)8bold-red") }
    func testRestoreWithoutSaveGoesHome() throws { try assertRendersLikeOracle("\(CSI)5;5H\(ESC)8X") }

    func testEraseBelow() throws { try assertRendersLikeOracle(grid + "\(CSI)4;6H\(CSI)J") }
    func testEraseAbove() throws { try assertRendersLikeOracle(grid + "\(CSI)4;6H\(CSI)1J") }
    func testEraseAll() throws { try assertRendersLikeOracle(grid + "\(CSI)4;6H\(CSI)2Jx") }
    func testEraseScrollbackKeepsScreen() throws { try assertRendersLikeOracle(grid + "\(CSI)3J") }
    func testEraseLineRight() throws { try assertRendersLikeOracle(grid + "\(CSI)2;6H\(CSI)K") }
    func testEraseLineLeft() throws { try assertRendersLikeOracle(grid + "\(CSI)2;6H\(CSI)1K") }
    func testEraseWholeLine() throws { try assertRendersLikeOracle(grid + "\(CSI)2;6H\(CSI)2K") }
    // A full-width line, then an erase: the wrap is pending, the cursor is past
    // the last character, and nothing is erased. top's header bar does this.
    func testEraseLineInPendingWrap() throws { try assertRendersLikeOracle("\(CSI)7m" + String(repeating: "x", count: 24) + "\(CSI)m\(CSI)K\r\nnext") }
    func testEraseCharactersInPendingWrap() throws { try assertRendersLikeOracle(String(repeating: "y", count: 24) + "\(CSI)3X") }
    func testEraseBelowInPendingWrap() throws { try assertRendersLikeOracle(grid + "\(CSI)3;1H" + String(repeating: "z", count: 24) + "\(CSI)J") }
    func testColumnModeClearsAndHomes() throws { try assertRendersLikeOracle(grid + "\(CSI)2;5r\(CSI)5;5H\(CSI)?3lX") }
    func testEraseCharacters() throws { try assertRendersLikeOracle(grid + "\(CSI)1;3H\(CSI)4X") }
    func testEraseCharactersPastMargin() throws { try assertRendersLikeOracle(grid + "\(CSI)1;20H\(CSI)99X") }

    // Erasing fills with the current background (xterm-256color declares `bce`),
    // which is how an editor paints a coloured background across empty space.
    func testEraseLineUsesBackgroundColour() throws { try assertRendersLikeOracle("\(CSI)44m\(CSI)2;1H\(CSI)K\(CSI)0m") }
    func testEraseDisplayUsesBackgroundColour() throws { try assertRendersLikeOracle("\(CSI)41m\(CSI)2J\(CSI)0mtext") }
    func testEraseCharactersUsesBackgroundColour() throws { try assertRendersLikeOracle("\(CSI)42mab\(CSI)5X\(CSI)0m") }
    func testScrollFillsWithBackgroundColour() throws { try assertRendersLikeOracle("\(CSI)8;1H\(CSI)45m\n\n\(CSI)0mx") }

    func testInsertCharacters() throws { try assertRendersLikeOracle("abcdefgh\(CSI)1;3H\(CSI)2@XY") }
    func testInsertCharactersPushesOffMargin() throws { try assertRendersLikeOracle(String(repeating: "z", count: 24) + "\(CSI)1;1H\(CSI)3@") }
    func testDeleteCharacters() throws { try assertRendersLikeOracle("abcdefgh\(CSI)1;3H\(CSI)2P") }
    func testDeleteCharactersWithBackground() throws { try assertRendersLikeOracle("abcdefgh\(CSI)1;3H\(CSI)43m\(CSI)2P\(CSI)0m") }
    func testInsertLines() throws { try assertRendersLikeOracle(grid + "\(CSI)3;5H\(CSI)2Lx") }
    func testDeleteLines() throws { try assertRendersLikeOracle(grid + "\(CSI)3;5H\(CSI)2Mx") }
    func testInsertLinesBeyondBottom() throws { try assertRendersLikeOracle(grid + "\(CSI)6;1H\(CSI)99L") }
    func testRepeatPrecedingCharacter() throws { try assertRendersLikeOracle("a\(CSI)5b|") }

    // Insert mode: typed characters push the rest of the line right. ncurses
    // switches it on to insert in the middle of a line.
    func testInsertMode() throws { try assertRendersLikeOracle("abcdef\(CSI)1;3H\(CSI)4hXY\(CSI)4lZ") }
    func testInsertModePushesOffMargin() throws { try assertRendersLikeOracle(String(repeating: "q", count: 24) + "\(CSI)1;1H\(CSI)4hAB") }
}
