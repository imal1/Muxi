import UIKit

enum TerminalInputEncoder {
    static let deleteBackwardBytes: [UInt8] = [0x7f]
    private static let escapeBytes: [UInt8] = [0x1b]
    private static let tabBytes: [UInt8] = [0x09]
    private static let enterBytes: [UInt8] = [0x0d]
    private static let upBytes: [UInt8] = [0x1b, 0x5b, 0x41]
    private static let downBytes: [UInt8] = [0x1b, 0x5b, 0x42]
    private static let rightBytes: [UInt8] = [0x1b, 0x5b, 0x43]
    private static let leftBytes: [UInt8] = [0x1b, 0x5b, 0x44]
    private static let homeBytes: [UInt8] = [0x1b, 0x5b, 0x48]
    private static let endBytes: [UInt8] = [0x1b, 0x5b, 0x46]
    private static let pageUpBytes: [UInt8] = [0x1b, 0x5b, 0x35, 0x7e]
    private static let pageDownBytes: [UInt8] = [0x1b, 0x5b, 0x36, 0x7e]
    private static let deleteForwardBytes: [UInt8] = [0x1b, 0x5b, 0x33, 0x7e]
    private static let f1Bytes: [UInt8] = [0x1b, 0x4f, 0x50]
    private static let f2Bytes: [UInt8] = [0x1b, 0x4f, 0x51]
    private static let f3Bytes: [UInt8] = [0x1b, 0x4f, 0x52]
    private static let f4Bytes: [UInt8] = [0x1b, 0x4f, 0x53]
    private static let f5Bytes = Array("\u{1b}[15~".utf8)
    private static let f6Bytes = Array("\u{1b}[17~".utf8)
    private static let f7Bytes = Array("\u{1b}[18~".utf8)
    private static let f8Bytes = Array("\u{1b}[19~".utf8)
    private static let f9Bytes = Array("\u{1b}[20~".utf8)
    private static let f10Bytes = Array("\u{1b}[21~".utf8)
    private static let f11Bytes = Array("\u{1b}[23~".utf8)
    private static let f12Bytes = Array("\u{1b}[24~".utf8)
    private static let focusInBytes: [UInt8] = [0x1b, 0x5b, 0x49]
    private static let focusOutBytes: [UInt8] = [0x1b, 0x5b, 0x4f]

    enum MouseAction {
        case press
        case release
        case drag
        case move
    }

    enum Key {
        case escape
        case tab
        case enter
        case up
        case down
        case right
        case left
        case home
        case end
        case pageUp
        case pageDown
        case deleteForward
        case control(Character)
        case function(Int)
        case meta(Character)
    }

    static func bytes(for key: Key) -> [UInt8] {
        switch key {
        case .escape:
            return escapeBytes
        case .tab:
            return tabBytes
        case .enter:
            return enterBytes
        case .up:
            return upBytes
        case .down:
            return downBytes
        case .right:
            return rightBytes
        case .left:
            return leftBytes
        case .home:
            return homeBytes
        case .end:
            return endBytes
        case .pageUp:
            return pageUpBytes
        case .pageDown:
            return pageDownBytes
        case .deleteForward:
            return deleteForwardBytes
        case .control(let character):
            return controlBytes(for: character)
        case .function(let number):
            return functionBytes(number)
        case .meta(let character):
            return [0x1b] + Array(String(character).utf8)
        }
    }

    private static func controlBytes(for character: Character) -> [UInt8] {
        guard let scalar = character.lowercased().unicodeScalars.first else { return [] }
        switch scalar.value {
        case 97...122:
            return [UInt8(scalar.value - 96)]
        case 91, 51:
            return [0x1b]
        case 92, 52:
            return [0x1c]
        case 93, 53:
            return [0x1d]
        case 94, 54:
            return [0x1e]
        case 95, 55, 47:
            return [0x1f]
        case 63:
            return [0x7f]
        case 32, 50:
            return [0x00]
        default:
            return []
        }
    }

    private static func functionBytes(_ number: Int) -> [UInt8] {
        switch number {
        case 1:
            return f1Bytes
        case 2:
            return f2Bytes
        case 3:
            return f3Bytes
        case 4:
            return f4Bytes
        case 5:
            return f5Bytes
        case 6:
            return f6Bytes
        case 7:
            return f7Bytes
        case 8:
            return f8Bytes
        case 9:
            return f9Bytes
        case 10:
            return f10Bytes
        case 11:
            return f11Bytes
        case 12:
            return f12Bytes
        default:
            return []
        }
    }

    static func bracketedPasteBytes(for text: String, enabled: Bool) -> [UInt8] {
        var bytes: [UInt8] = []
        if enabled {
            bytes += [0x1b, 0x5b, 0x32, 0x30, 0x30, 0x7e]
        }
        bytes += Array(text.utf8)
        if enabled {
            bytes += [0x1b, 0x5b, 0x32, 0x30, 0x31, 0x7e]
        }
        return bytes
    }

    static func sgrMouseBytes(action: MouseAction, col: Int, row: Int) -> [UInt8] {
        let code: Int
        let suffix: UInt8
        switch action {
        case .press:
            code = 0
            suffix = UInt8(ascii: "M")
        case .release:
            code = 0
            suffix = UInt8(ascii: "m")
        case .drag:
            code = 32
            suffix = UInt8(ascii: "M")
        case .move:
            code = 35
            suffix = UInt8(ascii: "M")
        }

        return Array("\u{1b}[<\(code);\(col + 1);\(row + 1)".utf8) + [suffix]
    }

    static func focusBytes(focused: Bool) -> [UInt8] {
        focused ? focusInBytes : focusOutBytes
    }

    static func bytes(for press: UIPress, optionAsMeta: Bool = true) -> [UInt8]? {
        guard let key = press.key else { return nil }

        if key.modifierFlags.contains(.control),
           let character = key.charactersIgnoringModifiers.first {
            let encoded = bytes(for: .control(character))
            if !encoded.isEmpty {
                return encoded
            }
        }

        if optionAsMeta,
           key.modifierFlags.contains(.alternate),
           !key.modifierFlags.contains(.command),
           let character = key.charactersIgnoringModifiers.first {
            return bytes(for: .meta(character))
        }

        switch key.keyCode {
        case .keyboardEscape:
            return bytes(for: .escape)
        case .keyboardTab:
            return bytes(for: .tab)
        case .keyboardReturnOrEnter:
            return bytes(for: .enter)
        case .keyboardUpArrow:
            return bytes(for: .up)
        case .keyboardDownArrow:
            return bytes(for: .down)
        case .keyboardRightArrow:
            return bytes(for: .right)
        case .keyboardLeftArrow:
            return bytes(for: .left)
        case .keyboardHome:
            return bytes(for: .home)
        case .keyboardEnd:
            return bytes(for: .end)
        case .keyboardPageUp:
            return bytes(for: .pageUp)
        case .keyboardPageDown:
            return bytes(for: .pageDown)
        case .keyboardDeleteForward:
            return bytes(for: .deleteForward)
        case .keyboardF1:
            return bytes(for: .function(1))
        case .keyboardF2:
            return bytes(for: .function(2))
        case .keyboardF3:
            return bytes(for: .function(3))
        case .keyboardF4:
            return bytes(for: .function(4))
        case .keyboardF5:
            return bytes(for: .function(5))
        case .keyboardF6:
            return bytes(for: .function(6))
        case .keyboardF7:
            return bytes(for: .function(7))
        case .keyboardF8:
            return bytes(for: .function(8))
        case .keyboardF9:
            return bytes(for: .function(9))
        case .keyboardF10:
            return bytes(for: .function(10))
        case .keyboardF11:
            return bytes(for: .function(11))
        case .keyboardF12:
            return bytes(for: .function(12))
        default:
            return nil
        }
    }
}
