import Foundation
@testable import Muxi

/// One thing the user does with the keyboard, named for where it comes from on
/// the phone, because the same key arrives differently from each: the system
/// keyboard calls `insertText`, the toolbar and a hardware keyboard go through
/// the encoder's key table.
enum Keystroke {
    /// Typed on the system keyboard: one `insertText` per character, as iOS
    /// delivers them.
    case type(String)
    /// The system keyboard's return key, which iOS delivers as `insertText("\n")`.
    case softReturn
    /// The system keyboard's delete key: `deleteBackward`.
    case backspace
    /// A toolbar key, or the same key on a hardware keyboard.
    case key(TerminalInputEncoder.Key)
    /// The toolbar's ctrl latched, then a character typed.
    case ctrl(Character)
    /// The toolbar's alt latched, then a character typed.
    case alt(Character)
    /// Paste from the edit menu.
    case paste(String)
    /// Bytes no key produces — for driving a program into a known state.
    case bytes([UInt8])
    /// Do nothing for a while: lets a program's escape timeout run out.
    case pause(TimeInterval)
}

/// Turns keystrokes into the bytes the app would write, through the app's own
/// encoder, given what the terminal currently has switched on.
enum VirtualKeyboard {
    static func bytes(for stroke: Keystroke, modes: ScreenModes) -> [UInt8] {
        SessionInput.outgoing(viewBytes(for: stroke, modes: modes), modes: modes)
    }

    /// What the view or the toolbar hands the session, before the session's own
    /// last step.
    private static func viewBytes(for stroke: Keystroke, modes: ScreenModes) -> [UInt8] {
        switch stroke {
        case .type(let text):
            return text.flatMap { TerminalInputEncoder.insertedTextBytes(String($0)).bytes }
        case .softReturn:
            return TerminalInputEncoder.insertedTextBytes("\n").bytes
        case .backspace:
            return TerminalInputEncoder.deleteBackwardBytes
        case .key(let key):
            return TerminalInputEncoder.bytes(for: key)
        case .ctrl(let character):
            return TerminalInputEncoder.insertedTextBytes(String(character), latchedControl: true).bytes
        case .alt(let character):
            return TerminalInputEncoder.insertedTextBytes(String(character), latchedAlt: true).bytes
        case .paste(let text):
            return TerminalInputEncoder.bracketedPasteBytes(for: text, enabled: modes.bracketedPaste ?? false)
        case .bytes(let bytes):
            return bytes
        case .pause:
            return []
        }
    }

    /// Whether the program needs a moment before the next key: anything ending in
    /// a bare escape would otherwise run into the following key and be read as
    /// one Meta chord.
    static func needsGap(after stroke: Keystroke) -> Bool {
        switch stroke {
        case .key(.escape): return true
        case .bytes(let bytes): return bytes.last == 0x1b
        default: return false
        }
    }
}

/// The last step every keystroke takes on its way out, mirroring
/// `TerminalSession.write`.
enum SessionInput {
    static func outgoing(_ bytes: [UInt8], modes: ScreenModes) -> [UInt8] {
        TerminalInputEncoder.applyingCursorKeyMode(bytes, applicationCursorKeys: modes.applicationCursorKeys ?? false)
    }
}
