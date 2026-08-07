# 13 — Choose the terminal font and size, with a live sample

**What to build:** The terminal font and size are fixed in code, so a user who cannot read them has no recourse and a user who wants more columns cannot get them. Give them a choice of several monospace faces and a range of sizes.

A font is not a name in a list — show each one as a sample of the things that actually decide the choice: the characters that are easy to confuse with one another, a coloured shell prompt, and full-width Chinese alongside Latin so the user can see whether the alignment holds.

Below the faces, a size selector with a live preview that reflows as it changes, so the user knows how many columns they will get before committing.

Changing either flows through the existing path: new cell metrics produce a new column and row count, which reaches the Host as a resize — debounced by the mechanism built in ticket 08, so dragging through sizes does not flood the connection.

**Blocked by:** 12 (this screen is reached from settings), which in turn brings the debounce from 08.

**Status:** ready-for-agent

- [ ] Several monospace faces are offered, each with a sample showing easily-confused characters, a coloured prompt and full-width text
- [ ] Selecting a face changes the terminal immediately
- [ ] A range of sizes is offered with a preview that reflows as the size changes
- [ ] Changing face or size updates the column and row count and informs the Host
- [ ] Moving quickly through several sizes results in one resize reaching the Host, not one per step
- [ ] The view's text attribute caches are cleared on change, so no text renders at the old size or in the old face
- [ ] The choice survives an app restart
