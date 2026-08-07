# 06 — Keep several Sessions live and switch between them

**What to build:** The user can only have one Session at a time and cannot get back to work already in progress. Introduce an owner for the set of Sessions and let several stay live at once, for as long as the app is running.

The home screen gains an active section above the Profile list, one card per live Session, each showing the tail of that Session's own output — the real last few lines, so the user recognises where they are going rather than reading a title. Cards show the Transport in use and how long the Session has been connected.

Pulling down from the top of the terminal reveals a grid of every Session as tiles with miniature output previews, plus a tile for starting a new one. Tapping a tile switches to it.

A tmux window is not a Session and does not appear here — switching between tmux windows happens through the prefix keys in the toolbar (see ADR-0001).

**Blocked by:** 01 (per-Session memory must be small enough for several to be resident), 02 (Session behaviour needs to be testable without a network), 05 (Sessions are started from Profiles).

**Status:** ready-for-agent

- [x] Several Sessions stay live at once and each keeps its own buffer and scrollback
- [x] The home screen shows a card per live Session with the real tail of that Session's output
- [x] Cards show the Transport in use and connection duration
- [x] Pulling down from the terminal reveals a grid of all Sessions with miniature previews
- [x] Switching between Sessions preserves each one's scroll position and screen contents
- [x] A new Session can be started from the grid
- [x] Closing a Session releases its buffer

## Comments

Implemented in 7d4b321, 210509d, 787ce52, 897a3d3, 95640b4.

`SessionStore` owns the sessions; previews are the real tail of each buffer, read without disturbing the dirty set.
