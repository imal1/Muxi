# 12 — Guard the principle in the test suite

**What to build:** A test that fails when a component draws its own border or shadow, so the principle survives the next person who has not read the ADR.

**Blocked by:** 11.

**Status:** ready-for-agent

The theme tests currently copy hexes out of the design file and assert them one by one. That is worth keeping for colour — a wrong hex is invisible on screen and wrong everywhere. It is the wrong shape for depth: asserting that a shadow's alpha is a particular value says the shadow should exist, which is the opposite of what the design now says.

Replace the shadow assertions with the invariant. The strongest available check is that the theme exposes no shadow-carrying field at all, which makes the principle a compile-time fact rather than a runtime one; if that is what ticket 11 achieved, the test is a small one and that is the correct size. If some shadow field survived for a reason, the test asserts what that reason permits and nothing more.

The gradient tokens the material spec added cannot be checked by the existing hex helper. Assert their end stops and leave the interpolation alone.

Keep it to one test file and no new dependencies.

- [ ] Colour tokens are still asserted value by value against the design file
- [ ] No test asserts that a shadow or border exists
- [ ] A test fails if a component-drawn shadow or border is reintroduced
- [ ] Gradient tokens are checked at their end stops
- [ ] The stale comment pointing at the design file's old line numbers is corrected
- [ ] The whole suite passes
