import XCTest
@testable import Muxi

final class TerminalBufferTests: XCTestCase {
    func testPutAndScroll() {
        let buffer = TerminalBuffer(cols: 4, rows: 2)

        Array("abcd\r\nefghij".utf8).forEach { byte in
            buffer.put(Character(UnicodeScalar(byte)))
        }

        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(snapshot.rows, 2)
        XCTAssertEqual(rowText(snapshot, 0), "efgh")
        XCTAssertEqual(rowText(snapshot, 1), "ij  ")
        XCTAssertEqual(snapshot.cursorRow, 1)
        XCTAssertEqual(snapshot.cursorCol, 2)
    }

    /// The home screen's session card draws its preview in the session's own ANSI
    /// colours, so the colour has to survive the trip out of the buffer — and a
    /// run has to break exactly where the colour does.
    func testTailRunsSplitOnColourAndDropTrailingBlanks() {
        let buffer = TerminalBuffer(cols: 8, rows: 1)
        "ok".forEach { buffer.put($0) }
        buffer.currentStyle.foregroundColor = .ansi(2)
        "go".forEach { buffer.put($0) }

        let lines = buffer.tailRuns(rows: 1)
        XCTAssertEqual(lines.count, 1)
        XCTAssertEqual(lines[0].text, "okgo", "the trailing blanks are padding, not output")
        XCTAssertEqual(
            lines[0].runs,
            [
                PreviewRun(text: "ok", color: .defaultForeground),
                PreviewRun(text: "go", color: .ansi(2))
            ]
        )
    }

    func testResizeKeepsVisibleCells() {
        let buffer = TerminalBuffer(cols: 4, rows: 2)
        "abcdwxyz".forEach { buffer.put($0) }

        buffer.resize(cols: 3, rows: 2)

        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(rowText(snapshot, 0), "abc")
        XCTAssertEqual(rowText(snapshot, 1), "wxy")
    }

    func testScrollbackStoresMainScreenRows() {
        let buffer = TerminalBuffer(cols: 4, rows: 2, maxScrollbackRows: 8)
        Array("aaaa\r\nbbbb\r\ncccc".utf8).forEach { byte in
            buffer.put(Character(UnicodeScalar(byte)))
        }

        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(snapshot.scrollbackRows, 1)
        XCTAssertEqual(historyRowText(snapshot, 0), "aaaa")
        XCTAssertEqual(rowText(snapshot, 0), "bbbb")
        XCTAssertEqual(rowText(snapshot, 1), "cccc")
    }

    func testDeltaSnapshotCarriesOnlyNewScrollbackRows() {
        let buffer = TerminalBuffer(cols: 4, rows: 2, maxScrollbackRows: 8)
        Array("aaaa\r\nbbbb\r\ncccc".utf8).forEach { byte in
            buffer.put(Character(UnicodeScalar(byte)))
        }

        let first = buffer.takeDirtySnapshot(scrollbackMode: .delta)
        XCTAssertEqual(first.scrollbackMode, .delta)
        XCTAssertEqual(first.scrollbackRows, 1)
        XCTAssertEqual(first.scrollbackDroppedRows, 0)
        XCTAssertEqual(deltaRowText(first, 0), "aaaa")

        Array("\r\ndddd".utf8).forEach { byte in
            buffer.put(Character(UnicodeScalar(byte)))
        }

        let second = buffer.takeDirtySnapshot(scrollbackMode: .delta)
        XCTAssertEqual(second.scrollbackMode, .delta)
        XCTAssertEqual(second.scrollbackRows, 2)
        XCTAssertEqual(second.scrollbackDroppedRows, 0)
        XCTAssertEqual(second.scrollbackCells.count, 4)
        XCTAssertEqual(deltaRowText(second, 0), "bbbb")
    }

    func testAlternateScreenDoesNotWriteScrollback() {
        let buffer = TerminalBuffer(cols: 4, rows: 2, maxScrollbackRows: 8)
        buffer.useAlternateScreen(true, clear: true)
        Array("aaaa\r\nbbbb\r\ncccc".utf8).forEach { byte in
            buffer.put(Character(UnicodeScalar(byte)))
        }

        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(snapshot.scrollbackRows, 0)
        XCTAssertEqual(rowText(snapshot, 0), "bbbb")
        XCTAssertEqual(rowText(snapshot, 1), "cccc")
    }

    private func rowText(_ snapshot: TerminalSnapshot, _ row: Int) -> String {
        String((0..<snapshot.cols).map { snapshot.cell(row: row, col: $0).character })
    }

    private func historyRowText(_ snapshot: TerminalSnapshot, _ row: Int) -> String {
        String((0..<snapshot.cols).map { snapshot.historyCell(row: row, col: $0).character })
    }

    private func deltaRowText(_ snapshot: TerminalSnapshot, _ row: Int) -> String {
        String((0..<snapshot.cols).map { snapshot.scrollbackCells[row * snapshot.cols + $0].character })
    }
}
