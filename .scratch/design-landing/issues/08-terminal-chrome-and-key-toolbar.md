# 08 — Give the terminal a top bar and a key toolbar that take space instead of covering output

**What to build:** This is the ticket that carries the design's central claim, and the one with the most risk in it.

Today the terminal is full-screen with a Disconnect button floating on top of the first line of output, and there is no way to send Escape, Control or any other key a phone keyboard does not have — which means vim, tmux and most real terminal work are simply unreachable.

Replace the floating button with a single thin bar at the top: back, the Host and current path, connection status, an AI button, and a control for the Session grid. Add a key toolbar at the bottom carrying Escape, Tab, Control, Alt and the punctuation a shell needs most. Control and Alt latch when tapped and light up while held, so a chord can be composed with one finger. Every key is at least 44pt.

Nothing floats over terminal text. When the toolbar appears, or the keyboard, the terminal genuinely gives up height for it rather than being covered (ADR-0004 records why the input accessory view route was rejected).

That makes the visible row count change every time the keyboard appears or disappears, and each change becomes a resize message to the Host, which makes full-screen remote programs redraw. So debounce the resize before it reaches the Transport while continuing to resize the buffer immediately — the behaviour the architecture document already calls for but which is not implemented. Put the debounce in the one place both paths run through, since font changes in ticket 13 need it too.

Include the latency indicator in the top bar, built now and rendering a flat uncoloured baseline from an empty sample array. It never renders invented values — real data arrives with Mosh (ADR-0002).

**Blocked by:** 04 — the chrome and the terminal must be drawing from the shared palette before there is chrome to draw.

**Status:** ready-for-agent

- [x] The Disconnect button no longer overlaps terminal output; its function lives in the top bar
- [x] The top bar stays a single thin strip and shows the Host and current path
- [x] Escape, Tab, Control, Alt and common punctuation are available above the keyboard and produce the correct bytes
- [x] Control and Alt latch on tap, show a held state, and clear after the next key
- [x] Every key is at least 44pt
- [x] Showing the toolbar or the keyboard reduces the terminal's height; no output is ever covered
- [x] A burst of size changes results in one resize reaching the Transport, while the buffer reflects the final size immediately
- [x] The latency indicator renders a flat baseline and never shows a value it does not have
- [x] Escape and Control-C are demonstrably usable against a real shell

## Comments

Implemented in 7d4b321, 210509d, 787ce52, 897a3d3, 95640b4.

Top bar and toolbar are siblings of the terminal in a `VStack`, so the keyboard and the toolbar both take height from it. Resize debounces in `TerminalSession` while the buffer resizes immediately.

Both confirmed against the real host on 2026-08-09. Escape leaves vim's insert mode and gets `:q` accepted. For Control-C, `echo START2; sleep 600; echo NEVER2` was started, `ctrl` latched from the Keys page and `c` pressed: the shell printed `START2`, then `^C`, then a fresh prompt, and `NEVER2` never printed — the sleep was interrupted rather than allowed to finish.

Getting there took a round of repairs that live use exposed and the tests did not; they are in `8ae1cf8` and the parser fix that followed.
