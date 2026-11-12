import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// Scroll regions — how an editor scrolls its text while its status and command
/// lines stay put, and how tmux keeps its own status line.
final class ScrollRegionTests: XCTestCase {
    private let grid = (1...8).map { "line\($0)" }.joined(separator: "\r\n")

    func testRegionMovesCursorHome() throws { try assertRendersLikeOracle(grid + "\(CSI)3;6rX") }
    func testLineFeedAtRegionBottomScrollsRegionOnly() throws { try assertRendersLikeOracle(grid + "\(CSI)2;5r\(CSI)5;1H\nNEW") }
    func testReverseIndexAtRegionTop() throws { try assertRendersLikeOracle(grid + "\(CSI)2;5r\(CSI)2;1H\(ESC)MNEW") }
    func testLineFeedBelowRegionDoesNotScrollIt() throws { try assertRendersLikeOracle(grid + "\(CSI)2;5r\(CSI)7;1H\nX\nY") }
    func testLineFeedAtScreenBottomOutsideRegion() throws { try assertRendersLikeOracle(grid + "\(CSI)1;6r\(CSI)8;1H\n\nZ") }
    func testCursorDownStopsAtRegionBottom() throws { try assertRendersLikeOracle(grid + "\(CSI)2;5r\(CSI)3;1H\(CSI)9Bx") }
    func testCursorUpStopsAtRegionTop() throws { try assertRendersLikeOracle(grid + "\(CSI)3;6r\(CSI)5;1H\(CSI)9Ax") }
    func testScrollUp() throws { try assertRendersLikeOracle(grid + "\(CSI)2;6r\(CSI)2S") }
    func testScrollDown() throws { try assertRendersLikeOracle(grid + "\(CSI)2;6r\(CSI)2T") }
    func testScrollUpWholeScreen() throws { try assertRendersLikeOracle(grid + "\(CSI)3S") }
    func testInsertLinesInsideRegion() throws { try assertRendersLikeOracle(grid + "\(CSI)2;5r\(CSI)3;1H\(CSI)L") }
    func testDeleteLinesInsideRegion() throws { try assertRendersLikeOracle(grid + "\(CSI)2;5r\(CSI)3;1H\(CSI)M") }
    func testResetRegion() throws { try assertRendersLikeOracle(grid + "\(CSI)2;5r\(CSI)r\(CSI)8;1H\nX") }
    func testInvalidRegionIgnored() throws { try assertRendersLikeOracle(grid + "\(CSI)5;5r\(CSI)8;1H\nX") }
    func testOriginMode() throws { try assertRendersLikeOracle(grid + "\(CSI)3;6r\(CSI)?6h\(CSI)1;1HX\(CSI)99;1HY\(CSI)?6l\(CSI)1;1HZ") }
    func testRegionWithBackgroundScroll() throws { try assertRendersLikeOracle(grid + "\(CSI)2;5r\(CSI)44m\(CSI)5;1H\n\(CSI)0m") }
}
