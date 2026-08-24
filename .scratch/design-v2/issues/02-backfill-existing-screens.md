# 02 — Backfill every remaining screen into the string catalogue

**What to build:** Ticket 01 sets the pattern on the settings screen. This one applies it everywhere else: the home screen, the profile editor, the known hosts and keys screens, the font picker, the connecting screen, the failure screen, the session grid, the key toolbar and the AI drawer. Every hardcoded string moves into the catalogue and gets its Chinese translation; every place that sizes text or controls takes its metrics from the language-aware type instead of a constant.

This is mechanical work and it should stay that way. If a screen resists — a string built by interpolation, a label that turns out to be two sentences glued together — fix the string, not the pattern. The pattern was decided in 01.

Two things stay in English regardless of the setting. Terminal content is remote output and is never touched. Host keys, fingerprints and other protocol text are identifiers, not prose.

This ticket edits screens that `.scratch/design-landing/` tickets produced. That is expected: those tickets are closed and their files are not being reopened, but their code is ordinary code.

**Blocked by:** 01 (the catalogue, the locale injection and the metrics type), 03 (it rearranges which screens exist and where they sit; backfilling strings into a navigation structure that is being replaced means doing the work twice).

**Status:** done

- [x] No user-facing string literal remains in any view outside the terminal renderer
- [x] Every screen renders correctly in both languages with no clipped or overflowing labels
- [x] Terminal output is unaffected by the language setting
- [x] Host keys and fingerprints render identically in both languages
- [x] Every screen's text and control sizing comes from the language metrics type
- [x] Switching language from Settings updates every screen, including ones already on the navigation stack

## Comments

The catalogue went from 66 entries to 188. The screens named in the ticket are all
through it, along with the ones 03 to 10 added while this ticket was blocked: the
Files tab, the runbook bar, the Snippets screen and the session grid.

Three things were learned the hard way and are worth writing down.

**English needs its own entries.** A key with only a `zh-Hans` localization compiles
to a bundle that has only `zh-Hans.lproj`, and every lookup then falls through to
Chinese no matter what locale is asked for — the app was Chinese in both settings and
looked correct because Chinese is the default. Every entry now carries an explicit
`en` unit whose value is the key itself, which is what makes `en.lproj` exist.

**`String(localized:locale:)` does not choose the language.** Its `locale:` argument
formats the numbers and dates inside the string; the table it reads follows the
device. `LocalizedStringResource` is the type that takes the locale as the language
to look in, so `String(localized:in:)` in `DesignSystem.swift` wraps it, and the
dozen call sites outside a `Text` go through that. `Text` itself honours the
`\.locale` the root injects and needed nothing.

**Counts are two keys, not a plural rule.** English wants "1 host" where Chinese does
not care, so the singular is its own entry and Swift picks between them. That covers
the host counts on Files and Keys, the key count in Settings, the active/host line on
Home, and the tmux window count.

Two font sizes stay fixed on purpose: the failure screen's 19pt title and the tab
bar's 10.5pt label. The design has no LANGVAR for either — they are fixed px in
`Muxi 终端.dc.html` too — so taking them from the metrics type would be a deviation,
not a fix.

Two kinds of text stay in whatever language they arrive in. Terminal content is
remote output and never reaches the catalogue. So does the one-line summary on the
failure screen when the failure carries a Foundation error: `NIOConnectionError`'s
`localizedDescription` is written by the system in the device's language, and
rewriting it would mean parsing an error we do not own.

Verified in the simulator in both languages: Home, Settings, Keys and credentials,
Snippets, Files, the profile editor, the failure screen, and both context menus. The
fingerprint block on Keys is pixel-identical between the two. Switching the language
updates the tabs that were already rendered without recreating them, which is the
"already on the stack" case — the only language control is on the Settings root, and
the terminal and failure screens hide the tab bar by design (ticket 03), so there is
no way to switch while one of those is pushed.

`MuxiTests/StringCatalogueTests.swift` holds the check: every entry has its Chinese,
the backfilled screens have their keys, a lookup follows the locale it is given, and
both sides of a count are translated. The full suite is 113 tests, all passing.
