# 04 — Bring the terminal's top bar to the design

**What to build:** The top bar carries the right elements in the wrong shapes, and its latency indicator is drawn as something the design explicitly rejects.

Design lines 313-321.

**Layout.** Padding `0 6px 0 4px`, `gap:9px`. The back glyph is `‹` at 21px in `--ink2` inside a 40×38 tap area — the app uses `chevron.left` at 14pt in the system blue tint.

**Host and path share one baseline row** — `display:flex; align-items:baseline; gap:6px` — with the host at `500 13px/1.2 ui-monospace` and the path at `400 11px/1.2` monospaced in `--ink3`. The app stacks them in a `VStack`, and its host label is not monospaced.

**The latency indicator is 10 discrete bars**, not a line: `width:2px; height:5,7,6,8,5,11,6,5,7,5px; gap:1.5px; border-radius:1px; background:var(--accent)`, one bar in `--warn`, container 33.5×12 (line 315). `LatencySparkline` currently strokes a continuous 1pt polyline in `dimForeground` at 44×14. The design's rule is the same as on the home card: latency is bars, never a number. It still renders from an empty sample array without inventing values (ADR-0002).

**The AI control is the text "AI"** at `font:600 11px/1 ui-monospace; letter-spacing:.06em` in `--ink3`, turning `--t-magenta` `#7E5A93` while the drawer is open, in a 38pt-tall button (line 318). The app uses an SF Symbol `sparkles` at 14pt with no active state.

**The session grid control is three bars** — `14×1.5px, gap 3px`, `--ink2` (lines 319-321) — not `square.grid.2x2`.

**Remove** the 7pt status dot the app adds to this bar. In the design that dot lives on home cards only.

The bar's fill is `--paper`, distinct from the toolbar's `--barGrad` and the terminal's `--termbg`.

**Blocked by:** 01 — the bar needs `--paper`, `--ink2`, `--ink3`, `--warn` and the green accent.

**Status:** done

- [x] Back is a 21pt `‹` in `--ink2` in a 40×38 tap area, not a system-tinted chevron
- [x] Host and path sit on one baseline-aligned row 6pt apart, host `500 13pt/1.2` monospaced, path `400 11pt/1.2` monospaced in `--ink3`
- [x] The latency indicator is 10 bars, 2pt wide, 1.5pt apart, 1pt radius, heights `5,7,6,8,5,11,6,5,7,5`, in a 33.5×12 box
- [x] One latency bar is `--warn`; the rest are `--accent`
- [x] The latency indicator still renders from an empty sample array and shows no number
- [x] The AI control reads "AI" at `600 11pt` monospaced with `.06em` tracking in `--ink3`, and is `#7E5A93` while the drawer is open
- [x] The grid control is three 14×1.5pt bars 3pt apart in `--ink2`
- [x] No status dot appears in the top bar
- [x] The bar's fill is `--paper` and differs from the toolbar's and the terminal's
- [x] Bar padding is `0/6/0/4` with 9pt gaps
- [x] The existing test suite still passes

## Comments

Landed in `Muxi/App/TerminalScreen.swift`. `LatencySparkline` is deleted; the bar and
the home card now share `LatencyBars` from the design system, which the top bar
configures at 10 bars in a 12pt box.

Two notes:

- The design's `--warn` bar sits at a fixed index because the design's heights are a
  mock. Here it is whichever sample stands clear of the window —
  `LatencyBars.isSpike(_:in:factor:)`, at or above 1.6× the median. A steady
  connection therefore shows no amber bar, which is the honest reading: a
  permanently amber bar would say nothing. With no samples at all the bars sit flat
  in `--ink3` and no number appears, which keeps ADR-0002.
- The AI control takes its active colour from `theme.color(.ansi(5))` — the palette's
  magenta slot, which carries `--t-magenta` in both themes — rather than a literal
  `#7E5A93`, so night gets its own value.

The status dot is gone from the bar, as the ticket asked; it lives on home cards.

Review follow-up: the top bar's host and path row had picked up a tap gesture opening the
session grid. The ticket gives one grid affordance — the three bars — so the gesture is gone.
