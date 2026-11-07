import Foundation

/// Reads `tmux capture-pane -p -e -N` output back into columns. tmux writes only
/// the SGR changes between cells and carries them across lines, so the parser
/// carries its style across lines too.
public enum OracleCapture {
    public static func parse(_ captured: String, cols: Int, rows: Int) -> [[ScreenCell]] {
        var style = ScreenStyle()
        // tmux marks DEC line-drawing cells by wrapping them in SO and SI and
        // writing the ASCII letter; a terminal shows the box character.
        var lineDrawing = false
        var lines: [[ScreenCell]] = []
        let rawLines = captured.split(separator: "\n", omittingEmptySubsequences: false)
        for rowIndex in 0..<rows {
            var row: [ScreenCell] = []
            if rowIndex < rawLines.count {
                let scalars = Array(rawLines[rowIndex].unicodeScalars)
                var i = 0
                while i < scalars.count {
                    let s = scalars[i]
                    if s.value == 0x1b, i + 1 < scalars.count {
                        if scalars[i + 1] == "[" {
                            var j = i + 2
                            var params = ""
                            while j < scalars.count, !(0x40...0x7e).contains(scalars[j].value) {
                                params.unicodeScalars.append(scalars[j])
                                j += 1
                            }
                            if j < scalars.count, scalars[j] == "m" {
                                applySGR(params, to: &style)
                            }
                            i = j + 1
                            continue
                        }
                        if scalars[i + 1] == "]" {
                            var j = i + 2
                            while j < scalars.count {
                                if scalars[j].value == 0x07 { break }
                                if scalars[j].value == 0x1b, j + 1 < scalars.count, scalars[j + 1] == "\\" { j += 1; break }
                                j += 1
                            }
                            i = j + 1
                            continue
                        }
                    }
                    if s.value == 0x0e { lineDrawing = true; i += 1; continue }
                    if s.value == 0x0f { lineDrawing = false; i += 1; continue }
                    if s.value < 0x20 { i += 1; continue }
                    let shown = lineDrawing ? (DECSpecialGraphics.map[s] ?? s) : s
                    let width = UnicodeWidth.width(shown)
                    if width == 0 {
                        if let lastIndex = row.lastIndex(where: { !$0.continuation }) {
                            row[lastIndex].text.unicodeScalars.append(shown)
                        }
                    } else {
                        row.append(ScreenCell(text: String(shown), style: style))
                        if width == 2 {
                            row.append(ScreenCell(text: "", style: style, continuation: true))
                        }
                    }
                    i += 1
                }
            }
            if row.count > cols { row = Array(row.prefix(cols)) }
            while row.count < cols { row.append(.blank) }
            lines.append(row)
        }
        return lines
    }

    static func applySGR(_ text: String, to style: inout ScreenStyle) {
        let groups = text.isEmpty ? ["0"] : text.split(separator: ";", omittingEmptySubsequences: false)
        // tmux writes extended underlines and colours in the colon form.
        var params: [Int] = []
        for group in groups {
            let parts = group.split(separator: ":", omittingEmptySubsequences: false).map { Int($0) ?? 0 }
            switch parts.first {
            case 4 where parts.count > 1:
                params.append(parts[1] == 0 ? 24 : 4)
            case 38, 48, 58:
                if parts.count > 1 {
                    if parts[1] == 5, parts.count > 2 {
                        params += [parts[0], 5, parts[2]]
                    } else if parts[1] == 2, parts.count >= 5 {
                        params += [parts[0], 2] + Array(parts.suffix(3))
                    }
                } else {
                    params.append(parts[0])
                }
            default:
                params.append(parts.first ?? 0)
            }
        }
        var i = 0
        while i < params.count {
            let p = params[i]
            switch p {
            case 0: style = ScreenStyle()
            case 1: style.bold = true
            case 2: style.dim = true
            case 3: style.italic = true
            case 4: style.underline = true
            case 5, 6: style.blink = true
            case 7: style.reverse = true
            case 8: style.invisible = true
            case 9: style.strikethrough = true
            case 21: style.underline = true
            case 22: style.bold = false; style.dim = false
            case 23: style.italic = false
            case 24: style.underline = false
            case 25: style.blink = false
            case 27: style.reverse = false
            case 28: style.invisible = false
            case 29: style.strikethrough = false
            case 30...37: style.foreground = .palette(p - 30)
            case 39: style.foreground = .default
            case 40...47: style.background = .palette(p - 40)
            case 49: style.background = .default
            case 90...97: style.foreground = .palette(p - 90 + 8)
            case 100...107: style.background = .palette(p - 100 + 8)
            case 38, 48:
                var color = ScreenColor.default
                if i + 2 < params.count, params[i + 1] == 5 {
                    color = .palette(params[i + 2])
                    i += 2
                } else if i + 4 < params.count, params[i + 1] == 2 {
                    color = .rgb(params[i + 2], params[i + 3], params[i + 4])
                    i += 4
                }
                if p == 38 { style.foreground = color } else if p == 48 { style.background = color }
            default:
                break
            }
            i += 1
        }
    }
}

/// The VT100 line-drawing set: what `ESC ( 0` makes these letters draw.
public enum DECSpecialGraphics {
    public static let map: [Unicode.Scalar: Unicode.Scalar] = [
        "`": "◆", "a": "▒", "b": "␉", "c": "␌", "d": "␍", "e": "␊", "f": "°", "g": "±",
        "h": "␤", "i": "␋", "j": "┘", "k": "┐", "l": "┌", "m": "└", "n": "┼", "o": "⎺",
        "p": "⎻", "q": "─", "r": "⎼", "s": "⎽", "t": "├", "u": "┤", "v": "┴", "w": "┬",
        "x": "│", "y": "≤", "z": "≥", "{": "π", "|": "≠", "}": "£", "~": "·",
    ]
}
