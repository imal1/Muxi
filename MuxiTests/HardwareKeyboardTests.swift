import UIKit
import XCTest
@testable import Muxi

@MainActor
final class HardwareKeyboardTests: XCTestCase {
    private final class Key: UIKey {
        var usage: UIKeyboardHIDUsage = .keyboardA
        var flags: UIKeyModifierFlags = []
        var text = ""
        override var keyCode: UIKeyboardHIDUsage { usage }
        override var modifierFlags: UIKeyModifierFlags { flags }
        override var charactersIgnoringModifiers: String { text }
    }

    private final class Press: UIPress {
        let input: Key
        override var key: UIKey? { input }

        @MainActor
        init(input: Key) {
            self.input = input
            super.init()
        }
    }

    func testNavigationAndFunctionKeysMatchTerminalEscapeSequences() {
        let keys: [(UIKeyboardHIDUsage, String)] = [
            (.keyboardEscape, "\u{1b}"), (.keyboardTab, "\t"), (.keyboardReturnOrEnter, "\r"),
            (.keyboardUpArrow, "\u{1b}[A"), (.keyboardDownArrow, "\u{1b}[B"),
            (.keyboardRightArrow, "\u{1b}[C"), (.keyboardLeftArrow, "\u{1b}[D"),
            (.keyboardHome, "\u{1b}[H"), (.keyboardEnd, "\u{1b}[F"),
            (.keyboardPageUp, "\u{1b}[5~"), (.keyboardPageDown, "\u{1b}[6~"),
            (.keyboardDeleteForward, "\u{1b}[3~"),
            (.keyboardF1, "\u{1b}OP"), (.keyboardF2, "\u{1b}OQ"),
            (.keyboardF3, "\u{1b}OR"), (.keyboardF4, "\u{1b}OS"),
            (.keyboardF5, "\u{1b}[15~"), (.keyboardF6, "\u{1b}[17~"),
            (.keyboardF7, "\u{1b}[18~"), (.keyboardF8, "\u{1b}[19~"),
            (.keyboardF9, "\u{1b}[20~"), (.keyboardF10, "\u{1b}[21~"),
            (.keyboardF11, "\u{1b}[23~"), (.keyboardF12, "\u{1b}[24~")
        ]
        let press = Press(input: Key())
        for (code, expected) in keys {
            press.input.usage = code
            XCTAssertEqual(TerminalInputEncoder.bytes(for: press), Array(expected.utf8), "\(code)")
        }
        XCTAssertEqual(TerminalInputEncoder.bytes(for: .function(13)), [])
    }

    func testControlPrecedesMetaAndSystemShortcutsPassThrough() {
        let press = Press(input: Key())
        press.input.text = "a"
        press.input.flags = [.control, .alternate]
        XCTAssertEqual(TerminalInputEncoder.bytes(for: press), [1])
        press.input.flags = .alternate
        XCTAssertEqual(TerminalInputEncoder.bytes(for: press), [27, 97])
        XCTAssertNil(TerminalInputEncoder.bytes(for: press, optionAsMeta: false))
        press.input.flags.insert(.command)
        XCTAssertNil(TerminalInputEncoder.bytes(for: press))
        press.input.text = "中"
        press.input.flags = .control
        XCTAssertNil(TerminalInputEncoder.bytes(for: press))
    }

    func testHardwarePressTravelsThroughTheViewOnlyOnce() {
        let view = TerminalView(frame: .zero)
        var writes: [[UInt8]] = []
        view.inputSink = { writes.append($0) }
        let press = Press(input: Key())
        press.input.usage = .keyboardTab
        view.pressesBegan([press], with: nil)
        view.pressesBegan([], with: nil)
        XCTAssertEqual(writes, [[9]])
    }
}
