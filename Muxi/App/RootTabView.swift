import SwiftUI

/// The four slots the design draws along the bottom.
///
/// The keys screen and the font picker are not tabs of their own: they are pushed
/// inside Settings, which is where the design reaches them from, so the Settings
/// pill stays lit while they are on screen.
enum AppTab: String, CaseIterable, Identifiable {
    case sessions
    case snippets
    case files
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sessions: return "Sessions"
        case .snippets: return "Snippets"
        case .files: return "Files"
        case .settings: return "Settings"
        }
    }

    var glyph: DesignIcon.Glyph {
        switch self {
        case .sessions: return .sessions
        case .snippets: return .snippets
        case .files: return .files
        case .settings: return .settings
        }
    }
}

/// What Settings pushes. Both screens already dismiss themselves, and a
/// `NavigationStack` makes `dismiss` a pop, so neither had to change.
enum SettingsRoute: Hashable {
    case keys
    case font
}

/// The root. The terminal is presented *over* this rather than inside a tab: a
/// session belongs to `SessionStore` and not to a tab, and the Files tab has to be
/// able to open one without sending the user through Sessions first.
struct RootTabView: View {
    let theme: TerminalTheme

    @EnvironmentObject private var profiles: ProfileStore
    @EnvironmentObject private var sessions: SessionStore
    @EnvironmentObject private var runbooks: RunbookStore

    @State private var tab: AppTab = .sessions
    @State private var settingsPath: [SettingsRoute] = []
    @State private var editedProfile: ConnectionProfile?
    /// A failure screen can send the user to the profile that needs changing; the
    /// editor opens once the terminal is gone, which is why it is held here rather
    /// than opened from under the cover.
    @State private var editRequest: ConnectionProfile?
    /// The toolbar's last slot asks for the Snippets tab, which is behind the
    /// terminal. Like `editRequest`, it is honoured once the cover is gone.
    @State private var snippetsRequest = false

    var body: some View {
        ZStack {
            switch tab {
            case .sessions:
                HomeView(theme: theme, editedProfile: $editedProfile) { route in
                    settingsPath = route.map { [$0] } ?? []
                    tab = .settings
                }
            case .snippets:
                SnippetsView(theme: theme)
            case .files:
                EmptyTabView(
                    title: "Files",
                    message: "Browse a host's files over SFTP and pull them down, one Profile at a time.",
                    glyph: .files,
                    theme: theme
                )
            case .settings:
                NavigationStack(path: $settingsPath) {
                    SettingsView(theme: theme)
                        .navigationDestination(for: SettingsRoute.self) { route in
                            switch route {
                            case .keys:
                                KnownHostsView(theme: theme)
                                    .environmentObject(profiles)
                                    .navigationBarBackButtonHidden()
                                    .toolbar(.hidden, for: .navigationBar)
                            case .font:
                                FontSettingsView(theme: theme)
                                    .navigationBarBackButtonHidden()
                                    .toolbar(.hidden, for: .navigationBar)
                            }
                        }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(theme.paper))
        // An inset rather than an overlay: the bar floats, but the scroll views
        // below it still get to know how much of themselves it covers.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            DesignTabBar(
                selection: $tab,
                theme: theme,
                sessionsNeedAttention: sessions.sessions.contains(where: \.isAwaitingInput)
            )
        }
        .sheet(item: $editedProfile) { profile in
            ProfileEditorView(profile: profile, theme: theme) { edited in
                profiles.save(edited)
            }
        }
        .fullScreenCover(item: $sessions.presented) {
            if let requested = editRequest {
                editRequest = nil
                editedProfile = requested
            }
            if snippetsRequest {
                snippetsRequest = false
                tab = .snippets
            }
        } content: { session in
            TerminalScreen(session: session, editRequest: $editRequest, snippetsRequest: $snippetsRequest)
                .environmentObject(sessions)
                .environmentObject(profiles)
                .environmentObject(runbooks)
        }
        // Keyed on the terminal being open, so leaving it refreshes the cards the
        // user is looking at again. A plain `.task` runs once and never notices
        // that the session it described has since connected.
        .task(id: sessions.presented?.id) {
            await sessions.refreshPreviews()
        }
    }
}

/// `bottom:12px`, a pill of pills: `gap:2px; padding:5px; border-radius:999px` over
/// a heavy blur, each slot `min-width:74px; height:52px` with a 21pt glyph over a
/// `600 10.5px` label. The selected slot takes `--accentSoft` and `--accent`; the
/// rest are transparent in `--ink3`.
struct DesignTabBar: View {
    @Binding var selection: AppTab
    let theme: TerminalTheme
    /// The design draws a `--warn` dot on Sessions. It means a session is waiting
    /// on the user, which is the one thing worth leaving another tab for.
    var sessionsNeedAttention = false

    var body: some View {
        HStack(spacing: 2) {
            ForEach(AppTab.allCases) { tab in
                Button { selection = tab } label: {
                    slot(tab)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(localized: tab.title))
                .accessibilityAddTraits(selection == tab ? [.isSelected, .isButton] : .isButton)
            }
        }
        .padding(5)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color(theme.rule), lineWidth: 0.5))
        .shadow(
            color: Color(theme.glassShadow.color),
            radius: theme.glassShadow.radius,
            x: theme.glassShadow.x,
            y: theme.glassShadow.y
        )
        .padding(.bottom, 12)
    }

    private func slot(_ tab: AppTab) -> some View {
        let selected = selection == tab
        let tint = Color(selected ? theme.accent : theme.ink3)
        return VStack(spacing: 4) {
            DesignIcon(glyph: tab.glyph, size: 21, strokeWidth: 1.9, color: tint)
                .overlay(alignment: .topTrailing) {
                    if tab == .sessions, sessionsNeedAttention {
                        Circle()
                            .fill(Color(theme.warn))
                            .frame(width: 6, height: 6)
                            .offset(x: 4, y: -3)
                    }
                }
            Text(localized: tab.title)
                .font(Design.text(10.5, .semibold))
                .tracking(-10.5 * 0.005)
                .foregroundStyle(tint)
        }
        .padding(.horizontal, 10)
        .frame(minWidth: 74, minHeight: 52)
        .background(
            selected ? Color(theme.accentSoft) : Color.clear,
            in: Capsule()
        )
        .contentShape(Capsule())
    }
}

/// A tab that has nothing in it yet says what will be in it. An empty screen with
/// no explanation reads as a screen that failed to load.
private struct EmptyTabView: View {
    let title: String
    let message: String
    let glyph: DesignIcon.Glyph
    let theme: TerminalTheme

    @Environment(\.languageMetrics) private var metrics

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: title, theme: theme)

            Spacer(minLength: 0)

            VStack(spacing: 12) {
                DesignIcon(glyph: glyph, size: 34, strokeWidth: 1.6, color: Color(theme.ink3))
                Text(localized: title)
                    .font(Design.text(metrics.card, .semibold))
                    .foregroundStyle(Color(theme.ink2))
                Text(localized: message)
                    .font(Design.text(metrics.caption))
                    .lineSpacing(Design.lineSpacing(size: metrics.caption, lineHeight: metrics.captionLineHeight))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color(theme.ink3))
            }
            .padding(.horizontal, 46)

            Spacer(minLength: 0)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(theme.paper))
    }
}
