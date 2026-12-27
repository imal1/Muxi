import XCTest
@testable import Muxi

final class TerminalEngineTests: XCTestCase {
    func testBulkWritesShareOneFrameAndPreserveTheLastRows() {
        let engine = TerminalEngine(scrollbackRows: 2)
        let frame = expectation(description: "single coalesced frame")
        let full = expectation(description: "next full snapshot")
        // The callback executes on the engine queue. Both feeds are queued before
        // its next render, independently of how busy the test runner is.
        engine.resize(cols: 10, rows: 2) { initial in
            XCTAssertEqual(initial.cellMode, .full)
            XCTAssertEqual(initial.cells.count, 20)
            engine.feed(Array(repeating: 65, count: 300)) { delta in
                XCTAssertEqual(delta.cellMode, .delta)
                XCTAssertEqual(delta.scrollbackMode, .delta)
                XCTAssertEqual(delta.scrollbackRows, 2)
                XCTAssertEqual(delta.dirtyRows, IndexSet(0..<2))
                XCTAssertEqual(String(delta.cells.map(\.character)), String(repeating: "B", count: 20))
                frame.fulfill()
                engine.snapshot { snapshot in
                    XCTAssertEqual(snapshot.cellMode, .full)
                    XCTAssertEqual(snapshot.scrollbackMode, .full)
                    XCTAssertTrue(snapshot.dirtyRows.isEmpty)
                    XCTAssertEqual(snapshot.cells, delta.cells)
                    XCTAssertEqual(snapshot.scrollbackCells.count, 20)
                    XCTAssertEqual(snapshot.historyCell(row: 1, col: 0).character, "B")
                    full.fulfill()
                }
            }
            engine.feed(Array(repeating: 66, count: 300)) { _ in
                XCTFail("a second bulk write should be part of the scheduled frame")
            }
        }
        wait(for: [frame, full], timeout: 5, enforceOrder: true)
    }

    func testInteractiveWriteFlushesABulkFrameAndCancelsItsDeferredDelivery() {
        let engine = TerminalEngine()
        let tail = expectation(description: "preview taken after pending work")
        engine.resize(cols: 16, rows: 2) { _ in
            engine.feed(Array(repeating: 65, count: 256)) { _ in
                XCTFail("the interactive write already flushed this update")
            }
            engine.feed(Array("\r\n\u{1B}[32mprompt>".utf8)) { snapshot in
                XCTAssertEqual(snapshot.cellMode, .delta)
                XCTAssertEqual(snapshot.cursorCol, 7)
                XCTAssertEqual(snapshot.cell(row: 1, col: 6).character, ">")
                engine.tail(rows: 2) { lines in
                    XCTAssertEqual(lines.map(\.text), [String(repeating: "A", count: 16), "prompt>"])
                    XCTAssertEqual(lines.last?.runs.first?.color, .ansi(2))
                    tail.fulfill()
                }
            }
        }
        wait(for: [tail], timeout: 5)
    }
}
