# 05 — Store Runbooks, and reach them from the toolbar and their own tab

**What to build:** A phone keyboard makes shell history unusable, so a command the user runs weekly gets retyped every time. The design answers with Snippets — the design's examples are `Attach tmux`, `Tail api log`, `Disk usage`, `Top CPU`, `Who's on :8080` — reachable from their own tab and from the terminal toolbar without leaving the Session.

Store them as Runbooks: a name and an ordered list of steps. A Snippet is a Runbook with one step. Do not build two models — the difference between a snippet and a runbook is entirely in how it is run, and separate stores would make "promote this snippet to a three-step procedure" a migration instead of an append. Follow `ProfileStore`: a `UserDefaults` key holding JSON, published from a `@MainActor` observable object.

Runbooks are not tied to a Host. The design says "run in any session".

The Snippets tab lists them, creates, edits, reorders and deletes them.

In the terminal, they arrive as a fourth page on the key toolbar, alongside MOD, NAV and TMUX. The design's "swipe the toolbar to insert a snippet" is the paging gesture that toolbar already has — do not add a second gesture on top of it, it would fight the paging. When there are more snippets than fit, the last slot on the page opens the Snippets tab.

Tapping a snippet writes its single step into the terminal. Long-pressing opens the whole command in a text field to edit before running: there is no placeholder syntax, and the user edits the string itself. A template language would need a parser, a dynamic form and a syntax to learn, to save typing a handful of characters — and adding one later needs no change to the storage.

Running multi-step Runbooks is ticket 10. Here, a Runbook with more than one step is storable and listable but its run control is absent.

**Blocked by:** 03 (the Snippets tab).

**Status:** done

- [x] A Runbook is a name and an ordered list of steps, persisted as JSON in user defaults
- [x] Runbooks survive a relaunch and are available from any Session regardless of Host
- [x] The Snippets tab lists, creates, edits, reorders and deletes them
- [x] The key toolbar has a fourth page reached by the same paging gesture as the other three
- [x] Tapping a single-step entry writes it into the terminal
- [x] Long-pressing opens the full command for editing before it runs
- [x] The toolbar page's last slot opens the Snippets tab when entries overflow
- [x] A multi-step Runbook can be stored and listed without offering a run control
- [x] A test covers the store's round trip through user defaults, including a multi-step Runbook

## Comments

One model, as the ticket asks. `Runbook` is a name and `[String]` steps, and
`isSnippet` is `steps.count == 1` rather than a stored flag — adding a second step
to a snippet is what makes it a Runbook, so the editor's "Add step" button is the
whole promotion path. `RunbookStore` follows `ProfileStore`: `@MainActor`,
`@Published private(set)`, one JSON blob under `dev.imali.Muxi.runbooks`.

The Snippets tab is a `List`, not the `ScrollView` of cards every other screen
uses. Reordering is the one thing on this screen that nothing else in the app
does, and `.onMove`/`.onDelete`/`EditButton` only exist inside a `List`. The rows
keep the design's `DesignCard` with separators and row backgrounds hidden, so what
is lost is the grouped card's shared border rather than the row itself.

The screen draws two sections — Pinned and Runbooks — over one ordered array, so
`reorder(_:)` rewrites only the slots the moved entries occupied and leaves the
other section where it is. `testReorderingOneListLeavesTheOtherAlone` pins that.

The toolbar page holds four slots rather than the seven the other pages fit:
command names need several times the width of `esc`, so the row divides its own
width instead of using the per-page weight math. When there are more snippets than
slots, the last slot becomes "More" and opens the Snippets tab; with none saved it
reads "Snippets" and does the same. Leaving the terminal for a tab behind it works
the way the failure screen's "edit this profile" already does: the toolbar sets a
binding and dismisses, and the root honours it in the cover's `onDismiss`.

Tapping a snippet writes the step *without* a trailing Return — a mistaken tap
costs a line, not a command. Long-pressing opens the command in an alert's text
field, and its Run button is the one that appends `0x0d`.

Both command fields carry `.keyboardType(.asciiCapable)`. Without it the field
takes whatever keyboard the phone is set to, and a pinyin IME rewrote
`tmux attach || tmux new` into `汤姆逊啊他踏出||汤姆逊呢我`. The Name field keeps the
ordinary keyboard: a name is prose and may well be Chinese.

Multi-step rows draw the design's numbered block with no run control beside it, as
the ticket requires — running them is ticket 10, and a control that did nothing
would be worse than none.
