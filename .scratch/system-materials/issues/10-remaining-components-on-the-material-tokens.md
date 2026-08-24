# 10 — Put what survived onto the material tokens

**What to build:** Every hand-built component still standing after the conversions establishes its depth the way the material spec says — a fill difference plus the two rims — and draws no border and no shadow of its own.

**Blocked by:** 02, 09.

**Status:** ready-for-agent

Ticket 09 fixes the list. What is certain to be on it: the segmented control, which stays hand-built because the system's picker cannot disable an individual segment; the chip, in both its filled and its bordered variants — the bordered one needs a new way to exist, since its border is the whole of it today; and the sunken block, which is a well rather than a raised surface and so takes its rims inverted.

The segmented control's selected chip currently sits on a lifted fill. The spec zeroes that lift and asks it to stand on fill plus rims like everything else.

Work through the components one at a time and check each on a device before moving to the next. A chip that lost its border and gained nothing is not a smaller diff, it is a missing control.

- [ ] Every surviving component draws no stroke and no shadow
- [ ] The bordered chip is still distinguishable from the filled one
- [ ] The segmented control's selection is obvious without a lift
- [ ] The sunken block still reads as recessed rather than raised
- [ ] All of the above hold in both themes and at both ends of the system's transparency slider
- [ ] Reduce Transparency and Increase Contrast leave every component legible
