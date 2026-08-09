# 13 — Rebuild the font picker with size chips and a live preview

**What to build:** `FontSettingsView` is a `Form` with a continuous `Slider` and a row of `M`s. The design is a card of radio rows, five discrete size chips and a live terminal preview.

Design lines 447-471.

**The face rows.** Each carries a 16px radio dot — `1.5px` border, an 8px fill when selected — the face name, and a note in `--ink3`: 系统原生 / 高 x-height / 略圆润 / 宽体. The app has no dot and no note.

**The sizes are five chips**, not a slider: `flex:1; padding:9px 0; border-radius:8px; border:1px solid; font:500 12px` monospaced, over the set `[12, 13, 14, 16, 18]` (line 820). The app's slider offers values the design does not.

**The preview is a live terminal block** on `--termbg` at `border-radius:12px` showing four coloured rows of htop-like output in the chosen face and size. The app shows a row of `M` characters, which demonstrates neither colour nor line height.

The faces on offer depend on what ticket 05 manages to bundle; this ticket presents whatever landed, with the notes the design gives for the faces that are there.

**Blocked by:** 05 — the set of faces to present is decided there. 02 — the card, row and chip shapes come from there.

**Status:** ready-for-agent

- [ ] Face rows carry a 16pt radio dot with a 1.5pt border and an 8pt fill when selected
- [ ] Each face row carries the design's note in `--ink3`
- [ ] Size is chosen from five chips over `[12, 13, 14, 16, 18]`, not a slider
- [ ] Chips are `9pt` vertical padding at 8pt radius with a 1pt border and a `500 12pt` monospaced label, equal width
- [ ] The preview is a terminal block on `--termbg` at 12pt radius
- [ ] The preview shows four rows of coloured output, not repeated characters
- [ ] The preview redraws in the chosen face and size
- [ ] The screen is cards, not a `Form`, with the shared 44pt header
- [ ] The existing test suite still passes
