# 09 — Teach the renderer to honour the unconfirmed flag

**What to build:** `TerminalCellFlags.unconfirmed` exists and is marked reserved. `TerminalTheme.predict` exists in both themes. Nothing reads either: a cell carrying the flag draws in the ordinary foreground colour, so if Mosh set the flag tomorrow the screen would not show it.

Close the consumer half. Cells carrying `unconfirmed` draw in `theme.predict` instead of their foreground colour, and lose it again when the flag clears — the flag is buffer state that gets rewritten when the Host acknowledges, so the renderer must not cache a colour decision across a redraw.

There is no producer. Mosh is deferred (ADR-0002) and nothing under SSH can set this flag. That is fine and it is the shape this project has used before: the latency sparkline shipped rendering a flat baseline from an empty array so the layout would not reflow when Mosh filled it in. This is the same move for the same reason. Drive the tests from the transport double, which can set the flag directly.

Do not add the design's `Dim unconfirmed input` settings toggle. A switch that cannot do anything until Mosh arrives is a control that claims a capability the app does not have, which is the fault ticket 10 of `design-landing` was written to remove. The toggle belongs to the Mosh work.

Do not fake the flag under SSH. ADR-0002 already rejected that: without an acknowledgement there is no moment to turn the grey text black, and guessing wrong is worse than not showing it.

**Blocked by:** nothing.

**Status:** done

- [x] Cells carrying `unconfirmed` render in `theme.predict` in both the paper and night themes
- [x] Clearing the flag returns the cell to its ordinary foreground colour on the next draw
- [x] Nothing under SSH sets the flag
- [x] No settings toggle is added
- [x] A test sets the flag through the transport double and asserts the rendered colour, and asserts it reverts when the flag clears

## Comments

The flag had to become part of `TextAttributesKey` rather than a lookup made after
it. The renderer coalesces runs of cells that share a key and caches the attributes
under it, so a key that ignored `unconfirmed` would hand a run its old colour after
the Host acknowledged and the flag cleared — the cached decision would outlive its
reason. Selection still wins over prediction: a highlighted run has to stay legible
against the selection fill whatever the Host has confirmed.

`TerminalCell.unconfirmed` was added alongside the existing `bold` accessor, so the
renderer reads the flag the same way it reads every other attribute.

The test drives real output through the transport double, then flags the snapshot
that came back — there is no producer to set it (ADR-0002), so this is what one
would do. It asserts on pixels: it renders the view into a bitmap and counts the
pixels that are exactly `theme.predict` and exactly the theme's foreground, in both
the paper and night themes, before the flag, under it, and after clearing it.
Counting rather than sampling one point keeps the test off the cell geometry, which
depends on the font the device happens to have. `TerminalView.snapshot` became
`private(set)` so the test can take what the transport produced and hand it back.

The design's "Show unconfirmed characters" row was already on the settings screen,
disabled and pinned on, and stays that way. No new toggle was added.
