import XCTest
@testable import Muxi

/// The design swaps type metrics with the language, not only the words. English
/// body text at the sizes tuned for Chinese reads cramped, so the metrics are what
/// prove the language switch did more than translate.
final class LanguageMetricsTests: XCTestCase {
    func testBodyTypeDiffersByLanguage() {
        let chinese = LanguageMetrics.of(.chinese)
        let english = LanguageMetrics.of(.english)

        XCTAssertEqual(chinese.body, 13)
        XCTAssertEqual(english.body, 14)
        XCTAssertGreaterThan(english.body, chinese.body)

        XCTAssertEqual(chinese.bodyLineHeight, 1.65)
        XCTAssertEqual(english.bodyLineHeight, 1.55)
        XCTAssertLessThan(english.bodyLineHeight, chinese.bodyLineHeight)
    }

    /// The design scales the controls alongside the type; a larger label in a
    /// button of the old height would sit tight against its edges.
    func testControlsScaleWithTheLanguage() {
        let chinese = LanguageMetrics.of(.chinese)
        let english = LanguageMetrics.of(.english)

        XCTAssertGreaterThan(english.buttonHeight, chinese.buttonHeight)
        XCTAssertGreaterThan(english.segmentPadding, chinese.segmentPadding)
    }

    /// Chinese is the design's own baseline, and the button height it derives has
    /// to land on the 48pt the rest of the design system was drawn against.
    func testChineseKeepsTheDrawnButtonHeight() {
        XCTAssertEqual(LanguageMetrics.chinese.buttonHeight, 48)
    }

    /// `--fsTitle` is 34px in both `LANGVARS` blocks: the tab roots' title is one
    /// of the few sizes the design does not swap with the language.
    func testTitleIsTheDesignsOwnSizeInBothLanguages() {
        XCTAssertEqual(LanguageMetrics.chinese.title, 34)
        XCTAssertEqual(LanguageMetrics.english.title, 34)
    }

    func testLanguageCarriesItsOwnLocale() {
        XCTAssertEqual(AppLanguage.chinese.locale.identifier, "zh-Hans")
        XCTAssertEqual(AppLanguage.english.locale.identifier, "en")
    }
}
