# 04 — Pull down to the front door

**What to build:** The way back, on all three lists: `HomeView`, `SnippetsView`, `FilesView`.

**Blocked by:** 01.

**Status:** done

Two halves, and both are needed. The gesture alone is invisible to anyone who has not been told about it; the row alone was considered and rejected.

**The gesture.** Read the scroll, do not compete with it: `onScrollGeometryChange` to track whether the content offset is past −80pt, `onScrollPhaseChange` to fire when the phase leaves `.interacting`. No `DragGesture` — the scroll view keeps owning the drag, so there is nothing to arbitrate. Firing on release rather than on crossing means the pull can be abandoned halfway.

**The row.** A tappable line at the top of each list. Before the threshold: "Keep pulling for the welcome screen". After it: "Release for the welcome screen", plus one haptic at the moment of crossing — `sensoryFeedback` is already used in `KeyToolbar.swift` and `DesignSystem.swift`; do not reach for `UIImpactFeedbackGenerator`. One stage only: no rotating arrow, no progress ring.

Three call sites, so this wants one `ViewModifier` rather than three copies. `SnippetsView` is a `List`, not a `ScrollView` — the row goes in a `Section` header there, and `onScrollGeometryChange` works on a `List` the same way.

**`HomeView` is reused by the search sheet** (`RootTabView.swift`, `searchSheet`). That copy must not get the gesture or the row, or pulling down inside the search sheet dismisses into a layer behind it. Guard on the existing `search == nil` — the same condition that already hides the header there. No new state.

- [x] One shared modifier, applied at three call sites
- [x] Fires on release past −80pt, and not at all if the pull is abandoned
- [x] The row changes wording at the threshold and taps through to the front door
- [x] One haptic at the crossing, via `sensoryFeedback`
- [x] The search sheet's `HomeView` has neither row nor gesture
- [x] Builds, and −80pt is confirmed or retuned on a device
