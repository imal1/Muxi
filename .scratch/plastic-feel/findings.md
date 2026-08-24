# Why the interface reads as plastic on a device

Status: root cause found, first pass landed

## The finding

The plastic feel is not a porting defect and not a palette defect. It is in the
design source.

`docs/design/project/Muxi 终端.dc.html` declares a complete depth system and sets
every value in it to nothing, in both themes (lines 20-29, 39-48):

| Token | Day | Night |
|---|---|---|
| `--keyBorder` | `transparent` | `transparent` |
| `--keyEdge` | `transparent` | `transparent` |
| `--keyLift` | `none` | `none` |
| `--keyDown` | `none` | `none` |
| `--segLift` | `none` | `none` |
| `--inkShadow` | `none` | `none` |
| `--accentShadow` | `none` | `none` |
| `--accentGrad` | `var(--accent)` | `var(--accent)` |

The slots are wired into the components — the key renderer at line 787-788 reads
`keyEdge`, `keyLift`, `accentShadow` and `segLift` by name — so this is a system
someone built and then zeroed, not a system that was never designed.

`design-fidelity` then ported the design faithfully. The result is an interface
whose every raised surface is a flat fill with no light on it and nothing under
it. A simulator on a colour-managed sRGB laptop panel hides that; an OLED panel
does not, because a flat fill has nothing to reflect.

**So the fidelity audit and the plastic feel are the same finding seen twice.**
Closing every gap against this design file lands the app exactly where it is now.

## Second defect: the day card shadow is roughly four times too large

`--card` day is `0 1px 2px rgba(38,34,28,.05), 0 8px 20px -12px rgba(38,34,28,.12)`.

The `-12px` is spread: it shrinks the shadow shape by 12 points a side *before*
the blur. On a card ~50 points tall that removes most of the shape, leaving a
tight lift directly under the card rather than a cast.

SwiftUI's `.shadow` has no spread. `TerminalTheme.paper` carried the full 20px
blur (as `radius: 10`) and the full `y: 8` offset while dropping the spread — the
comment on `ThemeShadow` says the spread was "folded into a smaller radius", but
the radius is the unmodified blur/2. The result on a device is the grey halo
around every card.

## What was changed

Four files, one new token.

- `TerminalTheme.edge` — the specular top edge, warm in night, white in day. This
  is `--keyEdge` given an actual value, and it is the only depth cue that works in
  the night theme at all: the desk is near-black, so a shadow on OLED is invisible
  and only a lit edge can say a surface is raised.
- `TerminalTheme.paper.cardShadow` layer 2 — pulled to `radius: 5, y: 5, alpha .10`
  to approximate the dropped `-12px` spread.
- `View.themeEdge(_:cornerRadius:)` in `DesignSystem.swift` — a one-point stroke
  running from `--edge` at the top to clear at the middle, so light comes from
  above the screen rather than from everywhere.
- Applied to `DesignCard`, `DesignButtonStyle`, and the terminal keys.
- `theme.keyShadow` was defined and had no consumer; the keys now use it, and drop
  to zero offset when pressed.
- Haptics on every key and button. The app had none anywhere — `sensoryFeedback`
  appeared in no file — which is a large part of why the keys feel like a picture
  of a keyboard. This cannot be noticed in a simulator, which is why it survived.

## Not done

- **Verify on a device**, day and night, indoors and outdoors. Every number above
  is an estimate made from source; the edge alphas (`.75` day, `.14` night) and
  the shadow radius are the knobs to turn first.
- The remaining zeroed tokens — `--keyDown`, `--segLift`, `--inkShadow`,
  `--accentGrad` — are still flat. The edge is the highest-value one and it is in;
  do the rest only if the device says they are still missing.
- iOS 27's brief (deeper edge strokes, brighter speculars, a user-facing
  transparency slider a design must survive at both extremes) points the same way
  as this change. Nothing here depends on it.

## Answered from CONTEXT.md

The previous handoff lists "what is Muxi, what are its screens" as blocking. It is
not: `CONTEXT.md` defines the app as an iOS remote terminal over SSH and Mosh, and
the design file's own state machine names all nine screens — `home`, `edit`,
`connecting`, `term`, `error`, `settings`, `fonts`, `keys`, `grid`.
