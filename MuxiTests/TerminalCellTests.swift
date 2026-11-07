import XCTest
@testable import Muxi

final class TerminalCellTests: XCTestCase {
    func testCellStrideIsEightBytes() {
        // Several sessions stay resident at once only while this holds. A field
        // added without thought would triple per-session memory silently.
        XCTAssertEqual(MemoryLayout<TerminalCell>.stride, 8)
    }

    func testFlagsCarryBoldIndependentlyOfColour() {
        var cell = TerminalCell()
        cell.bold = true
        cell.foregroundColor = .ansi(200)

        XCTAssertTrue(cell.bold)
        XCTAssertEqual(cell.foregroundColor, .ansi(200))

        cell.bold = false
        XCTAssertFalse(cell.bold)
        XCTAssertEqual(cell.foregroundColor, .ansi(200))
    }

    func testDefaultColoursAreDistinctFromPaletteIndexZero() {
        var cell = TerminalCell()
        XCTAssertEqual(cell.foregroundColor, .defaultForeground)
        XCTAssertEqual(cell.backgroundColor, .defaultBackground)

        cell.foregroundColor = .ansi(0)
        cell.backgroundColor = .ansi(0)
        XCTAssertEqual(cell.foregroundColor, .ansi(0))
        XCTAssertEqual(cell.backgroundColor, .ansi(0))

        cell.foregroundColor = .defaultForeground
        XCTAssertEqual(cell.foregroundColor, .defaultForeground)
        XCTAssertEqual(cell.backgroundColor, .ansi(0))
    }

    func testExtendedColoursSurviveTheBuffer() {
        let buffer = TerminalBuffer(cols: 4, rows: 1)
        let parser = VTParser()
        parser.parse(Array("\u{1b}[38;5;200m\u{1b}[48;5;17mX".utf8), into: buffer)

        let cell = buffer.takeDirtySnapshot().cell(row: 0, col: 0)
        XCTAssertEqual(cell.character, "X")
        XCTAssertEqual(cell.foregroundColor, .ansi(200))
        XCTAssertEqual(cell.backgroundColor, .ansi(17))
    }

    func testBrightColoursMapToTheUpperEight() {
        let buffer = TerminalBuffer(cols: 4, rows: 1)
        let parser = VTParser()
        parser.parse(Array("\u{1b}[91;102mX".utf8), into: buffer)

        let cell = buffer.takeDirtySnapshot().cell(row: 0, col: 0)
        XCTAssertEqual(cell.foregroundColor, .ansi(9))
        XCTAssertEqual(cell.backgroundColor, .ansi(10))
    }

    /// A cell holds a palette index, so a truecolour triplet becomes the nearest
    /// entry of the 256-colour palette — and the parameters after it are still
    /// read as their own.
    func testTruecolourParametersMapToNearestPaletteEntryRatherThanMisread() {
        let buffer = TerminalBuffer(cols: 4, rows: 1)
        let parser = VTParser()
        parser.parse(Array("\u{1b}[38;2;10;20;30;1mX".utf8), into: buffer)

        let cell = buffer.takeDirtySnapshot().cell(row: 0, col: 0)
        XCTAssertTrue(cell.bold, "the bold parameter after a truecolour triplet must still apply")
        XCTAssertEqual(cell.foregroundColor, .ansi(233))
    }
}
