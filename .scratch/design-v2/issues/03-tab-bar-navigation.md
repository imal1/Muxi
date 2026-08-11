# 03 — Put the app on a tab bar, and keep the terminal outside it

**What to build:** `RootView` mounts `HomeView` and everything else pushes from there. The design replaces that with a four-slot tab bar at the bottom — Sessions, Snippets, Files, Settings — drawn as pills, 52pt tall. It shows on the home, snippets, files, settings, font picker and keys screens, and is absent from the terminal, the connecting screen, the failure screen and the profile editor. The font picker and keys screens count as part of Settings and keep that tab lit.

Make `TabView` the root and present the terminal over it as a full-screen cover rather than pushing it inside the Sessions tab. A Session does not belong to a tab: `SessionStore` is already a global observable, and the Files tab needs to open a terminal directly when the user asks to open a directory there. Pushing the terminal inside one tab would force that path to switch tabs first, and the terminal wants the whole screen anyway.

The Snippets and Files tabs land here as empty states. Tickets 05 and 07 fill them.

Everything that reaches those six screens today keeps working — this ticket moves where screens are rooted, it does not redesign any of them.

**Blocked by:** nothing.

**Status:** todo

- [ ] The four tabs are Sessions, Snippets, Files and Settings, drawn as the design's pills
- [ ] The tab bar is absent on the terminal, connecting, failure and profile editor screens
- [ ] The font picker and keys screens keep the Settings tab lit
- [ ] The terminal is presented over the tab bar, not inside a tab
- [ ] A live Session can be reached from any tab without first switching to Sessions
- [ ] Snippets and Files show empty states that name what will live there
- [ ] Backgrounding and returning still drives `SessionStore` through the same scene phase path as before
