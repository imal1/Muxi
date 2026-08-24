# 03 — Put the tab bar on the system material

**What to build:** The four bottom slots — Sessions, Snippets, Files, Settings — become the system's own floating tab bar. It draws its own glass, its own highlight and its own shadow, and separates itself from content scrolling underneath without the app painting anything around it.

**Blocked by:** 01.

**Status:** built, awaiting a look on device

The bar currently sits on the pre-Liquid-Glass material and then adds a hairline capsule stroke and a wide soft shadow on top of it, because that older material carries none of the three layers real glass has. Both of those additions violate the principle and both go away here, along with the theme token that was invented to hold the shadow — nothing else reads it.

Two details the hand-built bar carries that the system bar expresses differently: the selected slot's soft accent capsule, and the amber dot on Sessions that means a session is waiting on the user. The dot is the more important of the two — it is the one thing worth leaving another tab for — so if the system's badge cannot express it, say so in the comments rather than reaching back for a custom overlay.

The terminal is presented over the root rather than inside a tab, and the Files tab can open a session without going through Sessions first. Neither should change.

- [x] The bar is the system tab bar, not a hand-built capsule
- [x] The app draws no stroke and no shadow around it
- [x] The theme's glass-shadow token is gone, along with its only reader
- [ ] The selected slot is legible as selected in both themes
- [ ] A session awaiting input is still visibly flagged on the Sessions slot
- [ ] Scroll views still inset correctly beneath the bar rather than running under it
- [x] Opening the terminal from Files still bypasses the Sessions tab

## Notes from the build

A tab label's icon has to be an `Image`. Handing `Tab`'s label a drawn SwiftUI
view compiles and then renders nothing — the first build put the four labels in
the bar with no glyphs above them. `DesignIcon` is therefore rasterised once
through `ImageRenderer` and passed as a template image, which keeps the design's
own glyphs and still lets the system tint the selected and unselected states.

The amber dot became `.badge(count)`: the system badge is a count rather than a
dot, a count says strictly more than the dot did, and SwiftUI hides it at zero.
