import SwiftUI
import UIKit

/// One palette for both halves of the screen. The terminal drawing path and the
/// SwiftUI chrome read the same values, so they cannot drift apart.
struct TerminalTheme: Equatable {
    var background: UIColor
    var foreground: UIColor
    var dimForeground: UIColor
    var selection: UIColor
    var selectedForeground: UIColor
    var chrome: UIColor
    var chromeBorder: UIColor
    var accent: UIColor
    /// The 256 colours the app advertises through its terminal type.
    var palette: [UIColor]

    /// Named so the chrome does not reach into palette slots by number.
    var danger: UIColor { palette[1] }
    var ok: UIColor { palette[2] }
    var info: UIColor { palette[4] }

    func color(_ color: TerminalColor) -> UIColor {
        switch color {
        case .defaultForeground:
            return foreground
        case .defaultBackground:
            return background
        case .ansi(let index):
            guard index >= 0, index < palette.count else { return foreground }
            return palette[index]
        }
    }
}

enum AppTheme: String, CaseIterable, Identifiable {
    case day
    case night
    case system

    var id: String { rawValue }

    var label: String {
        switch self {
        case .day: return "Day"
        case .night: return "Night"
        case .system: return "System"
        }
    }

    func resolved(for colorScheme: ColorScheme) -> TerminalTheme {
        switch self {
        case .day: return .paper
        case .night: return .night
        case .system: return colorScheme == .dark ? .night : .paper
        }
    }

    /// Nil for follow-the-system: forcing the scheme back into the environment
    /// the theme was read from would make the two chase each other.
    var preferredColorScheme: ColorScheme? {
        switch self {
        case .day: return .light
        case .night: return .dark
        case .system: return nil
        }
    }
}

extension TerminalTheme {
    /// Day. The app launches here: a phone terminal is used outdoors.
    static let paper = TerminalTheme(
        background: UIColor(red: 0.98, green: 0.97, blue: 0.94, alpha: 1),
        foreground: UIColor(red: 0.18, green: 0.18, blue: 0.17, alpha: 1),
        dimForeground: UIColor(red: 0.45, green: 0.44, blue: 0.42, alpha: 1),
        selection: UIColor(red: 0.25, green: 0.48, blue: 0.88, alpha: 0.30),
        selectedForeground: UIColor(red: 0.10, green: 0.10, blue: 0.10, alpha: 1),
        chrome: UIColor(red: 0.95, green: 0.94, blue: 0.90, alpha: 1),
        chromeBorder: UIColor(red: 0.85, green: 0.83, blue: 0.78, alpha: 1),
        accent: UIColor(red: 0.20, green: 0.42, blue: 0.78, alpha: 1),
        palette: makePalette(base: [
            UIColor(red: 0.20, green: 0.20, blue: 0.20, alpha: 1),
            UIColor(red: 0.68, green: 0.14, blue: 0.14, alpha: 1),
            UIColor(red: 0.16, green: 0.46, blue: 0.20, alpha: 1),
            UIColor(red: 0.60, green: 0.44, blue: 0.05, alpha: 1),
            UIColor(red: 0.13, green: 0.35, blue: 0.72, alpha: 1),
            UIColor(red: 0.51, green: 0.20, blue: 0.62, alpha: 1),
            UIColor(red: 0.09, green: 0.45, blue: 0.48, alpha: 1),
            UIColor(red: 0.42, green: 0.42, blue: 0.40, alpha: 1),
            UIColor(red: 0.40, green: 0.40, blue: 0.38, alpha: 1),
            UIColor(red: 0.80, green: 0.24, blue: 0.22, alpha: 1),
            UIColor(red: 0.24, green: 0.58, blue: 0.28, alpha: 1),
            UIColor(red: 0.72, green: 0.55, blue: 0.10, alpha: 1),
            UIColor(red: 0.22, green: 0.47, blue: 0.85, alpha: 1),
            UIColor(red: 0.62, green: 0.30, blue: 0.73, alpha: 1),
            UIColor(red: 0.14, green: 0.56, blue: 0.60, alpha: 1),
            UIColor(red: 0.15, green: 0.15, blue: 0.14, alpha: 1)
        ])
    )

    /// Night.
    static let night = TerminalTheme(
        background: UIColor(red: 0.035, green: 0.039, blue: 0.047, alpha: 1),
        foreground: UIColor(red: 0.86, green: 0.89, blue: 0.90, alpha: 1),
        dimForeground: UIColor(red: 0.55, green: 0.58, blue: 0.60, alpha: 1),
        selection: UIColor(red: 0.25, green: 0.48, blue: 0.88, alpha: 0.75),
        selectedForeground: .white,
        chrome: UIColor(red: 0.08, green: 0.09, blue: 0.10, alpha: 1),
        chromeBorder: UIColor(red: 0.16, green: 0.17, blue: 0.19, alpha: 1),
        accent: UIColor(red: 0.36, green: 0.62, blue: 0.95, alpha: 1),
        palette: makePalette(base: [
            UIColor(red: 0.04, green: 0.05, blue: 0.06, alpha: 1),
            UIColor(red: 0.83, green: 0.27, blue: 0.31, alpha: 1),
            UIColor(red: 0.36, green: 0.73, blue: 0.43, alpha: 1),
            UIColor(red: 0.86, green: 0.70, blue: 0.32, alpha: 1),
            UIColor(red: 0.32, green: 0.58, blue: 0.91, alpha: 1),
            UIColor(red: 0.75, green: 0.42, blue: 0.82, alpha: 1),
            UIColor(red: 0.31, green: 0.75, blue: 0.78, alpha: 1),
            UIColor(red: 0.86, green: 0.89, blue: 0.90, alpha: 1),
            UIColor(red: 0.35, green: 0.37, blue: 0.40, alpha: 1),
            UIColor(red: 0.93, green: 0.42, blue: 0.44, alpha: 1),
            UIColor(red: 0.50, green: 0.86, blue: 0.56, alpha: 1),
            UIColor(red: 0.95, green: 0.82, blue: 0.45, alpha: 1),
            UIColor(red: 0.47, green: 0.71, blue: 0.98, alpha: 1),
            UIColor(red: 0.86, green: 0.57, blue: 0.92, alpha: 1),
            UIColor(red: 0.45, green: 0.87, blue: 0.89, alpha: 1),
            UIColor(red: 1, green: 1, blue: 1, alpha: 1)
        ])
    )

    /// The sixteen theme colours, then the xterm 6×6×6 cube and its greys, which
    /// are fixed values and therefore the same in both themes.
    private static func makePalette(base: [UIColor]) -> [UIColor] {
        var colors = base
        colors.reserveCapacity(256)
        let levels: [CGFloat] = [0, 95, 135, 175, 215, 255]
        for red in levels {
            for green in levels {
                for blue in levels {
                    colors.append(UIColor(red: red / 255, green: green / 255, blue: blue / 255, alpha: 1))
                }
            }
        }
        for step in 0..<24 {
            let value = CGFloat(8 + step * 10) / 255
            colors.append(UIColor(white: value, alpha: 1))
        }
        return colors
    }
}
