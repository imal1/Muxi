import GhosttyVt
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

    @MainActor
    static func bytes(
        for press: UIPress,
        optionAsMeta: Bool = true,
        kittyFlags: UInt8 = 0
    ) -> [UInt8]? {
        guard let key = press.key else { return nil }

        if kittyFlags != 0, let encoded = kittyBytes(for: key, optionAsMeta: optionAsMeta, kittyFlags: kittyFlags) {
            return encoded
        }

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

    @MainActor
    private static func kittyBytes(
        for key: UIKey,
        optionAsMeta: Bool,
        kittyFlags: UInt8
    ) -> [UInt8]? {
        guard let ghosttyKey = mapGhosttyKey(key.keyCode) else { return nil }
        var mods: GhosttyMods = 0
        if key.modifierFlags.contains(.shift) { mods |= GhosttyMods(GHOSTTY_MODS_SHIFT) }
        if key.modifierFlags.contains(.control) { mods |= GhosttyMods(GHOSTTY_MODS_CTRL) }
        if key.modifierFlags.contains(.alternate) { mods |= GhosttyMods(GHOSTTY_MODS_ALT) }
        if key.modifierFlags.contains(.command) { mods |= GhosttyMods(GHOSTTY_MODS_SUPER) }
        if key.modifierFlags.contains(.alphaShift) { mods |= GhosttyMods(GHOSTTY_MODS_CAPS_LOCK) }
        let unshifted = key.charactersIgnoringModifiers.unicodeScalars.first?.value ?? 0
        return GhosttyTerminal.encodeKittyKey(
            key: ghosttyKey,
            mods: mods,
            utf8: key.characters.isEmpty ? nil : key.characters,
            unshiftedCodepoint: unshifted,
            kittyFlags: kittyFlags,
            optionAsAlt: optionAsMeta
        )
    }

    private static func mapGhosttyKey(_ code: UIKeyboardHIDUsage) -> GhosttyKey? {
        switch code {
        case .keyboardEscape: return GHOSTTY_KEY_ESCAPE
        case .keyboardTab: return GHOSTTY_KEY_TAB
        case .keyboardReturnOrEnter: return GHOSTTY_KEY_ENTER
        case .keyboardDeleteOrBackspace: return GHOSTTY_KEY_BACKSPACE
        case .keyboardDeleteForward: return GHOSTTY_KEY_DELETE
        case .keyboardSpacebar: return GHOSTTY_KEY_SPACE
        case .keyboardUpArrow: return GHOSTTY_KEY_ARROW_UP
        case .keyboardDownArrow: return GHOSTTY_KEY_ARROW_DOWN
        case .keyboardLeftArrow: return GHOSTTY_KEY_ARROW_LEFT
        case .keyboardRightArrow: return GHOSTTY_KEY_ARROW_RIGHT
        case .keyboardHome: return GHOSTTY_KEY_HOME
        case .keyboardEnd: return GHOSTTY_KEY_END
        case .keyboardPageUp: return GHOSTTY_KEY_PAGE_UP
        case .keyboardPageDown: return GHOSTTY_KEY_PAGE_DOWN
        case .keyboardF1: return GHOSTTY_KEY_F1
        case .keyboardF2: return GHOSTTY_KEY_F2
        case .keyboardF3: return GHOSTTY_KEY_F3
        case .keyboardF4: return GHOSTTY_KEY_F4
        case .keyboardF5: return GHOSTTY_KEY_F5
        case .keyboardF6: return GHOSTTY_KEY_F6
        case .keyboardF7: return GHOSTTY_KEY_F7
        case .keyboardF8: return GHOSTTY_KEY_F8
        case .keyboardF9: return GHOSTTY_KEY_F9
        case .keyboardF10: return GHOSTTY_KEY_F10
        case .keyboardF11: return GHOSTTY_KEY_F11
        case .keyboardF12: return GHOSTTY_KEY_F12
        case .keyboardA: return GHOSTTY_KEY_A
        case .keyboardB: return GHOSTTY_KEY_B
        case .keyboardC: return GHOSTTY_KEY_C
        case .keyboardD: return GHOSTTY_KEY_D
        case .keyboardE: return GHOSTTY_KEY_E
        case .keyboardF: return GHOSTTY_KEY_F
        case .keyboardG: return GHOSTTY_KEY_G
        case .keyboardH: return GHOSTTY_KEY_H
        case .keyboardI: return GHOSTTY_KEY_I
        case .keyboardJ: return GHOSTTY_KEY_J
        case .keyboardK: return GHOSTTY_KEY_K
        case .keyboardL: return GHOSTTY_KEY_L
        case .keyboardM: return GHOSTTY_KEY_M
        case .keyboardN: return GHOSTTY_KEY_N
        case .keyboardO: return GHOSTTY_KEY_O
        case .keyboardP: return GHOSTTY_KEY_P
        case .keyboardQ: return GHOSTTY_KEY_Q
        case .keyboardR: return GHOSTTY_KEY_R
        case .keyboardS: return GHOSTTY_KEY_S
        case .keyboardT: return GHOSTTY_KEY_T
        case .keyboardU: return GHOSTTY_KEY_U
        case .keyboardV: return GHOSTTY_KEY_V
        case .keyboardW: return GHOSTTY_KEY_W
        case .keyboardX: return GHOSTTY_KEY_X
        case .keyboardY: return GHOSTTY_KEY_Y
        case .keyboardZ: return GHOSTTY_KEY_Z
        default: return nil
        }
    }
}
