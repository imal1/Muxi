import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// The bench checks itself before it checks Muxi: a comparison that cannot see a
/// difference passes everything.
final class HarnessSelfTests: XCTestCase {
    func testOracleSeesText() throws {
        let tmux = try requireTmux()
        let screen = try tmux.render(Array("hi\r\nthere".utf8), cols: 10, rows: 3)
        XCTAssertEqual(screen.textLines, ["hi", "there", ""])
        XCTAssertEqual(screen.cursorRow, 1)
        XCTAssertEqual(screen.cursorCol, 5)
    }

    func testOracleSeesStyles() throws {
        let tmux = try requireTmux()
        let screen = try tmux.render(Array("\(CSI)1;31;44mX\(CSI)0m\(CSI)7mY".utf8), cols: 10, rows: 2)
        var bold = ScreenStyle()
        bold.bold = true
        bold.foreground = .palette(1)
        bold.background = .palette(4)
        XCTAssertEqual(screen.lines[0][0].style, bold)
        XCTAssertTrue(screen.lines[0][1].style.reverse)
    }

    func testOracleLaysOutWideCharacters() throws {
        let tmux = try requireTmux()
        let screen = try tmux.render(Array("中x".utf8), cols: 10, rows: 2)
        XCTAssertEqual(screen.lines[0][0].text, "中")
        XCTAssertTrue(screen.lines[0][1].continuation)
        XCTAssertEqual(screen.lines[0][2].text, "x")
        XCTAssertEqual(screen.cursorCol, 3)
    }

    func testOracleSeesModes() throws {
        let tmux = try requireTmux()
        let screen = try tmux.render(Array("\(CSI)?1049h\(CSI)?1h\(CSI)?25l".utf8), cols: 10, rows: 2)
        XCTAssertEqual(screen.modes.alternateScreen, true)
        XCTAssertEqual(screen.modes.applicationCursorKeys, true)
        XCTAssertEqual(screen.modes.cursorVisible, false)
    }

    func testDiffReportsTextCursorAndStyle() {
        let blank = Array(repeating: ScreenCell.blank, count: 4)
        let expected = Screen(cols: 4, rows: 1, lines: [[ScreenCell(text: "a")] + blank.prefix(3)], cursorRow: 0, cursorCol: 1)
        var reversed = ScreenCell(text: "a")
        reversed.style.reverse = true
        let wrongStyle = Screen(cols: 4, rows: 1, lines: [[reversed] + blank.prefix(3)], cursorRow: 0, cursorCol: 1)
        let wrongText = Screen(cols: 4, rows: 1, lines: [[ScreenCell(text: "b")] + blank.prefix(3)], cursorRow: 0, cursorCol: 2)
        XCTAssertTrue(ScreenDiff.compare(expected: expected, actual: expected).isEmpty)
        XCTAssertFalse(ScreenDiff.compare(expected: expected, actual: wrongStyle).isEmpty)
        let diff = ScreenDiff.compare(expected: expected, actual: wrongText)
        XCTAssertTrue(diff.description.contains("row 0 text"))
        XCTAssertTrue(diff.description.contains("cursor"))
    }

    func testMuxiTerminalChunkingsAgree() {
        let text = "a\(CSI)31mb中\(CSI)0m\r\n\(OSC)2;t\(BEL)c"
        let screens = [MuxiTerminal.Chunking.whole, .bytewise, .random(maxChunk: 3), .fixed(2)].map { chunking -> String in
            let muxi = MuxiTerminal(cols: 10, rows: 3)
            muxi.feed(text, chunking: chunking)
            return muxi.screen.text
        }
        XCTAssertEqual(Set(screens).count, 1, "\(screens)")
    }

    func testPaletteMapping() {
        XCTAssertEqual(XTermPalette.nearest(red: 255, green: 0, blue: 0), 196)
        XCTAssertEqual(XTermPalette.nearest(red: 0, green: 0, blue: 0), 16)
        XCTAssertEqual(XTermPalette.nearest(red: 128, green: 128, blue: 128), 244)
        XCTAssertEqual(XTermPalette.nearest(red: 0, green: 95, blue: 135), 24)
    }

    func testWidthTable() {
        XCTAssertEqual(UnicodeWidth.width("a"), 1)
        XCTAssertEqual(UnicodeWidth.width("中"), 2)
        XCTAssertEqual(UnicodeWidth.width("😀"), 2)
        XCTAssertEqual(UnicodeWidth.width("\u{301}"), 0)
        XCTAssertEqual(UnicodeWidth.width("\u{200b}"), 0)
    }
}
