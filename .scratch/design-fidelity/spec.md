# Landing the visual design the interface was built from

Status: ready-for-agent

## Problem Statement

The design-landing effort built every screen the design calls for and every behaviour: vim and tmux work, keys reach the host, profiles persist, host keys are verified. All ninety-eight acceptance boxes across its fifteen tickets are ticked.

None of those boxes was visual. They asked whether Control-C interrupts a sleep, not whether the key that sends it is the right size, colour or shape. So the app does what the design describes and looks almost nothing like it.

A fidelity audit of the built screens against `docs/design/project/Muxi 终端.dc.html` found the gap is not a scatter of small misses. It is three systematic ones:

**The palette is wrong at the root.** The accent is `#3369C7`, a blue; the design's is `#3E7A55`, a green. Every button, cursor, chevron, selected segment and tint in the app inherits that one value, so every screen is the wrong colour family. The night theme is a cold blue-black (`#090A0C` on `#DBE3E6`) where the design specifies warm carbon (`#141310` on `#EDE8DC`).

**Half the palette does not exist.** `--warn`, `--predict`, `--sel`, `--sunken`, `--rule`, `--surface`, `--keyGrad` and `--barGrad` have no counterpart in `TerminalTheme`. Nothing downstream can be drawn correctly without them, whatever else is fixed.

**Where the design specifies a custom shape, the app uses a stock one.** Home is a `List` where the design is a scroll of free-standing cards. Settings and Font are `Form`s, Known hosts is a `List`, the toolbar's page control is `.pickerStyle(.segmented)`, the AI field is `.roundedBorder`. The system's greys, insets and separators overwrite the specification wholesale.

On top of those, roughly twenty elements the design draws are simply absent — the latency sparkline, the session card's status dot and transport chip, the profile editor's action bar, the connecting screen's stage columns, the key inventory card, the font preview.

## Solution

Land the visual design, in dependency order, against the numbers in the design file.

The palette comes first because it is one file and every screen draws from it. The shared shapes come second because the design repeats six of them — card, row, chip, button, segmented control, sunken code block — across every screen, and building them once is the difference between fourteen small tickets and fourteen large ones. The screens come last, and can be worked in any order once the first two are done.

## Source of truth

`docs/design/project/Muxi 终端.dc.html` — 876 lines, an interactive prototype exported from Claude Design. Its `:root` block (lines 13-46) holds the day palette and `[data-theme="night"]` the night one. Its `screen` state machine names the screens: `home`, `edit`, `connecting`, `term`, `error`, `settings`, `fonts`, `keys`, `grid`.

Read it directly. Every dimension and colour is spelled out in the source; `docs/design/README.md` asks that it not be rendered in a browser or screenshotted, because a screenshot tells you nothing the CSS does not.

The app is in English against a Chinese design. Wording is localisation, not a defect — but a *field* the design shows and the app omits is a defect, and those are called out per ticket.

## Acceptance criteria are numeric

The last round's criteria were behavioural, and that is why this round exists. Every box here names a value: a hex, a point size, a radius, a weight. A box that cannot be checked by comparing a number against the design file is the wrong box.

## Implementation Decisions

- The design's CSS pixel is treated as one SwiftUI point.
- The design ships two themes; both are in scope. A ticket that changes a colour changes both.
- `--predict` has no consumer until Mosh lands (ADR-0002). The token is defined now and left unused rather than omitted, so the theme is complete.
- Shadows (`--card`, `--keyshadow`) map to `.shadow` modifiers; the two-layer `--card` needs two.
