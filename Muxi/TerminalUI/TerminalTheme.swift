import SwiftUI
import UIKit

/// One palette for both halves of the screen. The terminal drawing path and the
/// SwiftUI chrome read the same values, so they cannot drift apart.
///
/// The property names are the design's own token names (`docs/design/project/Muxi
/// 终端.dc.html`, lines 13-46) so a value can be checked against the source without
/// a translation step.
struct TerminalTheme: Equatable {
    /// Behind everything, where a screen is narrower than the window.
    var desk: UIColor
    /// Bars and drawers.
    var paper: UIColor
    /// Cards.
    var surface: UIColor
    /// Wells: code blocks, segmented-control tracks.
    var sunken: UIColor
    /// The terminal itself.
    var termbg: UIColor

    /// Hairlines. `rule2` is the heavier of the two.
    var rule: UIColor
    var rule2: UIColor

    /// Text, in descending prominence.
    var ink: UIColor
    var ink2: UIColor
    var ink3: UIColor

    var accent: UIColor
    /// Accent at card-fill strength, for chips and tints.
    var accentSoft: UIColor
    var warn: UIColor
    var danger: UIColor
    /// Locally echoed but unconfirmed characters. No consumer until Mosh lands
    /// (ADR-0002); defined so the theme is whole.
    var predict: UIColor
    var sel: UIColor

    /// `--edge` and `--edgeLow`: the bright top rim and the faint bottom one that
    /// together say a surface is raised.
    ///
    /// These carry the whole of the app's depth. The design draws no borders and
    /// no shadows on any component — every shadow token in the material spec is
    /// `0 0 0 transparent` — so a fill difference and these two rims are all a
    /// surface gets. That is not a reduction: a flat fill is what reads as plastic
    /// on an OLED panel, because a flat fill has nothing to reflect.
    ///
    /// Both are pure white in both themes. A warm rim on a warm surface reads as a
    /// colour cast rather than as light, which is the mistake the night theme made
    /// before the material spec pinned the value.
    var edge: UIColor
    var edgeLow: UIColor

    /// Keys: their fill, the toolbar behind them, and the pressed state.
    var keybg: UIColor
    var keyGrad: UIColor
    var keyPress: UIColor
    var barGrad: UIColor


    /// The 256 colours the app advertises through its terminal type.
    var palette: [UIColor]

    /// The terminal drawing path's vocabulary, mapped onto the design's tokens.
    var background: UIColor { termbg }
    var foreground: UIColor { ink }
    var dimForeground: UIColor { ink3 }
    var selection: UIColor { sel }
    var selectedForeground: UIColor { ink }

    func color(_ color: TerminalColor) -> UIColor {
        switch color {
        case .defaultForeground:
            return foreground
        case .defaultBackground:
            return background
        case .ansi(let index):
            guard index >= 0, index < palette.count else { return foreground }
            return palette[index]
        case .rgb(let red, let green, let blue):
            return UIColor(
                red: CGFloat(red) / 255.0,
                green: CGFloat(green) / 255.0,
                blue: CGFloat(blue) / 255.0,
                alpha: 1
            )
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
        desk: hex(0xE7E3DA),
        paper: hex(0xF7F5EF),
        surface: hex(0xFDFCF8),
        sunken: hex(0xF1EEE6),
        termbg: hex(0xFBFAF5),
        rule: hex(0x26221C, 0.10),
        rule2: hex(0x26221C, 0.18),
        ink: hex(0x24221E),
        ink2: hex(0x6B665C),
        ink3: hex(0x9A948A),
        accent: hex(0x3E7A55),
        accentSoft: hex(0x3E7A55, 0.10),
        warn: hex(0xA8792B),
        danger: hex(0xA8503C),
        predict: hex(0xB3ADA2),
        sel: hex(0x3E7A55, 0.16),
        edge: hex(0xFFFFFF, 0.85),
        edgeLow: hex(0xFFFFFF, 0.32),
        keybg: hex(0xFFFFFF),
        keyGrad: hex(0xEAE6DC),
        keyPress: hex(0xDFDACE),
        barGrad: hex(0xF1EEE6),
        palette: makePalette(
            black: hex(0x24221E),
            green: hex(0x3E7A55),
            blue: hex(0x3A6E9E),
            yellow: hex(0x96712A),
            red: hex(0xA8503C),
            magenta: hex(0x7E5A93),
            cyan: hex(0x2E7B7E),
            dim: hex(0x8E8880),
            white: hex(0x24221E)
        )
    )

    /// Night.
    static let night = TerminalTheme(
        desk: hex(0x0B0A09),
        paper: hex(0x171612),
        surface: hex(0x1E1D18),
        sunken: hex(0x131210),
        termbg: hex(0x141310),
        rule: hex(0xF0EBDE, 0.10),
        rule2: hex(0xF0EBDE, 0.20),
        ink: hex(0xEDE8DC),
        ink2: hex(0xA5A093),
        ink3: hex(0x6E6A60),
        accent: hex(0x7FBF92),
        accentSoft: hex(0x7FBF92, 0.13),
        warn: hex(0xD9AC63),
        danger: hex(0xD98A72),
        predict: hex(0x5E5A52),
        sel: hex(0x7FBF92, 0.18),
        // White, not the theme's warm ink. A shadow does nothing on an OLED panel
        // where the desk is already near-black, so at night these two rims are the
        // only depth there is — which is exactly why they must not be tinted.
        edge: hex(0xFFFFFF, 0.24),
        edgeLow: hex(0xFFFFFF, 0.09),
        keybg: hex(0x2A2924),
        keyGrad: hex(0x2B2A24),
        keyPress: hex(0x35342C),
        barGrad: hex(0x131210),
        palette: makePalette(
            black: hex(0x131210),
            green: hex(0x7FBF92),
            blue: hex(0x7FA8D4),
            yellow: hex(0xD9BE72),
            red: hex(0xD98A72),
            magenta: hex(0xB294C6),
            cyan: hex(0x6FC0C4),
            dim: hex(0x8A857C),
            white: hex(0xEDE8DC)
        )
    )

    static func hex(_ value: UInt32, _ alpha: CGFloat = 1) -> UIColor {
        UIColor(
            red: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: alpha
        )
    }

    /// The sixteen theme colours, then the xterm 6×6×6 cube and its greys, which
    /// are fixed values and therefore the same in both themes.
    ///
    /// The design gives one muted set rather than a normal and a bright one, so the
    /// bright half repeats it. Inventing brighter variants would put colours on
    /// screen the design never chose.
    private static func makePalette(
        black: UIColor,
        green: UIColor,
        blue: UIColor,
        yellow: UIColor,
        red: UIColor,
        magenta: UIColor,
        cyan: UIColor,
        dim: UIColor,
        white: UIColor
    ) -> [UIColor] {
        var colors: [UIColor] = [
            black, red, green, yellow, blue, magenta, cyan, white,
            dim, red, green, yellow, blue, magenta, cyan, white
        ]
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
