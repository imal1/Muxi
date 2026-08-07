# 12 — Settings for appearance, terminal and keyboard

**What to build:** Everything about the app's behaviour is currently fixed at compile time. Give the user a settings screen grouped the way they would guess: appearance, terminal, keyboard.

Appearance carries the theme — day, night, or follow the system — switching live, with both the terminal and the app chrome changing together because they read the same palette.

Terminal carries the scrollback depth, so the user can trade memory against history, and an entry point to the font screen in ticket 13.

Keyboard carries sticky modifiers, which the user can turn off if they prefer holding, and whether Option acts as Meta so that editors expecting a Meta key work.

Settings that describe capabilities the app does not have yet — anything belonging to Mosh — are not shown. A visible switch that does nothing is worse than an absent one.

**Blocked by:** 04 (the shared palette is what a theme switch switches), 08 (the keyboard settings govern the toolbar's behaviour).

**Status:** ready-for-agent

- [x] Settings are grouped as appearance, terminal and keyboard
- [x] Switching theme changes the terminal and the app chrome together, immediately
- [x] Follow-the-system tracks the device changing between light and dark while the app is running
- [x] Changing scrollback depth takes effect and survives a restart
- [x] Turning off sticky modifiers changes the toolbar to require holding
- [x] Option-as-Meta produces the expected bytes when off and when on
- [x] All settings survive an app restart
- [x] No setting is shown for a capability the app does not have

## Comments

Implemented in 7d4b321, 210509d, 787ce52, 897a3d3, 95640b4.

Settings are user defaults read through `@AppStorage`; no settings model object. Follow-the-system leaves the scheme alone rather than writing it back.
