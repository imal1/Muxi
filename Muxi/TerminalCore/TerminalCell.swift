struct TerminalCell: Equatable, Sendable {
    var character: Character = " "
    var foreground: TerminalColor = .defaultForeground
    var background: TerminalColor = .defaultBackground
    var bold = false
}

enum TerminalColor: Equatable, Sendable {
    case defaultForeground
    case defaultBackground
    case ansi(Int)
}
