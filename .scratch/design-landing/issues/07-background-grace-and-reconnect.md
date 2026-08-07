# 07 — Survive a brief trip to another app, and reconnect deliberately after a long one

**What to build:** Leaving the app currently costs the user their Session. Take the roughly thirty seconds of background time the platform allows, so that stepping away to copy a command from elsewhere and coming straight back leaves everything untouched.

Past that window the platform stops scheduling the app and reclaims the connections; this is not avoidable and we are not going to try (ADR-0001 records the routes considered and why each was rejected). So when it happens, move affected Sessions to a disconnected state while keeping their last screen visible in grey — the user should not lose sight of what they were doing.

On returning to the foreground, reconnect only the Session being displayed. The others stay disconnected until tapped. Reconnecting all of them at once would fire simultaneous handshakes and stack up authentication prompts for Sessions the user cannot even see.

**Blocked by:** 02 (this behaviour is only testable through an injected Transport), 06 (there must be several Sessions for the policy to be meaningful).

**Status:** ready-for-agent

- [x] Leaving the app and returning within the grace window leaves Sessions connected and untouched
- [x] Exceeding the grace window moves Sessions to a disconnected state
- [x] A disconnected Session keeps its last screen visible, greyed, rather than clearing
- [x] Returning to the foreground reconnects only the Session on screen
- [x] Other disconnected Sessions reconnect when tapped, not before
- [x] Home screen cards and grid tiles show which Sessions are disconnected
- [x] Tests cover the grace expiry and the reconnect policy using the Transport double, with no waiting on real time

## Comments

Implemented in 7d4b321, 210509d, 787ce52, 897a3d3, 95640b4.

The grace window is bought with `beginBackgroundTask`; on return the elapsed time decides, because the timer may never have run. Tests drive it with an injected window rather than waiting.
