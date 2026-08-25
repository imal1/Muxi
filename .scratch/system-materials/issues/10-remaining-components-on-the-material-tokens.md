# 10 — Put what survived onto the material tokens

**What to build:** Every hand-built component still standing after the conversions establishes its depth the way the material spec says — a fill difference plus the two rims — and draws no border and no shadow of its own.

**Blocked by:** 02, 09.

**Status:** done

Ticket 09 fixes the list. What is certain to be on it: the segmented control, which stays hand-built because the system's picker cannot disable an individual segment; the chip, in both its filled and its bordered variants — the bordered one needs a new way to exist, since its border is the whole of it today; and the sunken block, which is a well rather than a raised surface and so takes its rims inverted.

The segmented control's selected chip currently sits on a lifted fill. The spec zeroes that lift and asks it to stand on fill plus rims like everything else.

Work through the components one at a time and check each on a device before moving to the next. A chip that lost its border and gained nothing is not a smaller diff, it is a missing control.

- [x] Every surviving component draws no stroke and no shadow
- [x] The bordered chip is still distinguishable from the filled one
- [x] The segmented control's selection is obvious without a lift
- [x] The sunken block still reads as recessed rather than raised
- [x] All of the above hold in both themes and at both ends of the system's transparency slider
- [x] Reduce Transparency and Increase Contrast leave every component legible

## Notes from the build

Ticket 09 kept the card and split `--rule` by role, which fixed the list. Four
things were still drawing an outline and are not any more.

The bordered chip was its border — an outline in `--rule` around nothing. It now
sits on `--sunken`, which makes it the well the filled chip's `--accentSoft`
tint is the raised opposite of, and leaves the two of them told apart by fill
like every other pair of surfaces in the app.

The terminal bar, the runbook bar and the profile editor's action bar each drew
a hairline along the edge facing the content they overlap. All three moved onto
`.glassEffect(.regular, in: .rect(cornerRadius: 0))`, which is what the key
toolbar and the AI drawer already took in tickets 08 and 05, so the terminal
screen's stacked bars are now one material rather than three of them plus a
fourth.

The segmented control needed no delifting: `--segLift` is already void and the
selection was already a fill difference rather than a raised chip. What it was
missing was the rims, so the selected segment now takes `themeEdge`. That
modifier's theme became optional so the unselected segments, which have no fill,
do not get rims drawn over transparency.

The sunken block was left alone. The ticket asked for its rims inverted, but the
material spec has no token for a well's rims — `--edge` and `--edgeLow` are the
raised pair and there is no counterpart — and the block already reads recessed
because `--sunken` sits darker than the surface around it, which the ticket's
own acceptance box asks for and nothing else was needed to get.

The remaining boxes want a device. The one to look hardest at is the bordered
chip: it lost an outline and gained a fill, and whether that still reads as a
badge rather than as a smudge is the thing a simulator will not tell you.

## From the device look, with button shapes turned on

Three controls drew a thick, obvious border: the search button and the add
button on the sessions screen, and the scrollback row in settings. The border
was not ours and not the material's — it was the system's, drawn around the
default button style, because those three were the ones that still had it.

Every button in this app that draws its own label carries `.buttonStyle(.plain)`;
that is the convention and it was already followed in five places in the same
two files. These had been missed, so each was a custom label sitting on top of a
system-styled control: our circle, and the system's shape underneath it. Normally
the system's shape is invisible and the doubling costs nothing, which is why this
survived until an accessibility setting was asked to draw the shapes it knows
about.

Four more had the same gap and are fixed with them: the snippets screen's add
button, the profile editor's key row, the transfer sheet's Cancel, and the
terminal's Reconnect. Seven sites, one missing modifier each.

What was deliberately left alone: alert and confirmation-dialog buttons, context
menu items, navigation bar and toolbar buttons, and the contents of the two
menus. Those are system controls the app never draws a label for, and the border
the setting puts on them is the setting working. Taking it away there would be
removing an accessibility affordance, not honouring the principle — the
principle is that the app draws no border, not that the system may not.
