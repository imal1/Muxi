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

    /// Locally echoed but not yet acknowledged by the Host.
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
    /// Faint (dim) text.
    static let dim = TerminalCellFlags(rawValue: 1 << 1)
    /// Text Mosh has predicted but the server has not confirmed.
    static let unconfirmed = TerminalCellFlags(rawValue: 1 << 2)
    static let defaultForeground = TerminalCellFlags(rawValue: 1 << 3)
    static let defaultBackground = TerminalCellFlags(rawValue: 1 << 4)
}

enum TerminalColor: Hashable, Sendable {
    case defaultForeground
    case defaultBackground
    case ansi(Int)
    case rgb(UInt8, UInt8, UInt8)
}

enum TerminalUnderlineStyle: UInt8, Hashable, Sendable {
    case none = 0
    case single = 1
    case double = 2
    case curly = 3
    case dotted = 4
    case dashed = 5
}

/// Sparse extended visual attributes produced by `libghostty-vt` (24-bit TrueColor,
/// italic, underline styles, strikethrough, inverse, faint, overline). Kept outside
/// the 8-byte `TerminalCell` so ordinary cells preserve minimal memory footprint.
struct TerminalCellStyle: Equatable, Hashable, Sendable {
    var foreground: TerminalColor = .defaultForeground
    var background: TerminalColor = .defaultBackground
    var underlineColor: TerminalColor?
    var bold = false
    var italic = false
    var faint = false
    var inverse = false
    var strikethrough = false
    var overline = false
    var underline: TerminalUnderlineStyle = .none
}

/// One shell command captured via OSC 133 semantic prompt markers.
struct SemanticCommandRecord: Equatable, Sendable {
    var command: String
    var output: String
    var exitCode: Int32?
    var error: String?
}

/// Live shell integration state extracted by `libghostty-vt` (OSC 133 + OSC 7).
struct SemanticPromptState: Equatable, Sendable {
    var hasMarkers = false
    var isAtPrompt = false
    var pwd: String?
    var activeCommand: String?
    var lastCommand: SemanticCommandRecord?

    static let empty = SemanticPromptState()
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
