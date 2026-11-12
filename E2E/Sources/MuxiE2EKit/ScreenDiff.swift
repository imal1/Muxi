import Foundation

/// What a comparison looks at. Text and cursor always; styles and modes are on
/// by default and can be narrowed where a test is about something else.
public struct CompareOptions {
    public var cursor = true
    public var styles = true
    public var modes = true
    public var title = false
    public var history = false
    /// Style attributes Muxi draws. Blink, conceal and strikethrough it does not,
    /// so they are not counted against it.
    public var styleFields: Set<StyleField> = [.foreground, .background, .bold, .reverse, .underline]
    /// Rows to leave out — a clock, a PID, anything the oracle and Muxi cannot
    /// both have seen at the same moment.
    public var ignoredRows: Set<Int> = []
    /// History counts at or past this are a scrollback limit, not a difference.
    public var historyLimit = 5000

    public init() {}

    public static var textOnly: CompareOptions {
        var options = CompareOptions()
        options.styles = false
        options.modes = false
        return options
    }
}

public enum StyleField: Hashable, CaseIterable {
    case foreground, background, bold, dim, italic, underline, reverse
}

public struct ScreenDifference: CustomStringConvertible {
    public var lines: [String] = []

    public var isEmpty: Bool { lines.isEmpty }

    public var description: String { lines.joined(separator: "\n") }
}

public enum ScreenDiff {
    public static func compare(expected: Screen, actual: Screen, options: CompareOptions = CompareOptions()) -> ScreenDifference {
        var diff = ScreenDifference()
        guard expected.cols == actual.cols, expected.rows == actual.rows else {
            diff.lines.append("size: expected \(expected.cols)x\(expected.rows), got \(actual.cols)x\(actual.rows)")
            return diff
        }

        var textMismatches: [Int] = []
        for row in 0..<expected.rows where !options.ignoredRows.contains(row) {
            if expected.text(row: row) != actual.text(row: row) {
                textMismatches.append(row)
            }
        }
        for row in textMismatches.prefix(12) {
            diff.lines.append("row \(row) text:")
            diff.lines.append("  expected |\(expected.text(row: row))|")
            diff.lines.append("  muxi     |\(actual.text(row: row))|")
        }
        if textMismatches.count > 12 {
            diff.lines.append("… \(textMismatches.count - 12) more rows differ")
        }

        if options.cursor, expected.cursorRow != actual.cursorRow || expected.cursorCol != actual.cursorCol {
            diff.lines.append("cursor: expected (row \(expected.cursorRow), col \(expected.cursorCol)), muxi (row \(actual.cursorRow), col \(actual.cursorCol))")
        }

        if options.styles {
            var reported = 0
            var total = 0
            for row in 0..<expected.rows where !options.ignoredRows.contains(row) && !textMismatches.contains(row) {
                var col = 0
                while col < expected.cols {
                    let e = expected.lines[row][col]
                    let a = actual.lines[row][col]
                    let fields = differingFields(e, a, options.styleFields)
                    if !fields.isEmpty {
                        // One line per run of identically wrong cells, not per cell.
                        var end = col + 1
                        while end < expected.cols,
                              differingFields(expected.lines[row][end], actual.lines[row][end], options.styleFields) == fields,
                              expected.lines[row][end].style == e.style,
                              actual.lines[row][end].style == a.style {
                            end += 1
                        }
                        total += 1
                        if reported < 12 {
                            diff.lines.append("row \(row) cols \(col)..<\(end) style: expected \(e.style), muxi \(a.style)")
                            reported += 1
                        }
                        col = end
                    } else {
                        col += 1
                    }
                }
            }
            if total > reported {
                diff.lines.append("… \(total - reported) more style runs differ")
            }
        }

        if options.modes {
            let e = Mirror(reflecting: expected.modes).children
            let a = Mirror(reflecting: actual.modes).children
            for (expectedChild, actualChild) in zip(e, a) {
                guard let label = expectedChild.label,
                      let expectedValue = expectedChild.value as? Bool?,
                      let actualValue = actualChild.value as? Bool?,
                      let ev = expectedValue, let av = actualValue else { continue }
                if ev != av {
                    diff.lines.append("mode \(label): expected \(ev), muxi \(av)")
                }
            }
        }

        if options.title, expected.title != actual.title {
            diff.lines.append("title: expected \(expected.title ?? "nil"), muxi \(actual.title ?? "nil")")
        }

        if options.history {
            // Muxi bounds its scrollback (5000 rows by default) and the oracle
            // keeps more, so the rows compared are the newest both still hold.
            var e = trimmedHistory(expected.history)
            var a = trimmedHistory(actual.history)
            if e.count > a.count, a.count >= options.historyLimit { e = Array(e.suffix(a.count)) }
            if a.count > e.count, e.count >= options.historyLimit { a = Array(a.suffix(e.count)) }
            if e != a {
                diff.lines.append("history: expected \(e.count) rows, muxi \(a.count)")
                for (index, pair) in zip(e.suffix(5), a.suffix(5)).enumerated() where pair.0 != pair.1 {
                    diff.lines.append("  tail \(index): expected |\(pair.0)| muxi |\(pair.1)|")
                }
            }
        }
        return diff
    }

    static func trimmedHistory(_ rows: [String]) -> [String] {
        var rows = rows
        while rows.first == "" { rows.removeFirst() }
        return rows
    }

    /// Spaces are compared only on what shows on a space: its background, and
    /// the attributes that draw across it.
    static func differingFields(_ e: ScreenCell, _ a: ScreenCell, _ fields: Set<StyleField>) -> Set<StyleField> {
        let blank = e.text == " " && a.text == " "
        var result: Set<StyleField> = []
        for field in fields {
            switch field {
            case .foreground:
                // A reversed space shows its foreground as the fill, so it counts.
                let shows = !blank || e.style.reverse || a.style.reverse
                if shows, normalized(e.style.foreground) != normalized(a.style.foreground) { result.insert(field) }
            case .background:
                if normalized(e.style.background) != normalized(a.style.background) { result.insert(field) }
            case .bold:
                if !blank, e.style.bold != a.style.bold { result.insert(field) }
            case .dim:
                if !blank, e.style.dim != a.style.dim { result.insert(field) }
            case .italic:
                if !blank, e.style.italic != a.style.italic { result.insert(field) }
            case .underline:
                if e.style.underline != a.style.underline { result.insert(field) }
            case .reverse:
                if e.style.reverse != a.style.reverse { result.insert(field) }
            }
        }
        return result
    }

    /// A cell holds palette indices, so the oracle's 24-bit colours are compared
    /// as the xterm-256 entry nearest to them — the approximation Muxi promises.
    static func normalized(_ color: ScreenColor) -> ScreenColor {
        if case .rgb(let r, let g, let b) = color {
            return .palette(XTermPalette.nearest(red: r, green: g, blue: b))
        }
        return color
    }
}

/// The xterm 256-colour cube and grey ramp, for mapping 24-bit colour.
public enum XTermPalette {
    static let levels = [0, 95, 135, 175, 215, 255]

    public static func nearest(red: Int, green: Int, blue: Int) -> Int {
        func cubeIndex(_ v: Int) -> Int {
            var best = 0
            for (i, level) in levels.enumerated() where abs(level - v) < abs(levels[best] - v) { best = i }
            return best
        }
        let ri = cubeIndex(red), gi = cubeIndex(green), bi = cubeIndex(blue)
        let cube = 16 + 36 * ri + 6 * gi + bi
        let cubeDistance = distance(red, green, blue, levels[ri], levels[gi], levels[bi])
        let average = (red + green + blue) / 3
        let greyIndex = min(23, max(0, (average - 3) / 10))
        let grey = 8 + greyIndex * 10
        let greyDistance = distance(red, green, blue, grey, grey, grey)
        return greyDistance < cubeDistance ? 232 + greyIndex : cube
    }

    static func distance(_ r1: Int, _ g1: Int, _ b1: Int, _ r2: Int, _ g2: Int, _ b2: Int) -> Int {
        (r1 - r2) * (r1 - r2) + (g1 - g2) * (g1 - g2) + (b1 - b2) * (b1 - b2)
    }
}
