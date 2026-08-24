import SwiftUI
import UIKit

/// A shadow layer, expressed the way SwiftUI's `.shadow` wants it. CSS spread has
/// no SwiftUI equivalent, so the design's `-12px` spread on the outer card layer is
/// folded into a smaller radius rather than carried.
struct ThemeShadow: Equatable {
    var color: UIColor
    var radius: CGFloat
    var x: CGFloat
    var y: CGFloat
}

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

    /// The specular top edge of a raised surface — cards, buttons, keys.
    ///
    /// The design file declares `--keyEdge`, `--keyLift`, `--accentShadow`,
    /// `--segLift` and `--inkShadow` and sets every one of them to `none` or
    /// `transparent`, so the built app inherited a surface with no light on it.
    /// That absence, not the palette, is what reads as plastic on a device: an
    /// OLED panel gives a flat fill nothing to reflect. One lit edge is the
    /// cheapest physical cue that a surface is above what is behind it.
    var edge: UIColor

    /// Keys: their fill, the toolbar behind them, and the pressed state.
    var keybg: UIColor
    var keyGrad: UIColor
    var keyPress: UIColor
    var barGrad: UIColor

    var cardShadow: [ThemeShadow]
    var keyShadow: ThemeShadow
    /// `--glassShadow`, under the floating tab bar. The blurred pill sits over
    /// scrolling content and needs to read as being in front of it.
    var glassShadow: ThemeShadow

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
        edge: hex(0xFFFFFF, 0.75),
        keybg: hex(0xFFFFFF),
        keyGrad: hex(0xEAE6DC),
        keyPress: hex(0xDFDACE),
        barGrad: hex(0xF1EEE6),
        // `0 1px 2px rgba(38,34,28,.05), 0 8px 20px -12px rgba(38,34,28,.12)`.
        // The second layer's `-12px` spread shrinks the shadow shape by 12 points
        // a side before the blur — on a card only ~50 points tall that is most of
        // it, leaving a tight lift rather than a cast. SwiftUI has no spread, and
        // the port dropped it while keeping the full blur, which is why the day
        // theme wears a grey halo on a device: a shadow roughly four times the
        // area the design asked for. Approximated here by pulling the radius and
        // offset in instead.
        // ponytail: hand-approximated spread; render the layer into a shrunk
        // shape if a card ever needs the cast to be exact.
        cardShadow: [
            ThemeShadow(color: hex(0x26221C, 0.05), radius: 1, x: 0, y: 1),
            ThemeShadow(color: hex(0x26221C, 0.10), radius: 5, x: 0, y: 5)
        ],
        keyShadow: ThemeShadow(color: hex(0x26221C, 0.10), radius: 0, x: 0, y: 1),
        glassShadow: ThemeShadow(color: hex(0x26221C, 0.13), radius: 15, x: 0, y: 10),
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
        // Warm rather than white: the light in this theme is the same light the
        // ink is. A shadow does nothing on an OLED panel where the desk is
        // already near-black, so in night the edge is the only depth cue.
        edge: hex(0xF0EBDE, 0.14),
        keybg: hex(0x2A2924),
        keyGrad: hex(0x2B2A24),
        keyPress: hex(0x35342C),
        barGrad: hex(0x131210),
        cardShadow: [ThemeShadow(color: hex(0x000000, 0.4), radius: 1, x: 0, y: 1)],
        keyShadow: ThemeShadow(color: hex(0x000000, 0.35), radius: 0, x: 0, y: 1),
        glassShadow: ThemeShadow(color: hex(0x000000, 0.5), radius: 15, x: 0, y: 10),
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
