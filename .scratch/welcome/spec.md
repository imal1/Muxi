# A front door above the tab bar

Status: done — 01–06 all closed

## Problem Statement

The design file's 2026-08-25 revision has two batches in it. The first batch changed nothing: it moved the three-pill tab bar, the separate search pill, settings leaving the bar, and the native search sheet *into* the design, catching the drawing up with what `RootTabView` already does. Nothing to build there.

The second batch is new. It adds a fourteenth screen, `welcome` — the app's front door — and moves settings into it. The reasoning, the alternatives that were rejected, and the consequences are in `docs/adr/0007-a-front-door-above-the-tab-bar.md`. Read it before starting a ticket here.

The short version: settings is a whole-app preference sharing a header with `+`, a this-page action, and the Snippets and Files tabs cannot reach it at all. Rather than a fourth button, the design adds the layer that all three lists sit inside, and puts settings there.

## Solution

`WelcomeView` covers `RootTabView` as a `ZStack` sibling in `RootView`, the same shape `LockScreenView` already uses. Going in is a tap on a card; coming back is an overscroll on any of the three lists, read through `onScrollGeometryChange` and `onScrollPhaseChange` so the scroll view keeps owning the drag, firing on release at −80pt, with a row of text at the top of each list that changes wording once the threshold is crossed. A cold start lands on whichever layer `SettingsKey.launch` names, defaulting to the front door.

Tickets are ordered so each one builds on its own: the setting and the layer first, then the screen's content, then the three lists, then the removal of what the front door replaces.

## Decisions taken before the tickets were written

- **Settings' bottom-right control keeps its intermediate layer.** The `⋯` button expands to reveal its actions rather than being a bare gear. Since one destination behind two taps is not worth a layer, the layer carries two: settings, and creating a host — which the front door otherwise has no way to reach, `+` being in the Sessions header.
- **The gesture is real, not just the row.** The row alone was the cheaper option and was rejected.
- **The status line loses its third figure.** "1 waiting on you" has no source in the app; see ADR-0007's consequences. Live sessions and host count both come from stores that already exist.
- **Nothing here enters `CONTEXT.md`.** A screen is not a domain concept.
- **`资源目录.md`'s welcome paragraph is stale** — it describes a settings *row*, a recent-session card, three quick actions and an "Enter sessions ↑" button, none of which are in the markup. Ticket 06 rewrites it to match what was built.

## What is not in scope

The third status figure, and the domain question underneath it. A back button in the corner of a list — rejected in ADR-0007. Any change to the tab bar, the search pill or the search sheet; batch one of the design revision describes what already ships.

## Verification

The agent environment has no Swift toolchain. **Every ticket needs a human to build in Xcode and look at the screen before the next one starts**, and the gesture in particular cannot be judged from the source: −80pt is a starting number, and whether it feels tight or loose is a device question.

## Source of truth

`docs/design/project/Muxi 终端.dc.html` — the `welcome` screen's markup under `isWelcome`, its design note under `notes.welcome`, the pull-back row (`t.pullWelcome`) at the top of the home, snips and files screens, and the launch segmented control in the settings screen.

Where that file's prose disagrees with its own markup, the markup wins for this feature: the note describes a bare floating gear, the markup has the `⋯` layer, and the `⋯` layer is what was decided.
