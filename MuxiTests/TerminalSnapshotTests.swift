import XCTest
@testable import Muxi

final class TerminalSnapshotTests: XCTestCase {
    func testNoncontiguousDeltaPacksChangedRowsInScreenOrder() {
        let buffer = TerminalBuffer(cols: 4, rows: 4)
        _ = buffer.takeDirtySnapshot()
        buffer.moveCursor(row: 3, col: 1)
        buffer.put("B")
        buffer.moveCursor(row: 1, col: 2)
        buffer.put("A")
        let delta = buffer.takeDirtySnapshot(cellMode: .delta)
        XCTAssertEqual(delta.dirtyRows, IndexSet([1, 3]))
        XCTAssertEqual(String(delta.cells.map(\.character)), "  A  B  ")
        XCTAssertEqual(delta.cell(row: 3, col: 1).character, "B")
        XCTAssertTrue(delta.cell(row: 2, col: 1).isBlank)
        XCTAssertTrue(buffer.takeDirtySnapshot(cellMode: .delta).cells.isEmpty)
        XCTAssertEqual(buffer.takeDirtySnapshot().cell(row: 1, col: 2).character, "A")
    }

    func testOverflowBetweenSnapshotsAndResizeReplacesHistory() {
        let buffer = TerminalBuffer(cols: 3, rows: 1, maxScrollbackRows: 2)
        "abc\r\ndef\r\nghi\r\njkl".forEach(buffer.put)
        let delta = buffer.takeDirtySnapshot(scrollbackMode: .delta)
        XCTAssertEqual(delta.scrollbackRows, 2)
        XCTAssertEqual(delta.scrollbackDroppedRows, 1)
        XCTAssertEqual(String(delta.scrollbackCells.map(\.character)), "defghi")

        buffer.resize(cols: 2, rows: 1)
        let narrow = buffer.takeDirtySnapshot(scrollbackMode: .delta)
        XCTAssertEqual(narrow.scrollbackDroppedRows, 2)
        XCTAssertEqual(String(narrow.scrollbackCells.map(\.character)), "degh")
        buffer.resize(cols: 4, rows: 1)
        let wide = buffer.takeDirtySnapshot()
        XCTAssertEqual(String(wide.scrollbackCells.map(\.character)), "de  gh  ")
        XCTAssertEqual(String(wide.cells.map(\.character)), "jk  ")
        let clean = buffer.takeDirtySnapshot(scrollbackMode: .delta)
        XCTAssertTrue(clean.scrollbackCells.isEmpty)
        XCTAssertEqual(clean.scrollbackDroppedRows, 0)
    }

    func testResizingAlternateScreenPreservesHiddenMainScreenAndClampsCursor() {
        let buffer = TerminalBuffer(cols: 4, rows: 2)
        "12345678".forEach(buffer.put)
        buffer.useAlternateScreen(true, clear: true)
        buffer.put("X")
        buffer.resize(cols: 2, rows: 1)
        XCTAssertEqual(String(buffer.takeDirtySnapshot().cells.map(\.character)), "X ")
        buffer.useAlternateScreen(false, clear: false)
        let main = buffer.takeDirtySnapshot()
        XCTAssertEqual(String(main.cells.map(\.character)), "12")
        XCTAssertEqual(main.cursorRow, 0)
        XCTAssertEqual(main.cursorCol, 1)
        XCTAssertFalse(main.usesAlternateScreen)
    }

    func testDisabledHistoryAndWideScalarAtRightEdge() {
        let buffer = TerminalBuffer(cols: 3, rows: 1, maxScrollbackRows: -1)
        "xy中A".forEach(buffer.put)
        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(String(snapshot.cells.map(\.character)), "A  ")
        XCTAssertEqual(snapshot.scrollbackRows, 0)
        XCTAssertTrue(snapshot.scrollbackCells.isEmpty)
    }

    func testPreviewKeepsInteriorBlanksWithoutConsumingDirtyRows() {
        let buffer = TerminalBuffer(cols: 6, rows: 5)
        _ = buffer.takeDirtySnapshot()
        "one\r\n\r\ntwo  ".forEach(buffer.put)
        XCTAssertEqual(buffer.tailRuns(rows: 0), [])
        XCTAssertEqual(buffer.tailRuns(rows: 3).map(\.text), ["one", "", "two"])
        XCTAssertEqual(buffer.tailRuns(rows: 1).map(\.text), ["two"])
        XCTAssertEqual(buffer.takeDirtySnapshot().dirtyRows, IndexSet([0, 2]))
    }

    func testPaletteClampingAndConfirmationLeaveOtherFlagsAlone() {
        var cell = TerminalCell(scalar: 0xd800)
        XCTAssertEqual(cell.character, " ")
        cell.bold = true
        cell.unconfirmed = true
        cell.foregroundColor = .ansi(-1)
        cell.backgroundColor = .ansi(999)
        XCTAssertEqual(cell.foregroundColor, .ansi(0))
        XCTAssertEqual(cell.backgroundColor, .ansi(255))
        XCTAssertTrue(cell.unconfirmed)
        cell.unconfirmed = false
        XCTAssertFalse(cell.unconfirmed)
        XCTAssertTrue(cell.bold)
    }
}
