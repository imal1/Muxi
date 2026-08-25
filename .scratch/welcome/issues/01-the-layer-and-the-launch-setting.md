# 01 — The layer and the launch destination

**What to build:** The empty front door and the preference that decides whether a cold start lands on it. No content yet — ticket 02 fills the screen.

**Status:** done

`RootView` already stacks `LockScreenView` over `RootTabView` to cover the app without replacing it. The front door is the same shape: a third member of that `ZStack`, shown while `showWelcome` is true, so the tab bar underneath is simply covered rather than conditionally built.

`showWelcome` starts from `SettingsKey.launch`, a new `@AppStorage` string with two values and a default of the front door. Add the key beside the others in `Settings.swift` and follow whatever shape `theme` and `language` already use — an enum with a `rawValue`, not a bare bool, because the setting names a destination and a bool would name it by negation.

Add the segmented control to the first group of `SettingsView`, above or beside the existing appearance and language rows, with the explanatory line the design carries: choosing Sessions skips the door, and the door is still one pull-down away.

- [x] `SettingsKey.launch` and its default exist, defaulting to the welcome screen
- [x] `RootView` shows an empty `WelcomeView` over `RootTabView` when `showWelcome` is true
- [x] The setting's initial value decides `showWelcome` at launch, and changing the setting does not yank the layer up under the user
- [x] `SettingsView` has the launch control and its explanatory line
- [x] Builds, and a cold start with each setting value lands where it says
