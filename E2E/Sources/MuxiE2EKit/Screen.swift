import Foundation

/// A colour as a terminal stores it. Both sides of a comparison are reduced to
/// this, so the oracle's spelling (`\e[91m`, `\e[38;5;9m`) never matters.
public enum ScreenColor: Hashable, CustomStringConvertible {
    case `default`
    case palette(Int)
    case rgb(Int, Int, Int)

    public var description: String {
        switch self {
        case .default: return "default"
        case .palette(let n): return "p\(n)"
        case .rgb(let r, let g, let b): return "rgb(\(r),\(g),\(b))"
        }
    }
}

public struct ScreenStyle: Hashable, CustomStringConvertible {
    public var foreground: ScreenColor = .default
    public var background: ScreenColor = .default
    public var bold = false
    public var dim = false
    public var italic = false
    public var underline = false
    public var blink = false
    public var reverse = false
    public var invisible = false
    public var strikethrough = false

    public init() {}

    public var description: String {
        var parts = ["fg=\(foreground)", "bg=\(background)"]
        if bold { parts.append("bold") }
        if dim { parts.append("dim") }
        if italic { parts.append("italic") }
        if underline { parts.append("underline") }
        if blink { parts.append("blink") }
        if reverse { parts.append("reverse") }
        if invisible { parts.append("invisible") }
        if strikethrough { parts.append("strike") }
        return parts.joined(separator: " ")
    }
}

/// One column of a screen. A wide character occupies its own column and leaves a
/// `continuation` in the next, so both screens line up column for column.
public struct ScreenCell: Hashable {
    public var text: String
    public var style: ScreenStyle
    public var continuation: Bool

    public init(text: String = " ", style: ScreenStyle = ScreenStyle(), continuation: Bool = false) {
        self.text = text
        self.style = style
        self.continuation = continuation
    }

    public static let blank = ScreenCell()
}

/// The modes a test can compare. Nil is "this side cannot tell", which is
/// skipped rather than counted as a difference.
public struct ScreenModes: Hashable, CustomStringConvertible {
    public var alternateScreen: Bool?
    public var applicationCursorKeys: Bool?
    public var bracketedPaste: Bool?
    public var mouseTracking: Bool?
    public var sgrMouse: Bool?
    public var insertMode: Bool?
    public var autowrap: Bool?
    public var cursorVisible: Bool?

    public init() {}

    public var description: String {
        let mirror = Mirror(reflecting: self)
        return mirror.children.compactMap { child in
            guard let label = child.label, let value = child.value as? Bool? , let unwrapped = value else { return nil }
            return "\(label)=\(unwrapped)"
        }.joined(separator: " ")
    }
}

public struct Screen {
    public var cols: Int
    public var rows: Int
    public var lines: [[ScreenCell]]
    public var cursorRow: Int
    public var cursorCol: Int
    public var modes = ScreenModes()
    public var title: String?
    /// Main-screen history, oldest first, as text.
    public var history: [String] = []

    public init(cols: Int, rows: Int, lines: [[ScreenCell]], cursorRow: Int, cursorCol: Int) {
        self.cols = cols
        self.rows = rows
        self.lines = lines
        self.cursorRow = cursorRow
        self.cursorCol = cursorCol
    }

    public func text(row: Int) -> String {
        var line = ""
        for cell in lines[row] where !cell.continuation {
            line += Self.normalized(cell.text)
        }
        while line.last == " " { line.removeLast() }
        return line
    }

    /// A Muxi cell holds one scalar: a base and mark that Unicode can compose
    /// are stored composed, and a zero-width character that cannot be is
    /// dropped — the line's geometry is kept either way. Both screens are read
    /// through the same rule, so what is compared is what a cell can hold.
    static func normalized(_ text: String) -> String {
        guard text.unicodeScalars.count > 1 else { return text }
        var kept = String.UnicodeScalarView()
        for scalar in text.precomposedStringWithCanonicalMapping.unicodeScalars {
            if kept.isEmpty || UnicodeWidth.width(scalar) > 0 {
                kept.append(scalar)
            }
        }
        return String(kept)
    }

    public var textLines: [String] { (0..<rows).map(text(row:)) }

    /// The screen as a block, trailing blank rows dropped — the form a failure
    /// message prints.
    public var text: String {
        var all = textLines
        while all.last == "" { all.removeLast() }
        return all.joined(separator: "\n")
    }
}
