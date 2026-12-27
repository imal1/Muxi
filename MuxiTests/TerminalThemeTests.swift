import UIKit
import XCTest
@testable import Muxi

/// The palette is the one file every screen draws from, and its values are copied
/// by hand out of `docs/design/project/Muxi 终端.dc.html` (lines 13-46). A typo in a
/// hex is invisible on screen and wrong everywhere, so the tokens are checked
/// against the design's own numbers.
final class TerminalThemeTests: XCTestCase {
    private func assertHex(
        _ color: UIColor,
        _ expected: UInt32,
        alpha expectedAlpha: CGFloat = 1,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        XCTAssertTrue(color.getRed(&red, green: &green, blue: &blue, alpha: &alpha), file: file, line: line)
        let actual = UInt32(round(red * 255)) << 16 | UInt32(round(green * 255)) << 8 | UInt32(round(blue * 255))
        XCTAssertEqual(
            String(format: "%06X", actual),
            String(format: "%06X", expected),
            file: file,
            line: line
        )
        XCTAssertEqual(alpha, expectedAlpha, accuracy: 0.005, file: file, line: line)
    }

    func testTerminalDefaultsAndPaletteFallbacksFollowTheActiveTheme() {
        for theme in [TerminalTheme.paper, .night] {
            XCTAssertEqual(theme.color(.defaultForeground), theme.foreground)
            XCTAssertEqual(theme.color(.defaultBackground), theme.background)
            XCTAssertEqual(theme.dimForeground, theme.ink3)
            XCTAssertEqual(theme.color(.ansi(-1)), theme.foreground)
            XCTAssertEqual(theme.color(.ansi(256)), theme.foreground)
        }
    }

    func testSystemThemeFollowsAppearanceAndExplicitChoicesOverrideIt() {
        XCTAssertEqual(AppTheme.system.resolved(for: .dark), .night)
        XCTAssertEqual(AppTheme.system.resolved(for: .light), .paper)
        XCTAssertNil(AppTheme.system.preferredColorScheme)
        XCTAssertEqual(AppTheme.day.resolved(for: .dark), .paper)
        XCTAssertEqual(AppTheme.day.preferredColorScheme, .light)
        XCTAssertEqual(AppTheme.night.resolved(for: .light), .night)
        XCTAssertEqual(AppTheme.night.preferredColorScheme, .dark)
        XCTAssertEqual(AppTheme.allCases.map(\.id), ["day", "night", "system"])
        XCTAssertEqual(AppTheme.allCases.map(\.label), ["Day", "Night", "System"])
    }

    func testDayTokensMatchTheDesign() {
        let theme = TerminalTheme.paper
        assertHex(theme.desk, 0xE7E3DA)
        assertHex(theme.paper, 0xF7F5EF)
        assertHex(theme.surface, 0xFDFCF8)
        assertHex(theme.sunken, 0xF1EEE6)
        assertHex(theme.termbg, 0xFBFAF5)
        assertHex(theme.rule, 0x26221C, alpha: 0.10)
        assertHex(theme.rule2, 0x26221C, alpha: 0.18)
        assertHex(theme.ink, 0x24221E)
        assertHex(theme.ink2, 0x6B665C)
        assertHex(theme.ink3, 0x9A948A)
        assertHex(theme.accent, 0x3E7A55)
        assertHex(theme.accentSoft, 0x3E7A55, alpha: 0.10)
        assertHex(theme.warn, 0xA8792B)
        assertHex(theme.danger, 0xA8503C)
        assertHex(theme.predict, 0xB3ADA2)
        assertHex(theme.sel, 0x3E7A55, alpha: 0.16)
        assertHex(theme.edge, 0xFFFFFF, alpha: 0.85)
        assertHex(theme.edgeLow, 0xFFFFFF, alpha: 0.32)
        assertHex(theme.keybg, 0xFFFFFF)
        assertHex(theme.keyGrad, 0xEAE6DC)
        assertHex(theme.keyPress, 0xDFDACE)
        assertHex(theme.barGrad, 0xF1EEE6)
    }

    func testNightTokensMatchTheDesign() {
        let theme = TerminalTheme.night
        assertHex(theme.desk, 0x0B0A09)
        assertHex(theme.paper, 0x171612)
        assertHex(theme.surface, 0x1E1D18)
        assertHex(theme.sunken, 0x131210)
        assertHex(theme.termbg, 0x141310)
        assertHex(theme.rule, 0xF0EBDE, alpha: 0.10)
        assertHex(theme.rule2, 0xF0EBDE, alpha: 0.20)
        assertHex(theme.ink, 0xEDE8DC)
        assertHex(theme.ink2, 0xA5A093)
        assertHex(theme.ink3, 0x6E6A60)
        assertHex(theme.accent, 0x7FBF92)
        assertHex(theme.accentSoft, 0x7FBF92, alpha: 0.13)
        assertHex(theme.warn, 0xD9AC63)
        assertHex(theme.danger, 0xD98A72)
        assertHex(theme.predict, 0x5E5A52)
        assertHex(theme.sel, 0x7FBF92, alpha: 0.18)
        assertHex(theme.edge, 0xFFFFFF, alpha: 0.24)
        assertHex(theme.edgeLow, 0xFFFFFF, alpha: 0.09)
        assertHex(theme.keybg, 0x2A2924)
        assertHex(theme.keyGrad, 0x2B2A24)
        assertHex(theme.keyPress, 0x35342C)
        assertHex(theme.barGrad, 0x131210)
    }

    /// The night theme's top rim was the theme's warm off-white before the material
    /// spec pinned it, and a warm rim on a warm surface reads as a colour cast
    /// rather than as light. Both rims are white in both themes; only their alpha
    /// differs. This is the mistake worth a test, because it is invisible in a
    /// screenshot and obvious on a panel.
    func testBothRimsAreWhiteInBothThemes() {
        for theme in [TerminalTheme.paper, TerminalTheme.night] {
            for rim in [theme.edge, theme.edgeLow] {
                var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
                XCTAssertTrue(rim.getRed(&red, green: &green, blue: &blue, alpha: &alpha))
                XCTAssertEqual(red, 1, accuracy: 0.001)
                XCTAssertEqual(green, 1, accuracy: 0.001)
                XCTAssertEqual(blue, 1, accuracy: 0.001)
            }
            XCTAssertGreaterThan(
                theme.edge.cgColor.alpha,
                theme.edgeLow.cgColor.alpha,
                "The top rim catches the light; the bottom one only returns some of it."
            )
        }
    }

    /// The three chrome greys were one value before this landed, which is why the
    /// bar, the toolbar and the terminal were indistinguishable.
    func testChromeGreysAreThreeSeparateValues() {
        for theme in [TerminalTheme.paper, TerminalTheme.night] {
            XCTAssertNotEqual(theme.paper, theme.barGrad)
            XCTAssertNotEqual(theme.barGrad, theme.termbg)
            XCTAssertNotEqual(theme.paper, theme.termbg)
        }
    }

    func testAnsiSlotsCarryTheDesignsMutedSet() {
        let day = TerminalTheme.paper
        assertHex(day.color(.ansi(1)), 0xA8503C)
        assertHex(day.color(.ansi(2)), 0x3E7A55)
        assertHex(day.color(.ansi(3)), 0x96712A)
        assertHex(day.color(.ansi(4)), 0x3A6E9E)
        assertHex(day.color(.ansi(5)), 0x7E5A93)
        assertHex(day.color(.ansi(6)), 0x2E7B7E)
        assertHex(day.color(.ansi(8)), 0x8E8880)

        let night = TerminalTheme.night
        assertHex(night.color(.ansi(1)), 0xD98A72)
        assertHex(night.color(.ansi(2)), 0x7FBF92)
        assertHex(night.color(.ansi(3)), 0xD9BE72)
        assertHex(night.color(.ansi(4)), 0x7FA8D4)
        assertHex(night.color(.ansi(5)), 0xB294C6)
        assertHex(night.color(.ansi(6)), 0x6FC0C4)
        assertHex(night.color(.ansi(8)), 0x8A857C)
    }

    /// The xterm cube and greys sit above the sixteen theme slots and are fixed
    /// values, so their indices must not have shifted.
    func testPaletteKeepsItsXtermTail() {
        let theme = TerminalTheme.paper
        XCTAssertEqual(theme.palette.count, 256)
        assertHex(theme.color(.ansi(16)), 0x000000)
        assertHex(theme.color(.ansi(231)), 0xFFFFFF)
    }

    /// ADR-0006: no component draws its own shadow, so there is no shadow token
    /// left to carry one. The rims are the whole of a surface's depth, and they
    /// are the thing worth pinning.
    func testEveryThemeCarriesBothRims() {
        for theme in [TerminalTheme.paper, TerminalTheme.night] {
            XCTAssertGreaterThan(theme.edge.cgColor.alpha, theme.edgeLow.cgColor.alpha)
        }
        assertHex(TerminalTheme.paper.edge, 0xFFFFFF, alpha: 0.85)
        assertHex(TerminalTheme.paper.edgeLow, 0xFFFFFF, alpha: 0.32)
        assertHex(TerminalTheme.night.edge, 0xFFFFFF, alpha: 0.24)
        assertHex(TerminalTheme.night.edgeLow, 0xFFFFFF, alpha: 0.09)
    }

    /// The principle from ADR-0006, as the only assertion strong enough to survive
    /// someone who has not read it: no component draws its own border or shadow,
    /// so the theme carries nothing a component could draw one from.
    ///
    /// A colour is all a shadow's offset, radius and spread are missing from, which
    /// is why this is a check on types rather than on values. A shadow token cannot
    /// be reintroduced without adding a field of some other shape, and that is the
    /// thing this fails on. The rims are colours and stay.
    func testTheThemeCarriesNothingButColour() {
        for child in Mirror(reflecting: TerminalTheme.paper).children {
            let name = child.label ?? "an unnamed field"
            XCTAssertTrue(
                child.value is UIColor || child.value is [UIColor],
                "\(name) is \(type(of: child.value)); the theme holds colours only, so a component has no shadow or border to draw"
            )
        }
    }
}
