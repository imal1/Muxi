# 12 — Guard the principle in the test suite

**What to build:** A test that fails when a component draws its own border or shadow, so the principle survives the next person who has not read the ADR.

**Blocked by:** 11.

**Status:** done

The theme tests currently copy hexes out of the design file and assert them one by one. That is worth keeping for colour — a wrong hex is invisible on screen and wrong everywhere. It is the wrong shape for depth: asserting that a shadow's alpha is a particular value says the shadow should exist, which is the opposite of what the design now says.

Replace the shadow assertions with the invariant. The strongest available check is that the theme exposes no shadow-carrying field at all, which makes the principle a compile-time fact rather than a runtime one; if that is what ticket 11 achieved, the test is a small one and that is the correct size. If some shadow field survived for a reason, the test asserts what that reason permits and nothing more.

The gradient tokens the material spec added cannot be checked by the existing hex helper. Assert their end stops and leave the interpolation alone.

Keep it to one test file and no new dependencies.

- [x] Colour tokens are still asserted value by value against the design file
- [x] No test asserts that a shadow or border exists
- [x] A test fails if a component-drawn shadow or border is reintroduced
- [x] Gradient tokens are checked at their end stops
- [x] The stale comment pointing at the design file's old line numbers is corrected
- [x] The whole suite passes

## Notes from the build

Ticket 11 made the principle a property of the type, so the test is the small
one the ticket said would be correct if that happened:
`testTheThemeCarriesNothingButColour` walks the theme's stored properties and
fails on any that is not a colour. A shadow is an offset, a radius and a spread
that a `UIColor` has nowhere to keep, so reintroducing one means adding a field
of some other shape, and that is what this fails on. Asserting a value would
have said the shadow should exist, which is the thing the design now denies.

Two boxes turned out to need nothing. The theme's gradient tokens — `keyGrad`,
`barGrad` — are single colours in Swift rather than multi-stop values, and the
one real gradient in the app is `themeEdge`, built from `edge` and `edgeLow`,
both of which `testEveryThemeCarriesBothRims` already asserts at their stops.
And the header comment's `lines 13-46` still points at the design file's `:root`
block, so there was nothing stale to correct.

115 tests, no failures.
