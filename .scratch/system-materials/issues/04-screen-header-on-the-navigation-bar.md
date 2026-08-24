# 04 — Put the screen header on the system navigation bar

**What to build:** Screens that today draw their own 44-point header row — a back control on the left, a centred title, an optional trailing action — use the system navigation bar instead, and gain the iOS 27 unified toolbar that appears over content as it scrolls beneath.

**Blocked by:** 01.

**Status:** built, awaiting a look on device

Two screens are currently pushed inside a navigation stack that has its bar explicitly hidden so the hand-built header can stand in its place. Those hidden-bar calls come off, and the header component loses its callers.

The hand-built header centres its title by hanging a 44-point counterweight opposite the back control. The system bar handles that itself; the counterweight is not a requirement to reproduce, it is an artefact of not having had a real bar.

This ticket touches more screens than any other in this set. If it does not fit in one pass, split it and say where the seam went — by navigation stack is the natural cut, since each stack's bar behaviour is independent.

- [x] No screen hides the navigation bar in order to draw its own header
- [x] Back navigation works by the system's control and gesture on every converted screen
- [ ] Titles read correctly in both languages, including where the localised string is long
- [x] Trailing actions land in the bar rather than in the content
- [ ] Content scrolling under the bar stays legible, with the unified toolbar doing the work

## Notes from the build

Six callers, not two. `ScreenHeader` is deleted; every screen that drew one now
carries a `navigationTitle`:

- Settings stack — `SettingsView` (tab root), `KnownHostsView`, `FontSettingsView`
- Files stack — `FileListView`, whose two-line header became `navigationTitle` plus
  the iOS 26 `navigationSubtitle`, and whose hand-drawn back button in the path row
  is gone with the bar's own control replacing it
- Sheets — `ProfileEditorView`, the snippet editor, and `NewSessionPicker`, each
  wrapped in a `NavigationStack` with its actions in `cancellationAction` and
  `confirmationAction`

`NewSessionPicker` lives in `SessionGridView.swift` and was converted with 06.
