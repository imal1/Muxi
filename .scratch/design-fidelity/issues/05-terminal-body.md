# 05 — Fix the terminal body's cursor, insets, line height and font faces

**What to build:** Four defects in the terminal's own drawing. The first is not merely a fidelity gap — the cursor is very nearly invisible.

**The cursor.** `TerminalView.swift:413` fills it with `UIColor.white.withAlphaComponent(0.22)`. On the day theme's `#FBFAF5` paper that is white on near-white. The design specifies a solid `var(--accent)` block, `width:7px`, blinking on `mxCaret 1.1s steps(1)` — full opacity for the first 48% of the cycle, `.05` for the rest. Take the colour from the theme so night works too.

**Content insets.** The design's scroll area is padded `9px 10px 12px` (line 332). `draw`, `rowRect` and the touch mapping all start at x=0, y=0, so glyphs touch the bezel. The inset has to reach the hit-testing and the reported window size, not only the drawing.

**Line height.** The design is `1.42` — 19.9pt at a 14pt font. `recalculateMetrics` uses `ceil(font.lineHeight + 2)`, about 19pt, or 1.36.

**Font faces.** `TerminalFontFace` offers System Mono, Menlo and Courier New. The design offers SF Mono, **JetBrains Mono (the default)**, IBM Plex Mono and Space Mono, each with a note — 系统原生 / 高 x-height / 略圆润 / 宽体 (lines 447-460). JetBrains Mono, IBM Plex Mono and Space Mono are not on iOS and would need bundling; that is the substance of this ticket, and if a face cannot be bundled, say so in the comments rather than silently keeping Courier New. The design's default is JetBrains Mono, and the app's default should follow whichever faces land.

Changing the cell metrics changes the reported window size, so check the resize path still debounces as ticket 08 of the previous effort required.

**Blocked by:** 01 — the cursor takes its colour from the theme.

**Status:** ready-for-agent

- [ ] The cursor is a solid 7pt-wide block in the theme accent, visible against the day background
- [ ] The cursor blinks on a 1.1s cycle, full opacity to 48% then `.05`, stepped rather than eased
- [ ] Terminal content is inset `9/10/12`, and the inset is reflected in hit-testing and in the size reported to the host
- [ ] Line height is 1.42 of the font size
- [ ] The font picker offers the design's four faces, with any that cannot be bundled named in the comments
- [ ] The default face matches the design's, given what shipped
- [ ] A burst of size changes still results in one resize reaching the transport
- [ ] The existing test suite still passes
