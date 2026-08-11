# 01 — Stand up localisation, and prove it on the settings screen

**What to build:** The app has no localisation of any kind — no `.xcstrings`, no `.lproj`, every string a literal in a view. The design now shows a Chinese/English segmented control in Settings, so language is chosen in the app rather than inherited from the phone: a user whose device is in English may well want Muxi in Chinese, and the design would not draw the control otherwise.

Add a string catalogue and a language preference persisted through `AppStorage`, then inject the choice as `\.locale` at the root so every view below resolves strings the ordinary way. Do not build a dictionary type of your own; the catalogue and `String(localized:)` already handle plurals and the tooling that comes with them.

Language also carries typography. The design retunes it on every screen when the language changes: English body text one point larger, line height relaxed from 1.65 to 1.55, buttons and segmented controls scaled to match. These are metrics, not translations, and they do not belong in the string catalogue. Add a type that returns them for a language and put it in `DesignSystem.swift` with the rest of the design system, so a view asks the design system for its metrics rather than branching on a language code.

Scope the screen work to Settings only. It is where the control lives, so it is the screen that proves the whole path end to end: change the language, watch the strings and the metrics both follow. Every other screen is ticket 02.

**Blocked by:** nothing.

**Status:** done

- [x] A string catalogue exists and the settings screen reads every one of its strings from it
- [x] The language segmented control offers Chinese and English, and the choice survives a relaunch
- [x] Changing the language updates the settings screen without a restart
- [x] Typography metrics are selected by language from a type in `DesignSystem.swift`, not branched on inline in views
- [x] English body text is one point larger and its line height is 1.55 against Chinese at 1.65
- [x] Buttons and segmented controls take their sizing from the same language metrics
- [x] A test asserts that the metrics type returns different body size and line height for the two languages

## Comments

Landed. `Muxi/Resources/Localizable.xcstrings` carries the settings screen's strings with `zh-Hans` translations taken verbatim from the design's own `STR` table; English is the source language, so it needs no entries. `AppLanguage` in `Muxi/App/Settings.swift` persists the choice through `@AppStorage` and carries its own `Locale`, which `RootView` injects at the root beside `\.languageMetrics`.

`LanguageMetrics` in `DesignSystem.swift` is the design's `LANGVARS` block, one field per `--fs*` variable. `buttonHeight` and `segmentPadding` are derived from the button and segment sizes rather than hand-tuned again, so Chinese still lands on the 48pt the rest of the design system was drawn against — asserted in `MuxiTests/LanguageMetricsTests.swift`.

Two things came out of the work rather than the ticket. `SectionHeader` used `title.uppercased()`, which cases the catalogue key before lookup; it now uppercases with `.textCase(.uppercase)` on the `Text`. And a `ButtonStyle` is not a `View` and cannot read `@Environment`, so `DesignButtonStyle.makeBody` now returns a small nested view that can.
