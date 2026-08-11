# 09 — Teach the renderer to honour the unconfirmed flag

**What to build:** `TerminalCellFlags.unconfirmed` exists and is marked reserved. `TerminalTheme.predict` exists in both themes. Nothing reads either: a cell carrying the flag draws in the ordinary foreground colour, so if Mosh set the flag tomorrow the screen would not show it.

Close the consumer half. Cells carrying `unconfirmed` draw in `theme.predict` instead of their foreground colour, and lose it again when the flag clears — the flag is buffer state that gets rewritten when the Host acknowledges, so the renderer must not cache a colour decision across a redraw.

There is no producer. Mosh is deferred (ADR-0002) and nothing under SSH can set this flag. That is fine and it is the shape this project has used before: the latency sparkline shipped rendering a flat baseline from an empty array so the layout would not reflow when Mosh filled it in. This is the same move for the same reason. Drive the tests from the transport double, which can set the flag directly.

Do not add the design's `Dim unconfirmed input` settings toggle. A switch that cannot do anything until Mosh arrives is a control that claims a capability the app does not have, which is the fault ticket 10 of `design-landing` was written to remove. The toggle belongs to the Mosh work.

Do not fake the flag under SSH. ADR-0002 already rejected that: without an acknowledgement there is no moment to turn the grey text black, and guessing wrong is worse than not showing it.

**Blocked by:** nothing.

**Status:** todo

- [ ] Cells carrying `unconfirmed` render in `theme.predict` in both the paper and night themes
- [ ] Clearing the flag returns the cell to its ordinary foreground colour on the next draw
- [ ] Nothing under SSH sets the flag
- [ ] No settings toggle is added
- [ ] A test sets the flag through the transport double and asserts the rendered colour, and asserts it reverts when the flag clears
