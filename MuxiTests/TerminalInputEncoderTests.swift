import XCTest
@testable import Muxi

final class TerminalInputEncoderTests: XCTestCase {
    func testArrowKeys() {
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .up), [0x1b, 0x5b, 0x41])
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .down), [0x1b, 0x5b, 0x42])
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .right), [0x1b, 0x5b, 0x43])
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .left), [0x1b, 0x5b, 0x44])
    }

    func testControlLetters() {
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .control("C")), [0x03])
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .control("D")), [0x04])
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .control("Z")), [0x1a])
    }

    func testControlSymbols() {
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .control("[")), [0x1b])
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .control("\\")), [0x1c])
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .control("]")), [0x1d])
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .control("^")), [0x1e])
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .control("_")), [0x1f])
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .control("?")), [0x7f])
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .control(" ")), [0x00])
    }

    func testFunctionKeys() {
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .function(1)), Array("\u{1b}OP".utf8))
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .function(4)), Array("\u{1b}OS".utf8))
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .function(5)), Array("\u{1b}[15~".utf8))
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .function(12)), Array("\u{1b}[24~".utf8))
    }

    func testMetaEncoding() {
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .meta("x")), [0x1b, UInt8(ascii: "x")])
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .meta("é")), [0x1b] + Array("é".utf8))
    }

    func testBracketedPaste() {
        XCTAssertEqual(
            TerminalInputEncoder.bracketedPasteBytes(for: "ab", enabled: true),
            Array("\u{1b}[200~ab\u{1b}[201~".utf8)
        )
        XCTAssertEqual(
            TerminalInputEncoder.bracketedPasteBytes(for: "ab", enabled: false),
            Array("ab".utf8)
        )
    }

    func testSGRMouseEncoding() {
        XCTAssertEqual(
            TerminalInputEncoder.sgrMouseBytes(action: .press, col: 2, row: 3),
            Array("\u{1b}[<0;3;4M".utf8)
        )
        XCTAssertEqual(
            TerminalInputEncoder.sgrMouseBytes(action: .release, col: 2, row: 3),
            Array("\u{1b}[<0;3;4m".utf8)
        )
        XCTAssertEqual(
            TerminalInputEncoder.sgrMouseBytes(action: .drag, col: 2, row: 3),
            Array("\u{1b}[<32;3;4M".utf8)
        )
    }

    func testFocusEncoding() {
        XCTAssertEqual(TerminalInputEncoder.focusBytes(focused: true), [0x1b, 0x5b, 0x49])
        XCTAssertEqual(TerminalInputEncoder.focusBytes(focused: false), [0x1b, 0x5b, 0x4f])
    }
}
