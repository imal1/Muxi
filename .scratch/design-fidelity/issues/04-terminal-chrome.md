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

**Status:** ready-for-agent

- [ ] Back is a 21pt `‹` in `--ink2` in a 40×38 tap area, not a system-tinted chevron
- [ ] Host and path sit on one baseline-aligned row 6pt apart, host `500 13pt/1.2` monospaced, path `400 11pt/1.2` monospaced in `--ink3`
- [ ] The latency indicator is 10 bars, 2pt wide, 1.5pt apart, 1pt radius, heights `5,7,6,8,5,11,6,5,7,5`, in a 33.5×12 box
- [ ] One latency bar is `--warn`; the rest are `--accent`
- [ ] The latency indicator still renders from an empty sample array and shows no number
- [ ] The AI control reads "AI" at `600 11pt` monospaced with `.06em` tracking in `--ink3`, and is `#7E5A93` while the drawer is open
- [ ] The grid control is three 14×1.5pt bars 3pt apart in `--ink2`
- [ ] No status dot appears in the top bar
- [ ] The bar's fill is `--paper` and differs from the toolbar's and the terminal's
- [ ] Bar padding is `0/6/0/4` with 9pt gaps
- [ ] The existing test suite still passes
