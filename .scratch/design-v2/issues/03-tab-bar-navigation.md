# 03 — Put the app on a tab bar, and keep the terminal outside it

**What to build:** `RootView` mounts `HomeView` and everything else pushes from there. The design replaces that with a four-slot tab bar at the bottom — Sessions, Snippets, Files, Settings — drawn as pills, 52pt tall. It shows on the home, snippets, files, settings, font picker and keys screens, and is absent from the terminal, the connecting screen, the failure screen and the profile editor. The font picker and keys screens count as part of Settings and keep that tab lit.

Make `TabView` the root and present the terminal over it as a full-screen cover rather than pushing it inside the Sessions tab. A Session does not belong to a tab: `SessionStore` is already a global observable, and the Files tab needs to open a terminal directly when the user asks to open a directory there. Pushing the terminal inside one tab would force that path to switch tabs first, and the terminal wants the whole screen anyway.

The Snippets and Files tabs land here as empty states. Tickets 05 and 07 fill them.

Everything that reaches those six screens today keeps working — this ticket moves where screens are rooted, it does not redesign any of them.

**Blocked by:** nothing.

**Status:** done

- [x] The four tabs are Sessions, Snippets, Files and Settings, drawn as the design's pills
- [x] The tab bar is absent on the terminal, connecting, failure and profile editor screens
- [x] The font picker and keys screens keep the Settings tab lit
- [x] The terminal is presented over the tab bar, not inside a tab
- [x] A live Session can be reached from any tab without first switching to Sessions
- [x] Snippets and Files show empty states that name what will live there
- [x] Backgrounding and returning still drives `SessionStore` through the same scene phase path as before

## Comments

`RootTabView` is the new root. The four tabs are the design's own pills — 52pt over a blurred capsule, the selected one on `--accentSoft` — and the Sessions pill carries the design's `--warn` dot when a session is waiting on the user, which is the one thing worth leaving another tab for. The bar is a `safeAreaInset` rather than an overlay, so the scroll views underneath know how much of themselves it covers.

The terminal is presented from `SessionStore.presented`, not from a view's own state. That is what lets any tab open a session: ticket 07's "open this directory in the terminal" sets the same property the Sessions tab does. `close(_:)` clears it when the session it was open on goes away.

Settings is a `NavigationStack`, and the keys screen and the font picker are pushed into it. Neither screen changed: both already dismissed themselves through `@Environment(\.dismiss)`, which a stack turns into a pop. `ScreenHeader` gained an optional back control for Settings itself, which as a tab root has nothing behind it, and the keys screen's back label now reads Settings rather than Sessions.

`DesignIcon` gained the three tab glyphs and a stroke width, since the tab bar draws at 1.9 against the 2 the rest of the design uses; the sessions glyph needed a rounded-rect element the parser did not have.
