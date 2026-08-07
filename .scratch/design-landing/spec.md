# Landing the Muxi interface design

Status: ready-for-agent

## Problem Statement

Muxi's terminal engine is capable — dirty-row rendering, a parser on its own queue, an input path that never waits for drawing — but almost none of that reaches the user, because the app is only two screens.

The first is a dark SwiftUI form with four fields. There is no list of Hosts, so every connection is retyped from scratch. There is no list of Sessions, so there is no way to return to work already in progress. There is no choice of Transport, no tmux option, and no day theme.

The second is a full-screen terminal with a Disconnect button floating on top of the first line of output. On a phone this terminal cannot do real work: there is no Escape key, no Control key, no arrow keys and no tmux prefix, so vim, tmux and anything else built for a keyboard are unreachable. Font and size are fixed at compile time, so a user who cannot read 14pt has no recourse and a user who wants more columns cannot get them.

Separately, the app accepts any Host key without verification and then sends the user's password over that unverified connection.

## Solution

Land the interface design across ten screens, on top of the engine that already exists, and do the enabling core work that the design depends on.

The user gets a home screen organised around Sessions rather than Hosts, because returning to a live shell matters more than dialling a cold machine. Live Sessions appear as cards showing the tail of their own output, so the user recognises where they are going before they tap. Saved Profiles sit below in a list.

The terminal screen gets a single 38pt bar at the top — back, Host and path, status, AI, session grid — and a three-page key toolbar at the bottom carrying modifiers, navigation keys and tmux prefix chords. Nothing floats over terminal text: when the toolbar or the AI drawer appears, the terminal gives up height for it.

Establishing a Session shows its Stages settling one at a time instead of an indeterminate spinner. Failures land on a screen that offers the next action rather than an OK button.

Settings expose the terminal font, size, colour scheme, scrollback depth and keyboard behaviour, in a day-first "Paper" theme with a night variant.

Underneath: the terminal cell shrinks so several Sessions can stay resident at once, the Transport becomes injectable so Session behaviour is testable without a network, resize messages get debounced, and Host keys get verified on first use and pinned thereafter.

## User Stories

### Returning to work

1. As a user, I want the home screen to list my live Sessions first, so that returning to work in progress takes one tap rather than a reconnect.
2. As a user, I want each live Session card to show the last few lines of its own output, so that I can tell Sessions apart by recognising the screen rather than by reading a title.
3. As a user, I want each Session card to show which Transport it is using, so that I know whether it will survive a network change.
4. As a user, I want each Session card to show how long it has been connected, so that I can judge whether it is still worth returning to.
5. As a user, I want a Session that has been disconnected to keep its last screen visible in grey, so that I do not lose sight of what I was doing.
6. As a user, I want to tap a disconnected Session to reconnect it, so that recovery is deliberate rather than something that happens behind my back.
7. As a user, I want the Session I was last looking at to reconnect by itself when I return to the app, so that a brief trip to another app does not cost me a manual step.
8. As a user, I want Sessions other than the one I am looking at to wait for me to ask before reconnecting, so that unlocking my phone does not trigger several authentication prompts at once.
9. As a user, I want a short trip to another app to leave my Session untouched, so that copying a command from elsewhere does not kill my shell.
10. As a user, I want to see all my Sessions as a grid pulled down from the top of the terminal, so that I can switch without going back to the home screen.
11. As a user, I want each grid tile to show a miniature of that Session's output, so that switching is a matter of recognition rather than reading.
12. As a user, I want a Session waiting on my input to be marked in the grid, so that I learn about it without being interrupted by a notification.
13. As a user, I want to start a new Session from the grid, so that opening a second shell does not mean leaving what I am doing.

### Hosts, Profiles and credentials

14. As a user, I want my Hosts saved as Profiles, so that I never retype an address, port and username.
15. As a user, I want to see each Profile's address, port and credential at a glance in the list, so that I can pick the right machine among several similar ones.
16. As a user, I want a Profile that failed last time to say so in the list, so that I am not surprised twice by the same problem.
17. As a user, I want to create a Profile on one screen without navigating into sub-pages, so that adding a machine is quick.
18. As a user, I want to choose the Transport per Profile, so that the choice is a property of the machine rather than a mode I have to remember to switch on.
19. As a user, I want to set environment variables on a Profile, so that the remote shell starts with the locale and terminal type I expect.
20. As a user, I want to have tmux attached automatically when a Session starts, so that I stop typing the same attach command every time.
21. As a user, I want the app to remember a Host's key the first time I connect and to refuse loudly if it ever changes, so that I am protected from someone answering in that machine's place.
22. As a user, I want to see the fingerprints of the Hosts I have trusted, so that I can check them against what the machine itself reports.
23. As a user, I want the app to only offer credential types it can actually use, so that I do not configure something that silently does not work.

### Establishing a Session

24. As a user, I want to see the Stages of connecting settle one by one, so that a slow connection tells me where it is stuck instead of spinning.
25. As a user, I want a failed authentication to explain what the Host refused and what it will accept, so that I can fix it rather than guess.
26. As a user, I want a failure screen to offer the next action directly, so that recovering does not mean navigating back and finding the right field myself.
27. As a user, I want the raw log of a failure available but folded away, so that it is there when I need it and not in my way when I do not.
28. As a user, I want a Host that refuses to give me a terminal to say so, so that I never sit in front of a blank screen that claims to be connected.
29. As a user, I want to cancel a connection in progress, so that a hanging address does not trap me on one screen.

### Working in the terminal

30. As a user, I want Escape, Tab, Control, Alt and the common punctuation keys available above the keyboard, so that shell and editor work is possible at all on a phone.
31. As a user, I want arrow keys, Home, End and Page keys on their own toolbar page, so that moving around a file does not require a hardware keyboard.
32. As a user, I want the tmux prefix and its common follow-up keys on a toolbar page, so that managing windows and panes does not need a chord I cannot type.
33. As a user, I want Control and Alt to latch when tapped and light up while held, so that I can compose a chord with one finger.
34. As a user, I want every key to be at least 44pt, so that I hit the one I aimed at.
35. As a user, I want the toolbar to take space from the terminal rather than cover it, so that no output is ever hidden behind a button.
36. As a user, I want the AI drawer to push the terminal up rather than overlay it, so that I can still read what I am asking about.
37. As a user, I want the terminal top bar to stay a single thin strip, so that the screen is given over to output.
38. As a user, I want to see which Host and path I am in without leaving the terminal, so that I do not run a command on the wrong machine.
39. As a user, I want to scroll back through history with a drag, so that I can read output that has passed.
40. As a user, I want to select and copy text by long press, so that I can take output elsewhere.
41. As a user, I want to paste into the terminal, so that I can bring text in from elsewhere.
42. As a user, I want mouse-aware remote applications to receive my touches, so that TUI programs work as designed.

### Reading the terminal

43. As a user, I want to choose between several monospace fonts with a live sample, so that I can pick one whose characters I can tell apart.
44. As a user, I want the sample to show the characters that are easy to confuse, coloured prompt text and full-width Chinese, so that the choice is made on the things that actually matter.
45. As a user, I want to change the terminal font size, so that I can trade columns against legibility.
46. As a user, I want a live preview that reflows as I change size, so that I know how many columns I will get before committing.
47. As a user, I want a light theme, so that the app is readable outdoors and does not force a dark screen on me in daylight.
48. As a user, I want a dark theme, so that the app is comfortable at night.
49. As a user, I want the theme to follow the system setting, so that I do not switch it by hand twice a day.
50. As a user, I want the app chrome and the terminal to share one palette, so that the screen does not look like two apps stitched together.
51. As a user, I want colours from remote programs rendered faithfully, so that build output, diffs and prompts read the way they were meant to.
52. As a user, I want to set how many lines of scrollback are kept, so that I can trade memory against history.

### Assistance

53. As a user, I want to open a drawer that types into my shell for me, so that I can hand a request to a command-line AI tool without leaving the terminal.
54. As a user, I want the AI tool's output to appear in the terminal as normal, so that nothing is hidden from me or reinterpreted.
55. As a user, I want a few starter prompts in the drawer, so that common requests do not have to be typed out.
56. As a user, I want to dismiss the drawer and get the height back, so that it is not in the way when I am not using it.

### Settings

57. As a user, I want settings grouped by appearance, terminal, keyboard and AI, so that I can find a setting by guessing where it lives.
58. As a user, I want Option to act as Meta, so that editors that expect a Meta key work.
59. As a user, I want to turn sticky modifiers off, so that I can have the behaviour I prefer.

## Implementation Decisions

The four ADRs written during the design review govern this work: session boundary and liveness, Mosh wrapping SSH, Stages being reported rather than declared, and the toolbar occupying layout. Read them before starting; the decisions below assume them.

### Terminal cell

`TerminalCell` shrinks from its current layout — a `Character`, two colour enums carrying `Int` payloads, and a `Bool` — to eight bytes: a `UInt32` Unicode scalar, and three `UInt8` fields for foreground, background and flags. This is a prerequisite for keeping several Sessions resident, not an optimisation, and it is mostly deletion: the parser already decodes scalars incrementally and currently converts them to `Character`, which is a heap allocation on combining sequences happening on the engine queue.

Widening the colour fields to a byte each accommodates the 256 colours the app already advertises through its terminal type. The flags byte carries bold now, and reserves bits for dim and for Unconfirmed text when Mosh arrives.

### Palette and theming

The terminal palette moves out of the terminal view into a shared theme type, holding a day and a night variant. Both the terminal drawing path and the SwiftUI chrome read from it, so the two halves of the screen cannot drift apart. The colour caches inside the terminal view are keyed on attributes that do not include the theme, so they must be cleared on any theme change.

Theme selection is day, night, or follow-system.

### Transport

`TransportEvent` gains a `stage(String)` case. Each Transport yields one as a Stage completes; the UI appends. There is no up-front declaration of how many Stages there will be — see ADR-0003. Under SSH there are three: TCP established, authentication complete, shell open.

The shell request must be sent expecting a reply and the reply awaited before the Transport reports itself connected. This is both the third Stage and the fix for an existing defect, tracked separately.

Host key verification replaces the current accept-everything delegate: record the fingerprint on first connection to a Host, compare on every subsequent connection, and fail with a distinct error if it differs. A separately tracked issue covers this; the Profile editor must not offer credential types the Transport cannot use until they exist.

### Session and Sessions

`TerminalSession` currently constructs its Transport internally. The Transport becomes injectable. This is the one new test seam in this work and it is what makes Session behaviour verifiable without a network.

A new owner type holds the set of Sessions and is what the home screen and grid render from. Sessions are created from Profiles and remain live while the app runs.

Resize is debounced inside `TerminalSession` before reaching the Transport, while the buffer continues to resize immediately — the behaviour the architecture document already calls for but which is not implemented. Both paths that change cell metrics benefit: the keyboard appearing and disappearing, and font or size changes from settings.

On entering the background, take the ~30 second grace period the platform allows and then move affected Sessions to a disconnected state, retaining their last screen. On returning to the foreground, reconnect only the Session being displayed.

### Terminal view

Font family and size become settable properties rather than compile-time constants. Setting either clears the text attribute cache and recomputes cell metrics; the existing metrics-to-columns-and-rows path then propagates the change through to the Transport on its own.

The Disconnect button is removed from on top of the terminal; its function moves into the top bar.

The latency sparkline is chrome, not terminal drawing. It is built now and renders a flat uncoloured baseline from an empty sample array. It never renders synthetic values — see ADR-0002.

### Layout and input

The terminal screen is laid out so the terminal and the toolbar are siblings and the terminal loses height when the toolbar or drawer appears, rather than using an input accessory view — see ADR-0004. Keyboard frame changes drive the layout.

Soft keys reuse the existing input encoder's key-to-bytes function; no second encoding path is written. Sticky modifier state lives in the toolbar and is resolved to bytes at the moment a key is tapped.

Settings are stored with the platform's user defaults wrapper and delivered to the terminal view through the existing representable update path. No settings model object is introduced.

### Assistance

Only the bottom drawer is built. It encodes typed text and writes it through the same input path any key uses; the remote tool's output returns to the terminal untouched. Nothing parses the byte stream.

## Testing Decisions

A good test here asserts on what leaves a module, not on how it got there. For the core that means driving bytes in and asserting on the resulting snapshot; for the Session layer it means performing an action and asserting on what the Transport received or what state the Session reports. Tests that assert a particular private method ran, or that restate a constant table, are worse than no test — they fail on refactors that broke nothing.

These tests run under XCTest. The toolchain is in place — Xcode 27.0 beta, Swift 6.4, iPhoneOS 27.0 SDK — so the `swiftc` harness used previously, a workaround for a machine without Xcode, is not carried forward. Maintaining a second way to run the suite costs more than it returns.

Both targets pin `SWIFT_VERSION: "5.0"`, so the Swift 6 compiler builds in Swift 5 language mode and strict concurrency checking is off. Keep it that way for this work. Several types here sit deliberately outside what the checker can verify — the engine is `@unchecked Sendable`, the SSH transport yields into an async stream from NIO event loop threads, and the Session is main-actor-isolated while what it owns is not. Making the Transport injectable and adding an owner for the set of Sessions increases the number of cross-domain references, so a concurrency migration attempted at the same time would produce failures nobody can attribute to either change. Migrate separately, afterwards.

### Existing seam: terminal core

Tested by constructing a buffer or parser directly and asserting on the snapshot, following the three existing test files. The helpers that render a snapshot row to a string are the prior art to extend.

The cell shrink is verified by the existing tests continuing to pass — they are the regression net, since the change must be behaviour-preserving. Add one assertion pinning the cell's memory stride, so that a future field addition that quietly triples per-Session memory fails loudly instead of silently.

New core coverage: colours beyond the original eight surviving a round trip through the buffer, and the flags byte preserving bold independently of colour.

### New seam: injected Transport

A test double implementing the Transport protocol, recording what it was asked to do and emitting events on demand. Through it:

- Stages emitted by a Transport are forwarded in order and the Session reports connected only after the last one.
- A rapid burst of size changes results in one resize reaching the Transport, while the buffer reflects the final size immediately.
- A Session moved to the background and left past the grace period reports disconnected and retains its last screen.
- Returning to the foreground reconnects the displayed Session and leaves the others disconnected.
- A Transport failing during establishment surfaces as a failure rather than a connected Session.

### Not tested

The terminal view's drawing, the SwiftUI screens, keyboard-driven layout, font rendering and the palette tables. These are verified by eye. A palette test would restate the table it is testing; a layout test would be more fragile than the layout.

## Out of Scope

- **Mosh.** Deferred with everything that depends on it: Unconfirmed text and its grey rendering, the settings toggle that controls it, and real data behind the latency sparkline. See ADR-0002.
- **Keeping Sessions alive while the app is suspended.** Not achievable for this kind of app; see ADR-0001 for the routes considered and rejected.
- **Keychain storage and private key or agent authentication.** Host key verification is in scope; credential storage is a separate, larger piece of work.
- **tmux windows as entries in the Session list.** Switching happens through the tmux prefix keys in the toolbar. See ADR-0001.
- **The AI split view and structured inline cards.** Only the bottom drawer is built. Parsing a remote tool's output into cards is a heuristic that breaks whenever that tool changes its output.
- **Making tmux auto-attach a Stage.** It is the first command written into the shell; its output belongs in the terminal. See ADR-0003.
- **A Unicode width table**, combining mark and emoji sequence handling. The flags byte reserves room; the work is separate.
- **OSC 8 hyperlinks, DCS passthrough, mouse protocols beyond SGR, and a Metal renderer.** All remain on the existing roadmap.
- **Richer selection handles.** Long-press selection stays as it is.

## Further Notes

The cell's memory stride has been measured at 48 bytes on Xcode 27.0 beta, Swift 6.4, arm64 — about 29 MB per Session for a 5000-row, 120-column scrollback, with a second full copy held for the foreground Session. The eight-byte target brings that under 5 MB. Measure again after the shrink rather than assuming the layout came out as intended; a field ordering that leaves padding would quietly cost more than expected, which is what the stride assertion in the test suite is there to catch.

One assumption remains unverified: the platform's app push provider entitlement is believed to be restricted to managed deployments. Nothing in this spec depends on it, but ADR-0001 cites it as a rejected route.

Suggested order. The core work comes first because everything else sits on it: shrink the cell, then make the Transport injectable and add the Stage event, then debounce resize. Host key verification can land at any point and should land early, since it is a security fix rather than a feature. Then the shared palette, since both the terminal and the chrome need it. Then screens, starting with the terminal screen and its toolbar — it is the one that carries the design's central claim that nothing covers output, and it is the screen with the most risk in it.

Two defects found during the review are tracked separately and are not features of this work, though the first is entangled with the third Stage: the shell request sent without expecting a reply, and Host keys accepted unconditionally.
