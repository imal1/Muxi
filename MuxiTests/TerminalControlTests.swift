import XCTest
@testable import Muxi

final class TerminalControlTests: XCTestCase {
    private let parser = VTParser()
    private let buffer = TerminalBuffer(cols: 12, rows: 4)

    private func feed(_ text: String) {
        parser.parse(Array(text.utf8), into: buffer)
    }

    func testRelativeMovesClampAndRestoreAcrossProtocols() {
        for (save, restore) in [("\u{1b}7", "\u{1b}8"), ("\u{1b}[s", "\u{1b}[u"),
                                ("\u{1b}[?1048h", "\u{1b}[?1048l")] {
            feed("\u{1b}[2;4f\(save)\u{1b}[99B\u{1b}[99C")
            XCTAssertEqual(buffer.cursorRow, 3)
            XCTAssertEqual(buffer.cursorCol, 11)
            feed("\u{1b}[A\u{1b}[2D")
            XCTAssertEqual(buffer.cursorRow, 2)
            XCTAssertEqual(buffer.cursorCol, 9)
            feed("\(restore)\u{1b}M")
            XCTAssertEqual(buffer.cursorRow, 0)
            XCTAssertEqual(buffer.cursorCol, 3)
        }
    }

    func testEraseModesIncludeCursorAndRespectOtherRows() {
        for (sequence, expected) in [
            ("J", ["abc", "d  ", "   "]),
            ("1J", ["   ", "  f", "ghi"]),
            ("2J", ["   ", "   ", "   "]),
            ("3J", ["   ", "   ", "   "]),
            ("9J", ["abc", "def", "ghi"]),
            ("1K", ["abc", "  f", "ghi"]),
            ("2K", ["abc", "   ", "ghi"])
        ] {
            feed("\u{1b}cabc\r\ndef\r\nghi\u{1b}[2;2H\u{1b}[\(sequence)")
            let snapshot = buffer.takeDirtySnapshot()
            let actual = (0..<3).map { row in
                String((0..<3).map { snapshot.cell(row: row, col: $0).character })
            }
            XCTAssertEqual(actual, expected, sequence)
            XCTAssertEqual(snapshot.cursorRow, 1)
            XCTAssertEqual(snapshot.cursorCol, 1)
        }
    }

    func testTabOverwriteAndUnknownEscapesDoNotPrintControlBytes() {
        feed("a\tb\u{8}c\u{0}\u{1b}Z\u{1b}((B\u{1b}[!p!")
        XCTAssertEqual(buffer.tailRuns(rows: 1).first?.text, "a       c!")
    }

    func testInvalidUTF8DoesNotSwallowNextSequenceOrControl() {
        let cases: [([UInt8], String)] = [
            ([0x80], "�"), ([0xe0, 0x80, 0x80], "�"),
            ([0xed, 0xa0, 0x80], "�"), ([0xf4, 0x90, 0x80, 0x80], "�"),
            ([0xf0, 0xc3, 0xa9], "�é"), ([0xc2, 0x1b, 0x5b, 0x6d], "�")
        ]
        for (bytes, expected) in cases {
            feed("\u{1b}c")
            for byte in bytes { parser.parse([byte], into: buffer) }
            feed("!")
            XCTAssertEqual(buffer.tailRuns(rows: 1).first?.text, expected + "!", "\(bytes)")
        }
    }

    func testPrivateMouseModesAndAlternateScreenAreReversible() {
        feed("main\u{1b}[?47htemp\u{1b}[?1047h")
        XCTAssertTrue(buffer.usesAlternateScreen)
        XCTAssertTrue(buffer.tailRuns(rows: 4).isEmpty)
        feed("\u{1b}[?47l\u{1b}[?1000;1004;1006;2004;9999h")
        XCTAssertEqual(buffer.tailRuns(rows: 1).first?.text, "main")
        XCTAssertEqual(buffer.mouseTrackingMode, .normal)
        feed("\u{1b}[?1002h")
        XCTAssertEqual(buffer.mouseTrackingMode, .drag)
        feed("\u{1b}[?1003h")
        XCTAssertEqual(buffer.mouseTrackingMode, .any)
        feed("\u{1b}[?1003;1004;1006;2004l")
        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(snapshot.mouseTrackingMode, .off)
        XCTAssertFalse(snapshot.focusReportingEnabled)
        XCTAssertFalse(snapshot.sgrMouseEnabled)
        XCTAssertFalse(snapshot.bracketedPasteEnabled)
    }

    func testPartialAndUnknownSGRPreserveIndependentAttributes() {
        feed("\u{1b}[1;32;45mA\u{1b}[22;39mB\u{1b}[49mC")
        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertTrue(snapshot.cells[0].bold)
        XCTAssertEqual(snapshot.cells[0].foregroundColor, .ansi(2))
        XCTAssertFalse(snapshot.cells[1].bold)
        XCTAssertEqual(snapshot.cells[1].foregroundColor, .defaultForeground)
        XCTAssertEqual(snapshot.cells[1].backgroundColor, .ansi(5))
        XCTAssertEqual(snapshot.cells[2].backgroundColor, .defaultBackground)
        feed("\u{1b}[31m\u{1b}[38m\u{1b}[38;5m\u{1b}[48;9;999m")
        XCTAssertEqual(buffer.currentStyle.foregroundColor, .ansi(1))
        XCTAssertEqual(buffer.currentStyle.backgroundColor, .defaultBackground)
    }

    func testOSCFragmentationAndClipboardAreIndependentOfTitle() {
        feed("\u{1b}]0;work\u{7}")
        XCTAssertEqual(buffer.title, "work")
        let message = "\u{1b}]2;路径\u{1b}X\u{1b}\\\u{1b}]52;c;bXV4aQ==\u{7}"
        for byte in message.utf8 { parser.parse([byte], into: buffer) }
        let first = buffer.takeDirtySnapshot()
        XCTAssertEqual(first.title, "路径\u{1b}X")
        XCTAssertEqual(first.clipboardWrite, "muxi")
        for payload in ["", "x;test", "9;abc", "52;", "52;c", "52;c;!!!", "52;c;/w=="] {
            feed("\u{1b}]\(payload)\u{7}")
            let next = buffer.takeDirtySnapshot()
            XCTAssertNil(next.clipboardWrite)
            XCTAssertEqual(next.title, first.title)
        }
    }

    func testOSCBufferLimitResynchronizesAtBothOverflowPoints() {
        for terminator in ["x", "\u{1b}X"] {
            feed("\u{1b}]2;")
            parser.parse(Array(repeating: 0x61, count: (1 << 20) - 2), into: buffer)
            feed(terminator + "ok")
            XCTAssertNil(buffer.title)
            XCTAssertEqual(buffer.tailRuns(rows: 1).first?.text, "ok")
            feed("\u{1b}c")
        }
    }

    func testResetScrollRegionRestoresFullScreenScrolling() {
        feed("top\u{1b}[2;3r\u{1b}[L\u{1b}[M")
        XCTAssertEqual(buffer.tailRuns(rows: 4).first?.text, "top")
        feed("\u{1b}[r\u{1b}[4;1H\n")
        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(snapshot.scrollbackRows, 1)
        XCTAssertEqual(snapshot.historyCell(row: 0, col: 0).character, "t")
    }
}
