# 02 — Backfill every remaining screen into the string catalogue

**What to build:** Ticket 01 sets the pattern on the settings screen. This one applies it everywhere else: the home screen, the profile editor, the known hosts and keys screens, the font picker, the connecting screen, the failure screen, the session grid, the key toolbar and the AI drawer. Every hardcoded string moves into the catalogue and gets its Chinese translation; every place that sizes text or controls takes its metrics from the language-aware type instead of a constant.

This is mechanical work and it should stay that way. If a screen resists — a string built by interpolation, a label that turns out to be two sentences glued together — fix the string, not the pattern. The pattern was decided in 01.

Two things stay in English regardless of the setting. Terminal content is remote output and is never touched. Host keys, fingerprints and other protocol text are identifiers, not prose.

This ticket edits screens that `.scratch/design-landing/` tickets produced. That is expected: those tickets are closed and their files are not being reopened, but their code is ordinary code.

**Blocked by:** 01 (the catalogue, the locale injection and the metrics type), 03 (it rearranges which screens exist and where they sit; backfilling strings into a navigation structure that is being replaced means doing the work twice).

**Status:** todo

- [ ] No user-facing string literal remains in any view outside the terminal renderer
- [ ] Every screen renders correctly in both languages with no clipped or overflowing labels
- [ ] Terminal output is unaffected by the language setting
- [ ] Host keys and fingerprints render identically in both languages
- [ ] Every screen's text and control sizing comes from the language metrics type
- [ ] Switching language from Settings updates every screen, including ones already on the navigation stack
