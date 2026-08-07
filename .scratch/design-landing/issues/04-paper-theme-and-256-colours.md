# 04 — Render the terminal in the Paper day theme with the full colour palette

**What to build:** The app is currently locked to a dark scheme and the terminal draws from a hardcoded table of eight colours, while announcing a terminal type that promises 256. Remote programs whose output uses colours beyond the first eight are therefore rendered wrong, silently.

Move the palette out of the terminal view into a shared table with a day variant and a night variant, read by both the terminal drawing path and the app chrome, so the two halves of the screen cannot drift apart visually. Teach the parser the extended colour sequences so that a colour set by a remote program arrives at the screen intact. The app launches in the day theme.

Theme *switching* is not part of this ticket — that arrives with settings in ticket 12. This ticket is about the colours being right and coming from one place.

**Blocked by:** 01 — the cell's colour fields must be wide enough to hold the value before there is any point parsing or rendering it.

**Status:** ready-for-agent

- [x] The terminal and the app chrome draw from one shared palette with day and night variants defined
- [x] The app launches in the day theme and the forced dark scheme is gone
- [x] A remote program setting a colour beyond the original eight renders in that colour
- [x] Both a foreground and a background colour set by a remote program render correctly
- [x] The view's colour and text attribute caches are cleared when the palette changes, so no stale colour survives a switch
- [x] A test covers an extended colour sequence arriving at the buffer with the right value

## Comments

Implemented in 7d4b321, 210509d, 787ce52, 897a3d3, 95640b4.

`TerminalTheme` carries day and night, each with the full 256 — sixteen theme colours then the xterm cube and greys. Setting a theme drops the view's colour and attribute caches.
