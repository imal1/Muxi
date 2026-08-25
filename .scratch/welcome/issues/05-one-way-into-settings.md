# 05 — One way into settings

**What to build:** Remove the gear from `HomeView`'s header.

**Blocked by:** 03.

**Status:** done

This reverses an explicit earlier instruction, which put the gear in the Sessions header beside `+`. The user has agreed to the reversal; ADR-0007 records why, and this file records that it was deliberate so a future reader does not restore it as a regression.

The header keeps `+`: it is this page's action, and a solid accent button is the right weight for it. What goes is the plain gear beside it, and with it the last thing pretending the Sessions list is the root of the app.

The `showSettings` binding itself stays — the sheet is still root-owned, and ticket 03's gear drives it now. Only `HomeView`'s button and its parameter go, and the doc comment on that parameter needs rewriting: it currently explains that settings has no pill of its own so the header is its way in, which stops being true here.

- [x] The gear and its button are gone from `HomeView`'s header
- [x] `showSettings` is no longer a `HomeView` parameter, and every call site is updated
- [x] The doc comment explaining the old placement is rewritten or deleted
- [x] `+` is unchanged
- [x] Builds, and settings is reachable from the front door and nowhere else
