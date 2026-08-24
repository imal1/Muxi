import SwiftUI

struct RootView: View {
    @StateObject private var profiles = ProfileStore()
    @StateObject private var sessions = SessionStore()
    @StateObject private var runbooks = RunbookStore()
    @StateObject private var files = FilesStore()
    @StateObject private var lock = AppLock()
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var systemColorScheme
    @AppStorage(SettingsKey.theme) private var themeChoice = SettingsDefault.theme
    @AppStorage(SettingsKey.language) private var language = SettingsDefault.language

    private var theme: TerminalTheme { themeChoice.resolved(for: systemColorScheme) }

    var body: some View {
        ZStack {
            RootTabView(theme: theme)
            // Over the app rather than instead of it: the sessions underneath keep
            // their connections while the check is outstanding.
            if lock.isLocked {
                LockScreenView(theme: theme, failure: lock.failure) {
                    Task { await lock.unlockIfNeeded() }
                }
            }
        }
            .environmentObject(profiles)
            .environmentObject(sessions)
            .environmentObject(runbooks)
            .environmentObject(files)
            // The language is the app's, not the phone's: injected once here, so
            // every view below resolves its strings and its metrics the ordinary
            // way rather than reading the setting itself.
            .environment(\.locale, language.locale)
            .environment(\.languageMetrics, .of(language))
            .tint(Color(theme.accent))
            .preferredColorScheme(themeChoice.preferredColorScheme)
            .task { await lock.unlockIfNeeded() }
            .onChange(of: scenePhase) { _, phase in
                switch phase {
                case .background:
                    sessions.enterBackground()
                    lock.enterBackground()
                case .active:
                    sessions.returnToForeground()
                    // A transfer whose connection died while the app was away
                    // picks up from the bytes already on disk.
                    files.resumeInterrupted()
                    Task { await lock.unlockIfNeeded() }
                default:
                    break
                }
            }
    }
}
