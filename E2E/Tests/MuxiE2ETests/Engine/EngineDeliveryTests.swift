import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// The path from the engine to the screen. The engine hands out deltas — only
/// the rows that changed — and the view merges them; a delta lost, reordered or
/// misapplied leaves a stale row on screen that no later output repairs.
final class EngineDeliveryTests: XCTestCase {
    private func assertViewMatchesModel(_ t: MuxiTerminal, _ context: String, file: StaticString = #filePath, line: UInt = #line) {
        let diff = ScreenDiff.compare(expected: t.modelScreen, actual: t.screen)
        XCTAssertTrue(diff.isEmpty, "\(context): the view's grid has drifted from the buffer\n\(diff)", file: file, line: line)
    }

    func testSmallFeedsDeliverImmediately() {
        let t = MuxiTerminal(cols: 20, rows: 5)
        for i in 0..<50 {
            t.feed("\(CSI)\(i % 5 + 1);1H\(CSI)2Kline \(i)", chunking: .whole)
        }
        assertViewMatchesModel(t, "after many small repaints")
    }

    func testLargeFeedsAreCoalesced() {
        let t = MuxiTerminal(cols: 40, rows: 10)
        let page = (0..<10).map { "\(CSI)\($0 + 1);1H" + String(repeating: Character(UnicodeScalar(65 + $0)!), count: 40) }.joined()
        for _ in 0..<5 {
            t.feed(page, chunking: .whole)
        }
        assertViewMatchesModel(t, "after full-screen repaints")
    }

    func testMixedSizesInterleaved() {
        let t = MuxiTerminal(cols: 30, rows: 8, seed: 42)
        var random = SeededRandom(seed: 7)
        for i in 0..<200 {
            let row = Int(random.next() % 8) + 1
            let big = random.next() % 4 == 0
            let text = big ? String(repeating: "\(i % 10)", count: 400) : "r\(i)"
            t.feed("\(CSI)\(row);1H\(text)", chunking: .random(maxChunk: 300))
        }
        assertViewMatchesModel(t, "after interleaved small and large feeds")
    }

    func testScrollbackDeltasAccumulate() {
        let t = MuxiTerminal(cols: 20, rows: 4, scrollback: 50)
        for i in 1...30 {
            t.feed("line \(i)\r\n", chunking: .whole)
        }
        XCTAssertEqual(t.screen.history, t.modelScreen.history)
        XCTAssertEqual(t.screen.history.last, "line 27")
    }

    func testScrollbackDropsOldestRowsPastTheLimit() {
        let t = MuxiTerminal(cols: 20, rows: 4, scrollback: 10)
        t.feed((1...100).map { "row \($0)" }.joined(separator: "\r\n"), chunking: .random(maxChunk: 40))
        XCTAssertEqual(t.screen.history.count, 10)
        XCTAssertEqual(t.screen.history, t.modelScreen.history)
        XCTAssertEqual(t.screen.history.first, "row 87")
    }

    /// Far past the limit, many times over, in random pieces: the buffer and the
    /// view both drop rows by moving a start and compact now and then, and both
    /// must still hold exactly the newest rows.
    func testHistoryStaysExactThroughManyCompactions() {
        let t = MuxiTerminal(cols: 30, rows: 5, scrollback: 300)
        for batch in 0..<20 {
            t.feed((0..<700).map { "b\(batch) line \($0)" }.joined(separator: "\r\n") + "\r\n", chunking: .random(maxChunk: 900))
            XCTAssertEqual(t.screen.history.count, 300)
            XCTAssertEqual(t.screen.history, t.modelScreen.history, "after batch \(batch)")
        }
        // Lines 696 to 699 and the empty cursor row are still on screen.
        XCTAssertEqual(t.screen.history.last, "b19 line 695")
    }

    /// The view draws history a row at a time, straight from the grid's storage,
    /// past a moving start — the rows it reads must be the ones the user scrolled
    /// to, cell for cell.
    func testViewReadsHistoryRowsInPlace() {
        let t = MuxiTerminal(cols: 12, rows: 3, scrollback: 50)
        t.feed((0..<400).map { "r\($0)" }.joined(separator: "\r\n"), chunking: .random(maxChunk: 60))
        let grid = t.viewGrid
        let history = t.modelScreen.history
        XCTAssertEqual(grid.scrollbackRows, history.count)
        for row in 0..<grid.scrollbackRows {
            guard let cells = grid.scrollbackRowCells(row) else { return XCTFail("row \(row) unreadable") }
            let text = String(String.UnicodeScalarView(cells.map(\.unicodeScalar))).replacingOccurrences(of: " +$", with: "", options: .regularExpression)
            XCTAssertEqual(text, history[row], "row \(row)")
            XCTAssertEqual(grid.scrollbackCell(row: row, col: 0).unicodeScalar, cells.first?.unicodeScalar)
        }
        XCTAssertNil(grid.scrollbackRowCells(grid.scrollbackRows))
        XCTAssertNil(grid.scrollbackRowCells(-1))
    }

    func testClearingHistoryAfterCompaction() {
        let t = MuxiTerminal(cols: 20, rows: 4, scrollback: 100)
        t.feed((0..<1000).map { "row \($0)" }.joined(separator: "\r\n"))
        t.feed("\(CSI)3J")
        XCTAssertEqual(t.screen.history, [])
        t.feed("\r\nafter\r\nmore\r\nlines\r\nnow")
        XCTAssertEqual(t.screen.history, t.modelScreen.history)
        // What was on screen when the history was cleared scrolls into it next.
        XCTAssertEqual(t.screen.history, ["row 996", "row 997", "row 998", "row 999"])
    }

    func testAlternateScreenHidesAndRestoresHistory() {
        let t = MuxiTerminal(cols: 20, rows: 4)
        t.feed((1...10).map { "main \($0)" }.joined(separator: "\r\n"))
        let history = t.screen.history
        t.feed("\(CSI)?1049hfull screen")
        XCTAssertEqual(t.screen.history, [], "the alternate screen has no scrollback")
        t.feed("\(CSI)?1049l")
        XCTAssertEqual(t.screen.history, history)
        assertViewMatchesModel(t, "after leaving the alternate screen")
    }

    func testResizeMidStream() {
        let t = MuxiTerminal(cols: 30, rows: 8)
        t.feed((1...20).map { "before \($0)" }.joined(separator: "\r\n"))
        t.resize(cols: 20, rows: 5)
        t.feed("\r\nafter resize\r\n中文")
        assertViewMatchesModel(t, "after shrinking")
        t.resize(cols: 50, rows: 12)
        t.feed("\r\nwider now")
        assertViewMatchesModel(t, "after growing")
    }

    func testResizeInAlternateScreenKeepsMainScreen() {
        let t = MuxiTerminal(cols: 30, rows: 6)
        t.feed("shell prompt $ ")
        t.feed("\(CSI)?1049h\(CSI)Heditor")
        t.resize(cols: 20, rows: 4)
        t.feed("\(CSI)?1049l")
        XCTAssertEqual(t.screen.text(row: 0), "shell prompt $")
        assertViewMatchesModel(t, "after leaving the alternate screen at a new size")
    }

    func testTitleAndModesTravelWithSnapshots() {
        let t = MuxiTerminal(cols: 20, rows: 4)
        t.feed("\(OSC)2;~/project\(BEL)\(CSI)?2004h\(CSI)?1000h\(CSI)?1006h")
        XCTAssertEqual(t.screen.title, "~/project")
        XCTAssertEqual(t.screen.modes.bracketedPaste, true)
        XCTAssertEqual(t.screen.modes.mouseTracking, true)
        XCTAssertEqual(t.screen.modes.sgrMouse, true)
    }

    func testEveryChunkingGivesTheSameScreen() {
        // An editor-like stream: alternate screen, regions, colours, wide text,
        // a title — cut every way, it must end in the same place.
        let stream = "\(CSI)?1049h\(CSI)22;0;0t\(CSI)1;24r\(CSI)?12h\(CSI)?25l\(OSC)2;vim\(BEL)"
            + (1...22).map { "\(CSI)\($0);1H\(CSI)38;5;\(100 + $0)m\($0) 行 \(String(repeating: "x", count: $0))\(CSI)0m\(CSI)K" }.joined()
            + "\(CSI)23;1H\(CSI)7m notes.txt [+] \(CSI)27m\(CSI)24;1H-- INSERT --\(CSI)?25h\(CSI)3;5H"
        let screens = [MuxiTerminal.Chunking.whole, .bytewise, .fixed(2), .fixed(3), .random(maxChunk: 5), .random(maxChunk: 300)].map { chunking -> String in
            let t = MuxiTerminal(cols: 40, rows: 24)
            t.feed(stream, chunking: chunking)
            return t.screen.text + "|\(t.screen.cursorRow),\(t.screen.cursorCol)"
        }
        XCTAssertEqual(Set(screens).count, 1)
    }
}
