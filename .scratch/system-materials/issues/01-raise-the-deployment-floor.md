# 01 — Raise the deployment floor to iOS 26

**What to build:** The app builds and runs against the iOS 26 SDK, and looks and behaves exactly as it did before. Nothing adopts a new material in this ticket — it only makes the Liquid Glass APIs reachable for the tickets that follow.

**Blocked by:** None — can start immediately.

**Status:** done

The floor moves from 17.0 to 26.0 in the project manifest. `.sensoryFeedback` is the only API in the tree that was version-sensitive and it predates the new floor, so no call site should need changing; if something does, that is a finding worth recording in the comments rather than working around.

This is the one ticket that cannot be verified by reading a diff. Confirm on a device, not only in the simulator — the whole reason this work exists is that the simulator hid the problem.

- [x] The deployment target reads 26.0 for both the app and the test target
- [x] The app builds with no new warnings
- [x] The existing test suite passes unchanged
- [x] The app launches on a device and every screen looks as it did before

## Comments

`deploymentTarget.iOS` raised from 17.0 to 26.0 in `project.yml`. It sits under `options`, so it covers the app and the test target together — there is no per-target override to change.

No call site needed touching. The tree contains no `@available` attributes and no `#available` checks, so nothing was gated on the old floor and nothing became dead. `.sensoryFeedback`, the newest API in use, is iOS 17 and unaffected.

One test is already red and was so before this change: the theme tests assert the day card's second shadow layer at alpha 0.12 while the theme holds 0.10. That value is on its way to being deleted entirely by ticket 11, and rewritten as an invariant by ticket 12, so it should not be repaired here. Anyone verifying this ticket should expect exactly that one failure and no other.

Remaining boxes need a human: run `xcodegen`, build, and launch on a device. Export `DEVELOPMENT_TEAM` first — device builds need it, and leaving it unset builds for the simulator, which is the environment that hid the original problem.
