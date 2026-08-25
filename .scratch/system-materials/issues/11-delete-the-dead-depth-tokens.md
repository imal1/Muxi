# 11 — Delete the depth tokens nothing reads any more

**What to build:** The contract half of the token migration. The theme stops carrying shadow values that no component draws, so the next person to open it cannot wire one back up by accident.

**Blocked by:** 10.

**Status:** done

The card shadow and its shared modifier, the key shadow, and — if ticket 09 decided against it — the rule token all go. Delete them rather than setting them to a transparent value: a field that is always zero is a field someone will eventually give a number to, and the design file's own hard constraint about never writing `none` exists because that mistake has already been made once in CSS.

The shadow type itself can go too, if nothing is left holding one.

Check the test target as well as the app. The theme tests assert exact shadow layers and counts today, and those assertions are describing a thing that no longer exists; leave them compiling but failing rather than deleting them silently, because ticket 12 replaces them with the assertion that actually matters.

- [x] No depth token remains in the theme without a reader
- [x] The shared card-shadow modifier is gone
- [x] Nothing in the app calls a shadow modifier
- [x] The app builds; any test failures left behind are the theme tests ticket 12 rewrites

## Notes from the build

Most of this landed with the conversions rather than after them: `glassShadow`
went with the tab bar in ticket 03 and `keyShadow` with the key toolbar in 08,
and the card shadow and its shared modifier went with the earlier no-borders
work. The `Shadow` type went with the last field that held one, so the theme now
declares nothing but `UIColor` and `[UIColor]`.

`--rule` stays, per ticket 09, with the readers that ticket left it: the
hairline between rows in a card, the home row's divider, and the connecting
screen's sweep track.

Nothing was left failing for ticket 12 to clean up. The suite was green at 114
before that ticket added its invariant.
