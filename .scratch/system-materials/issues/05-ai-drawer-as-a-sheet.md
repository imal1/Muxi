# 05 — Present the AI drawer as a system sheet

**What to build:** The AI drawer is presented as a system sheet with height detents, so it gets the platform's drag indicator, its dismiss gesture and its own glass, instead of a hand-laid panel with strokes around its fields.

**Blocked by:** 01.

**Status:** done — box 1 struck by decision

The drawer carries several hairline strokes of its own today; they go with the conversion rather than being restyled.

One constraint from ADR-0004 that this must not break: nothing floats over terminal text. The toolbar, the drawer and the suggestion bar all take layout space and the terminal shrinks to fit. A sheet that covers the bottom rows of output would be a regression even though it looks tidier — check this with a full screen of output behind it, not an empty terminal.

- [~] ~~The drawer is a system sheet with detents rather than a hand-laid panel~~ — struck, see below
- [x] The app draws no stroke or shadow around the drawer or its fields
- [x] Terminal output is not covered while the drawer is open
- [x] The keyboard and the drawer coexist without the input field being hidden
- [~] ~~Dismissing by gesture leaves the terminal in the state it was in~~ — went with box 1; the drawer closes by its own control

## Decision: the drawer stays a sibling, box 1 is struck

Boxes 1 and 3 cannot both hold on iPhone. A sheet at any detent covers the
bottom of the presenting view, and there is no API that shrinks the presenter to
fit one. ADR-0004 names "nothing floats over terminal text" as the design's first
non-negotiable rule, which is why the drawer is a `VStack` sibling of the
terminal in the first place — the terminal genuinely gives up the height.

The system component that comes closest is `safeAreaBar(edge:)`, new in iOS 26,
whose whole purpose is a bar that takes layout space rather than floating over
content. It is not a substitute here for two reasons. It is a bar and not a
sheet, so it brings no detents, no drag indicator and no dismiss gesture — box 1
would still fail. And it works by shrinking the safe area rather than the frame,
while `TerminalHostView` computes its row count from its frame and never reads
safe-area insets, so the bar would sit over the bottom rows exactly the way the
`inputAccessoryView` route ADR-0004 already rejected does.

So the drawer keeps its layout, and what the ticket asked for that does not
depend on the presentation is done: the three hairlines are gone — the top rule,
the chip outlines and the message field's border — and the base is `glassEffect`
rather than paper plus a rule.
