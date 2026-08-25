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

    /// The three lists' selection, and the two sheets the front door raises as
    /// well as the tabs do. All four are the root's because the front door is a
    /// sibling of the tab view rather than a screen inside it.
    @State private var tab: AppTab = .sessions
    @State private var showSettings = false
    @State private var editedProfile: ConnectionProfile?
    /// Read from the setting once, at launch, rather than observed: choosing a
    /// destination decides where the next cold start lands, not where the user
    /// changing it is standing.
    @State private var showWelcome = LaunchDestination.stored == .welcome

    private var theme: TerminalTheme { themeChoice.resolved(for: systemColorScheme) }

    var body: some View {
        ZStack {
            RootTabView(
                theme: theme,
                tab: $tab,
                showSettings: $showSettings,
                editedProfile: $editedProfile
            )
            // The front door, covering the tab bar rather than occupying a slot in
            // it: it is the layer the three lists sit inside, not a fourth peer.
            // ADR-0007.
            if showWelcome {
                WelcomeView(
                    theme: theme,
                    tab: $tab,
                    showSettings: $showSettings,
                    editedProfile: $editedProfile
                ) {
                    showWelcome = false
                }
                // In from the top, because that is the direction the pull-down
                // asks for it from: the layer comes down over the list rather
                // than fading in on top of it.
                .transition(.move(edge: .top))
            }
            // Over the app rather than instead of it: the sessions underneath keep
            // their connections while the check is outstanding.
            if lock.isLocked {
                LockScreenView(theme: theme, failure: lock.failure) {
                    Task { await lock.unlockIfNeeded() }
                }
            }
        }
            .animation(.spring(response: 0.34, dampingFraction: 0.86), value: showWelcome)
            .environmentObject(profiles)
            .environmentObject(sessions)
            .environmentObject(runbooks)
            .environmentObject(files)
            // The way back, for the three lists buried inside the tab view. A
            // closure rather than four more initialiser parameters: only the lists
            // that draw the pull-down row need it.
            .environment(\.openWelcome) { showWelcome = true }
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
