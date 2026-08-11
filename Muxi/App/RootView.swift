import SwiftUI

struct RootView: View {
    @StateObject private var profiles = ProfileStore()
    @StateObject private var sessions = SessionStore()
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var systemColorScheme
    @AppStorage(SettingsKey.theme) private var themeChoice = SettingsDefault.theme
    @AppStorage(SettingsKey.language) private var language = SettingsDefault.language

    private var theme: TerminalTheme { themeChoice.resolved(for: systemColorScheme) }

    var body: some View {
        RootTabView(theme: theme)
            .environmentObject(profiles)
            .environmentObject(sessions)
            // The language is the app's, not the phone's: injected once here, so
            // every view below resolves its strings and its metrics the ordinary
            // way rather than reading the setting itself.
            .environment(\.locale, language.locale)
            .environment(\.languageMetrics, .of(language))
            .tint(Color(theme.accent))
            .preferredColorScheme(themeChoice.preferredColorScheme)
            .onChange(of: scenePhase) { _, phase in
                switch phase {
                case .background:
                    sessions.enterBackground()
                case .active:
                    sessions.returnToForeground()
                default:
                    break
                }
            }
    }
}
