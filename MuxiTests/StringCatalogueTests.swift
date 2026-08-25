import XCTest
@testable import Muxi

/// The catalogue is the whole of the localisation: a view that reads a key which
/// is not in it renders the English key itself, and nothing at build time says so.
/// These are the checks that would have caught the backfill going half done.
final class StringCatalogueTests: XCTestCase {
    /// Every entry carries its Chinese. An English-only entry is a screen that
    /// silently stays in English for the language the app defaults to.
    func testEveryEntryIsTranslatedIntoChinese() {
        let entries = catalogue
        let untranslated = entries.keys.filter { key in
            guard
                let localizations = entries[key]?["localizations"] as? [String: Any],
                let chinese = localizations["zh-Hans"] as? [String: Any],
                let unit = chinese["stringUnit"] as? [String: Any],
                unit["state"] as? String == "translated",
                let value = unit["value"] as? String, !value.isEmpty
            else { return true }
            return false
        }

        XCTAssertEqual(untranslated.sorted(), [], "keys with no Chinese in the catalogue")
    }

    /// The screens that were backfilled, one key each. A key renamed in a view
    /// without being renamed here would leave that screen in English.
    func testTheBackfilledScreensHaveTheirKeys() {
        let keys = [
            "Active",                                 // home
            "Credential",                             // profile editor
            "Tall x-height",                          // font picker
            "Authentication complete",                // connecting
            "Edit credentials",                       // failure
            "SESSIONS · %lld",                        // session grid
            "CLAUDE · OUTPUT STAYS IN THE TERMINAL",  // AI drawer
            "Transferring",                           // files
            "Run %lld steps",                         // snippets
            "^b prefix",                              // key toolbar
            "Run step",                               // runbook bar
            "Known hosts",                            // keys and credentials
            "Welcome back",                           // welcome
            "Keep pulling for the welcome screen"     // the way back, on all three lists
        ]

        for key in keys {
            XCTAssertNotNil(catalogue[key], "missing catalogue entry: \(key)")
        }
    }

    /// The one that bites: a lookup outside a `Text` reads whichever language the
    /// device is in, and the plain `locale:` argument does not change that — it
    /// only formats. `String(localized:in:)` is the one that picks the table, so
    /// the language the root injects reaches these call sites through it alone.
    func testLookupFollowsTheLocaleItIsGiven() {
        XCTAssertEqual(String(localized: "Retry", in: AppLanguage.chinese.locale), "重试")
        XCTAssertEqual(String(localized: "Retry", in: AppLanguage.english.locale), "Retry")
    }

    /// The counts are two keys rather than a plural rule, so the singular has to
    /// exist on its own.
    func testBothSidesOfACountAreTranslated() {
        let chinese = AppLanguage.chinese.locale
        XCTAssertEqual(String(localized: "1 host", in: chinese), "1 台主机")
        XCTAssertEqual(String(localized: "\(7) hosts", in: chinese), "7 台主机")
    }

    // MARK: Reading the catalogue

    /// The catalogue is compiled into `.lproj/.strings` before it reaches a
    /// bundle, so the entries are read from the source file itself — the same
    /// trick the debug password helper uses to find the repository.
    private var catalogue: [String: [String: Any]] {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Muxi/Resources/Localizable.xcstrings")
        guard
            let data = try? Data(contentsOf: url),
            let parsed = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let strings = parsed["strings"] as? [String: [String: Any]]
        else {
            XCTFail("the string catalogue is not in the bundle")
            return [:]
        }
        return strings
    }
}
