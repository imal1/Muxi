# Moving the interface onto system materials

Status: done — 01-13 all closed; 14 filed from a device look and deferred

## Problem Statement

The design's governing principle is now **no borders and no shadows on any component**. The previous round built the card, row, chip, button, segmented control, sunken block, screen header and tab bar by hand, precisely so the system's greys, insets and separators could not overwrite the design's numbers. That trade made sense for a flat design. It stops making sense under the new principle: a hand-built pill with its border and shadow removed has nothing left separating it from the content scrolling underneath, because it never had the system's separation in the first place.

Liquid Glass is a material with a highlight layer, a shadow layer and an illumination layer, and Apple's guidance is to let the system draw all three rather than adding your own. So the principle and the platform agree on the code: a floating bar's shadow is not absent, it is *not ours to draw*. Honouring the principle requires the real material — and every Liquid Glass API is iOS 26 or later.

The reasoning and the trade-off are recorded in `docs/adr/0006-system-materials-over-hand-built-ones.md`. Read it before starting any ticket here.

## Solution

Raise the deployment floor, then move each hand-built component onto its system equivalent, one ticket at a time. What survives the move — the segmented control, the icons, the chips, the sunken block, the keys — is the only thing that still needs depth tokens of its own, and only then do those tokens get their real values.

The depth tokens are handled expand–contract rather than as one sweeping edit: ticket 02 adds the dual-rim highlight beside the existing shadow tokens without removing anything, each component ticket migrates its own consumer, and ticket 11 deletes what no longer has a reader. This keeps every ticket independently buildable instead of leaving the tree broken between the token change and its last consumer.

## What is not in scope

`DesignSegmentedControl` stays hand-built: `Picker` cannot disable an individual segment, and Mosh, private keys and agent credentials are all shown-but-unselectable. `DesignIcon` stays: the glyphs are drawn to the design and covered by `DesignIconTests`.

## Verification

There is no CI in this repo and the agent environment has no Swift toolchain. **Every ticket needs a human to build in Xcode and look at the screen before the next one starts.** These changes move insets, bar heights and safe areas; a ticket that compiles is not a ticket that landed. Ticket 01 in particular has to be confirmed on a device before anything downstream is worth writing.

## Source of truth

`docs/design/project/Muxi 终端.dc.html` — the material spec is the 18-token table under 材质规格, and the component panels under 组件规格. Where the page's prose disagrees with the token table, the token table wins; the prose predates the no-border/no-shadow principle and still describes hairline strokes and soft casts.

`docs/design/project/资源目录.md` records the three hard constraints on the material spec, including why a zero shadow is written `0 0 0 transparent` and never `none`.
