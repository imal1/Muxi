# 06 — Correct the design index

**What to build:** No code. `docs/design/project/资源目录.md`'s welcome paragraph describes a screen that does not exist in the design file's own markup.

**Blocked by:** 03, 04.

**Status:** done

The paragraph lists a recent-session card with three lines of mini terminal, three quick-action buttons, a recent-hosts section, a **settings row** reading "language · appearance · font · keys · launch", and a bottom "Enter sessions ↑" button. The markup under `isWelcome` has none of that: a wordmark, a greeting, a status line, one full-width Sessions card, two equal cards, and a floating `⋯`. The paragraph is an earlier iteration that was not updated when the markup changed.

Rewrite it to describe what was actually built — which by the time this ticket runs is what shipped, not what the markup says either, since tickets 02 and 03 changed the status line and the `⋯` layer's contents. Note the three-versus-two status figures explicitly, with a pointer to ADR-0007, so the next reader does not file the missing figure as a bug.

Leave the zeroed depth tokens alone. That is the design file disagreeing with itself in the way the handoff document's §3.1 already covers, and the user's position on it stands: the design can be wrong there.

- [x] The welcome paragraph matches what shipped
- [x] The missing third status figure is called out, pointing at ADR-0007
- [x] The depth tokens are untouched
