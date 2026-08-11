# 05 — Store Runbooks, and reach them from the toolbar and their own tab

**What to build:** A phone keyboard makes shell history unusable, so a command the user runs weekly gets retyped every time. The design answers with Snippets — the design's examples are `Attach tmux`, `Tail api log`, `Disk usage`, `Top CPU`, `Who's on :8080` — reachable from their own tab and from the terminal toolbar without leaving the Session.

Store them as Runbooks: a name and an ordered list of steps. A Snippet is a Runbook with one step. Do not build two models — the difference between a snippet and a runbook is entirely in how it is run, and separate stores would make "promote this snippet to a three-step procedure" a migration instead of an append. Follow `ProfileStore`: a `UserDefaults` key holding JSON, published from a `@MainActor` observable object.

Runbooks are not tied to a Host. The design says "run in any session".

The Snippets tab lists them, creates, edits, reorders and deletes them.

In the terminal, they arrive as a fourth page on the key toolbar, alongside MOD, NAV and TMUX. The design's "swipe the toolbar to insert a snippet" is the paging gesture that toolbar already has — do not add a second gesture on top of it, it would fight the paging. When there are more snippets than fit, the last slot on the page opens the Snippets tab.

Tapping a snippet writes its single step into the terminal. Long-pressing opens the whole command in a text field to edit before running: there is no placeholder syntax, and the user edits the string itself. A template language would need a parser, a dynamic form and a syntax to learn, to save typing a handful of characters — and adding one later needs no change to the storage.

Running multi-step Runbooks is ticket 10. Here, a Runbook with more than one step is storable and listable but its run control is absent.

**Blocked by:** 03 (the Snippets tab).

**Status:** todo

- [ ] A Runbook is a name and an ordered list of steps, persisted as JSON in user defaults
- [ ] Runbooks survive a relaunch and are available from any Session regardless of Host
- [ ] The Snippets tab lists, creates, edits, reorders and deletes them
- [ ] The key toolbar has a fourth page reached by the same paging gesture as the other three
- [ ] Tapping a single-step entry writes it into the terminal
- [ ] Long-pressing opens the full command for editing before it runs
- [ ] The toolbar page's last slot opens the Snippets tab when entries overflow
- [ ] A multi-step Runbook can be stored and listed without offering a run control
- [ ] A test covers the store's round trip through user defaults, including a multi-step Runbook
