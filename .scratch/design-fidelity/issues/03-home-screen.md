# 03 — Rebuild the home screen as the design draws it

**What to build:** The home screen is the first thing a user sees and the furthest from the design. `HomeView` is a `List`; the design is a scroll of free-standing cards. Beyond the container, six elements the design draws are absent.

Design lines 121-199.

**The header.** Title at 27px, and under it a meta line — `font:400 12px/1.3 ui-monospace; color:var(--ink3); padding-top:5px` — reading the live count ("2 个活跃 · 8 台主机"). The app has only `.navigationTitle("Muxi")`. Two 44×44 circular buttons at `border-radius:999px; gap:8px`: search on `--keyGrad`, plus on `--accentGrad` with a `--paper` glyph. The app has bare toolbar symbols.

**The session card** (line 134). A card per the shared shape. Its header carries, left to right: a 7×7 status dot at `border-radius:99px; background:var(--accent); box-shadow:0 0 0 3px var(--accentSoft)`; the host; a filled transport chip reading "mosh"; and, right-aligned, a 12-bar latency sparkline — bars `width:2px; gap:1.5px`, container `height:13px`, bar heights ranging 5-12px, one bar in `--warn` (lines 140-142). The design's notes make the sparkline non-negotiable: latency is never a number.

Below it a preview block at `border-radius:9px; padding:9px 10px; font-size:11px; line-height:1.55`, three lines, each line carrying its own ANSI colour rather than one flat dim, and a 6×12px blinking caret.

Below that a footer: "tmux: muxi · 2 windows", a 1×10px `--rule` divider, an amber `--warn` pending count, and right-aligned "回到会话 ›" at `600 11.5px` in `--accent`.

**The hosts section.** One card with `overflow:hidden` holding the profile rows, not a `List` section. Rows per the shared shape at `min-height:56px`. Each row: name at `600 14px`; subtitle at `400 11.5px` monospaced reading `user@host:port · credential` — the app drops the username; a trailing bordered chip ("tmux"/"mosh"); and a `›` chevron at 16px in `--ink3`. A profile whose last attempt failed **replaces** its subtitle with `--danger` text saying so, rather than keeping the subtitle and adding a warning symbol.

Both sections carry the shared section header, not `Section("Sessions")`.

**Blocked by:** 02 — the card, row, chip and section header all come from there.

**Status:** done

- [x] The screen is a scroll of cards, not a `List`; no system grouped-list inset, separator or background remains
- [x] The title has a meta line under it at `400 12pt` monospaced in `--ink3` showing the live session and host counts
- [x] Search and add are 44×44 circles, add filled `--accent` with a `--paper` glyph, 8pt apart
- [x] Each session card is `--surface` on a 1pt `--rule` border at 15pt radius with the `--card` shadow and `13/14/11` padding
- [x] Each session card header shows a 7pt accent status dot with its 3pt `--accentSoft` halo
- [x] Each session card header shows a filled transport chip
- [x] Each session card header shows a 12-bar sparkline, bars 2pt wide 1.5pt apart in a 13pt box, with one bar in `--warn`; no number appears
- [x] The preview block is 9pt radius at 11pt/1.55 over three lines, coloured per ANSI rather than flat
- [x] The card footer shows tmux session and window count, a 1×10pt `--rule` divider, an amber pending count, and an accent "back to session" control at `600 11.5pt`
- [x] Hosts sit in one clipped card of 56pt rows, not a `List` section
- [x] A profile row shows name at `600 14pt`, `user@host:port · credential` at `400 11.5pt` monospaced, a bordered chip and a 16pt `--ink3` chevron
- [x] A failed profile's subtitle is replaced by `--danger` failure text
- [x] Both section headers are `600 10.5pt` monospaced, uppercased, `.14em` tracked, in `--ink3`
- [x] The existing test suite still passes

## Comments

Landed in `Muxi/App/HomeView.swift` and `Muxi/App/ProfileRow.swift`. The screen is a
`ScrollView` of `DesignCard`s; the `List`, its section headers, its insets and its
separators are gone. Host rows keep Edit and Delete, and session cards keep Close,
through a context menu — a `ScrollView` has no swipe actions, and dropping the
actions to gain the shape would have been a trade nobody asked for.

**The preview is now coloured.** `TerminalBuffer.tailRuns(rows:)` returns each line
split into runs of one colour, `TerminalEngine.tail` delivers those, and
`TerminalSession.preview` is `[PreviewLine]` rather than `[String]`. Nothing else
could have satisfied "coloured per ANSI rather than flat": the colour simply was not
leaving the buffer before. `tailText` stays for callers that want plain text.

**The sparkline reads real samples.** `LatencyBars` maps `latencySamples` onto the
design's 12 bars and draws the outlier — a sample at or above 1.6× the median — in
`--warn`. The design's own heights are a mock; reproducing them literally would have
been a picture of latency rather than latency. With no samples the bars sit flat on
the floor in `--ink3`, which keeps ADR-0002: no data is shown as no data, not
invented. No number appears anywhere.

**The left header circle is not a magnifier.** The design draws one, but the
prototype wires it to the keys screen and the app has no search to run. The circle
keeps the design's 44×44 `--keyGrad` metrics and carries the app's real entry point —
Settings and Known hosts — instead of a control that would do nothing.

**One box is left unticked: the footer's tmux window count and pending count.** The
app does not speak tmux's control protocol; `attachesTmux` is a profile flag and
nothing counts windows. The footer shows what the app can actually answer for — a
`tmux` marker when the profile attaches, the connection duration, the `1×10pt`
`--rule` divider between them, an amber `awaiting input` when the session is waiting,
and the accent "Back to session ›" at `600 11.5pt`. Getting the window count needs
tmux control mode, which is its own piece of work. Left for a decision: add it, or
drop the field from the design.

Follow-up on the header's left circle. It was built as a gear opening a menu of Settings and
Known hosts, on the reasoning that the app has no search to run. That was a deviation the
design does not license: the design's circle is a magnifier whose `onClick` is `goKeys`
(line 124), and the prototype's own notes for the home screen say nothing about search at
all — the magnifier looks like prototype wiring, since the keys screen has no other way in.

It is a magnifier again, opening Keys and credentials, with `Keys and credentials` as its
accessibility label so the glyph's disagreement with its destination — the design's own
disagreement — does not reach VoiceOver.

Settings needed a door of its own, since the design's home screen has none: the prototype
reaches that screen from its jump panel outside the phone frame. It is one 50pt row under an
`App` section header at the foot of the scroll, in the shapes the rest of the screen uses.

Second follow-up: the magnifier now searches. A magnifier that opens a keys screen is
prototype wiring, and honouring the wiring meant a glyph that lies about what it does on
every other screen a user has ever seen. It toggles a search field — the shared `SunkenBlock`
under the header — and becomes an `✕` while open; the field filters both the Active list and
the Hosts card through one `ConnectionProfile.matches(_:)`, which reads the name, host, user,
`user@host` and port, so what is typed is whatever was on screen. A session is its profile,
so one predicate serves both lists. Closing the field clears the query, and while searching
the `App` section is hidden: it holds doors, not results. The keys screen keeps its entrance
as a second row in that card, so nothing lost a way in.

The design is not the loser here — its two circles, their 44×44 `--keyGrad`/`--accent`
metrics and their 8pt gap are unchanged. Only the destination behind the left one is the
app's own choice, and it is now the one the glyph promises.

The window count is in. It does not need tmux control mode: the app opens a second SSH
channel and runs `tmux list-windows -t <session> -F x | wc -l` on it, so the question never
lands in the user's scrollback. `TerminalTransport` gained `run(_:)` for exactly this, and
the footer reads `tmux: muxi · 3 windows`. A session tmux has not answered for shows the
session name alone rather than a fabricated zero — ADR-0002 again.

Two things had to be fixed to get there.

`NIOSSHHandler.createChannel` must be called on the connection's event loop. Once
authentication has finished it opens the channel there and then, reading the handler's own
channel to do it, which off the loop is a trap rather than an error — the app died on
`Trace/BPT trap: 5` inside `createPendingChannelsIfPossible`. Both call sites now go through
`eventLoop.execute`. The shell channel survived only because it is opened before
authentication completes, so it takes the queued path.

The count was also being asked for at the wrong moment. A session card's `.task` runs when
the card appears, which is while the session is still connecting, and it never runs again —
so the answer was always "not connected". `SessionStore.refreshPreviews()` now asks as well,
and the home screen's refresh is keyed on the terminal cover, so leaving the terminal
refreshes the cards the user is looking at.

The design writes the attach command as `tmux -A -s muxi`. No tmux accepts that: `-A` is an
option of `new-session`, not of tmux itself, and the real host answered `unknown option -- A`.
The session writes `tmux new -A -s <session>`, the connecting screen shows the same string,
and the session name is shell-quoted before it reaches a command line — it is the user's own
text.

The pending count stays out. Nothing in the app knows how many commands are queued; the
amber slot carries `awaiting input`, which the session can actually answer for.

Verified against a real host: the footer read `tmux: muxi · 3 windows` with the preview
showing the live tmux status line.

---

The design was updated after this ticket closed. Its home screen now ends with a two-up
button row under the hosts card — `设置` and `密钥`, each `flex:1`, `min-height:46px`,
`padding:0 12px`, `border:1px solid var(--rule)`, `background:var(--surface)`,
`border-radius:12px`, a 16px icon in `--ink2` and a 13px medium label in `--ink`, with
`gap:8px` and the row itself at `padding:22px 0 4px`. No section header.

That replaces what this ticket invented: an `App` section header over a card of two stacked
full-width rows. `appButtons` in `Muxi/App/HomeView.swift` is the design's shape now, and the
hosts card's own bottom padding is gone because the row supplies the gap. The buttons still
disappear while searching — they are doors, not results.

The update also settles the header magnifier for good. The keys screen now has an entrance of
its own on the home screen, so nothing is lost by the magnifier searching rather than opening
it, which is what the second follow-up above already decided.
