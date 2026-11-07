/// One screen cell, laid out to fit in eight bytes so that several sessions can
/// keep a full scrollback resident at once. `TerminalCellTests` pins the stride.
///
/// The colour fields are palette indices; whether a cell uses the palette or the
/// theme's default colour is carried in `flags`, because all 256 index values are
/// spoken for by the 256-colour palette the app advertises through its term type.
struct TerminalCell: Equatable, Sendable {
    var scalar: UInt32 = 0x20
    var foreground: UInt8 = 0
    var background: UInt8 = 0
    var flags: TerminalCellFlags = [.defaultForeground, .defaultBackground]

    var unicodeScalar: UnicodeScalar {
        UnicodeScalar(scalar) ?? " "
    }

    var character: Character {
        Character(unicodeScalar)
    }

    var isBlank: Bool {
        scalar == 0x20
    }

    var bold: Bool {
        get { flags.contains(.bold) }
        set { if newValue { flags.insert(.bold) } else { flags.remove(.bold) } }
    }

    /// Locally echoed but not yet acknowledged by the Host. Nothing sets it under
    /// SSH — there is no acknowledgement to clear it with (ADR-0002) — but the
    /// renderer honours it, so a producer would show up on screen without one.
    var unconfirmed: Bool {
        get { flags.contains(.unconfirmed) }
        set { if newValue { flags.insert(.unconfirmed) } else { flags.remove(.unconfirmed) } }
    }

    var foregroundColor: TerminalColor {
        get { flags.contains(.defaultForeground) ? .defaultForeground : .ansi(Int(foreground)) }
        set {
            switch newValue {
            case .ansi(let index):
                foreground = UInt8(clamping: index)
                flags.remove(.defaultForeground)
            default:
                foreground = 0
                flags.insert(.defaultForeground)
            }
        }
    }

    var backgroundColor: TerminalColor {
        get { flags.contains(.defaultBackground) ? .defaultBackground : .ansi(Int(background)) }
        set {
            switch newValue {
            case .ansi(let index):
                background = UInt8(clamping: index)
                flags.remove(.defaultBackground)
            default:
                background = 0
                flags.insert(.defaultBackground)
            }
        }
    }
}

struct TerminalCellFlags: OptionSet, Hashable, Sendable {
    let rawValue: UInt8

    init(rawValue: UInt8) {
        self.rawValue = rawValue
    }

    static let bold = TerminalCellFlags(rawValue: 1 << 0)
    /// Reserved: faint text.
    static let dim = TerminalCellFlags(rawValue: 1 << 1)
    /// Reserved: text Mosh has predicted but the server has not confirmed.
    static let unconfirmed = TerminalCellFlags(rawValue: 1 << 2)
    static let defaultForeground = TerminalCellFlags(rawValue: 1 << 3)
    static let defaultBackground = TerminalCellFlags(rawValue: 1 << 4)
    /// SGR 7: foreground and background swapped when drawn. Editors draw their
    /// status lines, selections and search hits this way.
    static let inverse = TerminalCellFlags(rawValue: 1 << 5)
    static let underline = TerminalCellFlags(rawValue: 1 << 6)
    static let italic = TerminalCellFlags(rawValue: 1 << 7)
}

enum TerminalColor: Hashable, Sendable {
    case defaultForeground
    case defaultBackground
    case ansi(Int)
}

/// A stretch of preview text that is all one colour.
struct PreviewRun: Equatable, Sendable {
    var text: String
    var color: TerminalColor
}

/// One line of a session preview. The home screen and the grid draw these in the
/// session's own colours, so the runs travel rather than a flat string.
struct PreviewLine: Equatable, Sendable {
    var runs: [PreviewRun]

    var text: String { runs.map(\.text).joined() }
}
