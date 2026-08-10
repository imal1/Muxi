# 06 — Rebuild the key toolbar to the design's one-row layout

**What to build:** The toolbar works and is the wrong shape throughout. The design is one row of seven keys per page under a row of three pills; the app is two rows of 6/4/4 under a stock segmented picker, which makes it `44×2 + 8 = 96pt` plus the picker where the design is 44pt plus pills.

Design lines 364-399.

**The row.** `display:flex; gap:5px; padding:7px 7px 3px`. Keys are `flex:1` by default, but not uniformly: `ctrl` and `alt` take `flex:1.3`, `home`/`end`/`pgdn` take `flex:1.5`, the tmux prefix takes `flex:1.6` and the copy key `flex:1.4`. The app gives every key equal width.

**The key.** `background:var(--keyGrad)` `#EAE6DC` — the app uses `theme.background` `#FAF7F0`, which against the `#F2F0E6` bar makes keys nearly vanish. `border-radius:11px`, 10px on `ctrl` and `alt`. Label `500 12.5px/1 ui-monospace`; the app uses 14pt regular. Pressed state fills `var(--keyPress)` `#DFDACE` over `transition .08s`; the app has none. Every key stays at least 44pt tall.

**The key sets differ.** Design MOD is `esc ⇥ ctrl alt / - |`; the app adds `~ : $ * "` and spells `tab`. Design NAV ends `home end pgdn` with no pgup; the app has both. Design TMUX is `^b · c · n · % · " · [ · d`; the app spells them out.

**The page control is three pills**, not a picker: `padding:5px 9px; border-radius:99px; font:600 9.5px/1 ui-monospace; letter-spacing:.1em`, active on `--accentSoft` in `--accent`, in a row `gap:5px; padding:6px 0 8px`. Labels MOD / NAV / TMUX.

**Bottom padding** is `26px` when the keyboard is down and `2px` when it is up (line 838).

The bar's fill is `--barGrad`, distinct from the top bar's `--paper`.

Keep the encoding path and the latching behaviour as they are — both were demonstrated against a real host. This ticket changes appearance and layout only. The double-prefix behaviour recorded in the previous effort's ticket 09 is by design and stays.

**Blocked by:** 02 — the pill row is the shared segmented control's sibling and both need the tokens.

**Status:** done

- [x] Each page is one row of keys, and the toolbar is 44pt plus the pill row rather than two key rows
- [x] Keys sit 5pt apart with `7/7/3` padding
- [x] `ctrl` and `alt` are 1.3×, `home`/`end`/`pgdn` 1.5×, the tmux prefix 1.6× and copy 1.4× the width of a default key
- [x] Keys fill `--keyGrad` and are visibly distinct from the `--barGrad` bar
- [x] Key radius is 11pt, 10pt on `ctrl` and `alt`
- [x] Key labels are `500 12.5pt` monospaced
- [x] A pressed key fills `--keyPress` over 0.08s
- [x] Every key remains at least 44pt tall
- [x] The three key sets match the design's, including the omission of pgup
- [x] The page control is three pills at `600 9.5pt` monospaced with `.1em` tracking, 99pt radius, `5/9` padding, active on `--accentSoft` in `--accent`
- [x] Bottom padding is 26pt with the keyboard down and 2pt with it up
- [x] Keys still produce the same bytes and `ctrl`/`alt` still latch and clear
- [x] The existing test suite still passes

## Comments

Landed in `Muxi/App/KeyToolbar.swift`. The `TabView` and the segmented `Picker` are
gone; one row of seven keys sits under three pills, and the whole bar is 44pt plus
the pill row rather than 96pt plus a picker.

The design's flex weights have no SwiftUI equivalent, so a `GeometryReader` divides
the row: `unit = (width - 6 × 5) / page.totalWeight`, and each key takes
`unit × weight`. The weights are the design's — 1.3 for `ctrl` and `alt`, 1.5 for
`home`/`end`/`pgdn`, 1.6 for the tmux prefix, 1.4 for copy and detach.

Keys filled `theme.background` before, which against the bar left them all but
invisible; they now fill `--keyGrad` and press to `--keyPress` over 0.08s through
`KeyButtonStyle`.

**Keys the design does not have are gone**, which the ticket asked for explicitly:
`pgup` from NAV, `~ : $ * "` from MOD, and `p` (tmux previous-window) from TMUX. The
first two are reachable from the software keyboard; `p` is not, so a user who wants
the previous window now types the prefix key and then `p` on the keyboard. If that
turns out to matter in use, the design's seven-key row is what would have to give.

The encoding path, the latching and the double-prefix behaviour are untouched;
`literal`, `emit`, `tmux` and `clearLatchedModifiers` are the same code as before.
Verified live against the test host.
