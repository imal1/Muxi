# 09 — Make the session grid a pull-down overlay

**What to build:** The design presents the session grid as an overlay dropping from the top of the terminal. The app presents it as a `NavigationStack` in a sheet, which is a different interaction as well as a different look.

Design lines 510-513.

**The overlay.** A scrim at `position:absolute; inset:0; background:rgba(20,18,15,.5); backdrop-filter:blur(2px)`, and a panel inset 62px from the top with `border-radius:0 0 22px 22px; padding:14px 16px 18px; box-shadow:0 20px 50px rgba(0,0,0,.25)`, entering on `mxRise .22s`. The terminal stays visible behind it.

**The header** reads "会话 · 4" with the count, and a "完成" control in `--accent`. The app has an inline navigation title "Sessions" and neither.

**The grid** is `grid-template-columns:1fr 1fr; gap:9px` — exactly two columns. The app uses `GridItem(.adaptive(minimum:150), spacing:12)`.

**The tile.** `border-radius:12px`; the active session takes `1.5px solid var(--accent)` and the others `1px solid var(--rule)`. The app draws no border at all and fills the whole tile with `theme.chrome`. A header strip at `padding:7px 9px` carries a 5pt dot, the title at `500 11.5px` monospaced and the window count — the count turns `--warn` amber when something is pending, where the app shows a 6pt accent dot instead. The preview is `height:70px; padding:6px 8px; background:var(--termbg); font-size:8.5px; line-height:1.5` — the app puts a 10pt preview on the chrome fill at a 120pt minimum height.

**The new-session tile** is `border:1px dashed var(--rule2); border-radius:12px; min-height:98px` with a `300 22px` `+` and "新会话" at `500 11px` in `--ink3`. The app fills it solid at 10pt radius and 120pt.

**Blocked by:** 02 — the tile is a card variant and the token set comes from 01.

**Status:** done

- [x] The grid is an overlay over the terminal, not a sheet; the terminal remains visible behind a `rgba(20,18,15,.5)` scrim with a 2pt blur
- [x] The panel is inset 62pt from the top with a `0/0/22/22` radius and the specified drop shadow, entering over 0.22s
- [x] The header shows the session count and an accent done control
- [x] The grid is exactly two columns 9pt apart
- [x] Tiles are 12pt radius; the active tile has a 1.5pt `--accent` border and the rest a 1pt `--rule` border
- [x] A tile header strip at `7/9` padding carries a 5pt dot, a `500 11.5pt` monospaced title and a window count
- [x] A pending count renders as `--warn` text, not a dot
- [x] The tile preview is 70pt tall on `--termbg` at 8.5pt/1.5 with `6/8` padding
- [x] The new-session tile is a 1pt dashed `--rule2` outline at 12pt radius and 98pt minimum height with a `300 22pt` plus
- [x] The existing test suite still passes

## Comments

Landed in `Muxi/App/SessionGridView.swift`, presented from `TerminalScreen` as an
`.overlay` rather than a `.sheet`. That was the point of the ticket: a sheet takes
the whole screen and hides the session you are switching away from, which is the
context that makes a tile recognisable in the first place.

The scrim is `rgba(20,18,15,.5)` over `.ultraThinMaterial` — SwiftUI has no
`backdrop-filter`, and the material is the platform's version of the same idea.
Tapping the scrim dismisses. The panel is inset 62pt, clipped to a bottom-only 22pt
radius through `.rect(topLeadingRadius:…)`, and rises 5pt over 0.22s.

`SessionPreview` grew metric parameters instead of being duplicated: the home card
is `11pt/1.55` on `--sunken` at 9pt radius with a caret, the tile is `8.5pt/1.5` on
`--termbg` square-cornered without one.

**The tile's window count is the pending count only.** The design shows a window
count beside the title and turns it amber when something is pending. The app has no
tmux window count to show, so the slot carries the amber `1` when
`session.isAwaitingInput` and nothing otherwise, rather than a fabricated number.

`NewSessionPicker` follows the same move as home: a card of `ProfileRow`s under the
shared header, not a `List`.

Verified on the simulator against the real host.
