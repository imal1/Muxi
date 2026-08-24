# 11 — Delete the depth tokens nothing reads any more

**What to build:** The contract half of the token migration. The theme stops carrying shadow values that no component draws, so the next person to open it cannot wire one back up by accident.

**Blocked by:** 10.

**Status:** ready-for-agent

The card shadow and its shared modifier, the key shadow, and — if ticket 09 decided against it — the rule token all go. Delete them rather than setting them to a transparent value: a field that is always zero is a field someone will eventually give a number to, and the design file's own hard constraint about never writing `none` exists because that mistake has already been made once in CSS.

The shadow type itself can go too, if nothing is left holding one.

Check the test target as well as the app. The theme tests assert exact shadow layers and counts today, and those assertions are describing a thing that no longer exists; leave them compiling but failing rather than deleting them silently, because ticket 12 replaces them with the assertion that actually matters.

- [ ] No depth token remains in the theme without a reader
- [ ] The shared card-shadow modifier is gone
- [ ] Nothing in the app calls a shadow modifier
- [ ] The app builds; any test failures left behind are the theme tests ticket 12 rewrites
