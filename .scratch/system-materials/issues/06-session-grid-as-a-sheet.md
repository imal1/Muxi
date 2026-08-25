# 06 — Present the session grid as a system sheet

**What to build:** The grid the user summons to switch between live sessions is presented as a system sheet over the terminal, drawing its own material and its own separation from what is behind it.

**Blocked by:** 01.

**Status:** done

The grid currently sits on the pre-Liquid-Glass material and adds the largest shadow in the app on top of it — a wide, soft, pure-black cast that is not read from any token and is exactly the kind of grey halo this whole effort exists to remove. It goes here, with nothing replacing it.

The cards inside the grid also carry strokes: a dashed one on the new-session tile and a solid one that thickens on the active session. Both are borders under the principle. The active session still has to be distinguishable — a fill difference is the intended replacement, not a thinner stroke.

- [x] The grid is presented as a system sheet
- [x] The hard-coded shadow is gone and nothing replaces it
- [x] Cards carry no strokes; the active session is still obvious at a glance
- [x] The new-session tile still reads as an action rather than as a session
- [x] Switching sessions from the grid works as before, including from the terminal's pull-down

## Notes from the build

Presented with `.presentationDetents([.medium, .large])`, which is what answers
the objection the old doc comment raised: the session being switched away from
stays visible behind a detented sheet, so a tile is still recognisable.

Gone with it: the hand-laid dim layer, the `.ultraThinMaterial` under it, the
`.black.opacity(0.25)` cast, the panel's own clip shape and its rise animation.
The active tile now reads as `--accentSoft` fill against `--surface`; the
new-session tile reads as `--sunken` where it used to be a dashed outline.

## From the device look

The grid sat halfway down the detent instead of under the drag indicator. The
panel asked for `.frame(maxWidth: .infinity, alignment: .top)`, and a top
alignment needs a height to align against — without `maxHeight` the stack was
its natural height and the sheet centred it, so the alignment argument had
nothing to do. It carries `maxHeight: .infinity` now.

This was a leftover from the overlay the ticket replaced, where the panel was
laid out by hand and its height was the whole of it.
