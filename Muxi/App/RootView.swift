import SwiftUI

struct RootView: View {
    @StateObject private var profiles = ProfileStore()
    @StateObject private var sessions = SessionStore()
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var systemColorScheme
    @AppStorage(SettingsKey.theme) private var themeChoice = SettingsDefault.theme

    private var theme: TerminalTheme { themeChoice.resolved(for: systemColorScheme) }

    var body: some View {
        HomeView(theme: theme)
            .environmentObject(profiles)
            .environmentObject(sessions)
            .tint(Color(theme.accent))
            .preferredColorScheme(themeChoice.colorScheme(for: systemColorScheme))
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
