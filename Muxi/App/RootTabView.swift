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
        // The system's own floating tab bar: it draws its glass, its highlight and
        // its shadow, and insets the scroll views underneath on its own. The old
        // `safeAreaInset` that did that by hand is gone with it.
        TabView(selection: $tab) {
            Tab(value: AppTab.sessions) {
                HomeView(theme: theme, editedProfile: $editedProfile)
            } label: {
                slotLabel(.sessions)
            }
            // The design's `--warn` dot means a session is waiting on the user. The
            // system badge is a count, not a dot, and a count says strictly more
            // than the dot did; SwiftUI hides it at zero, so no branch is needed.
            .badge(sessions.sessions.count(where: \.isAwaitingInput))

            Tab(value: AppTab.snippets) {
                SnippetsView(theme: theme)
            } label: {
                slotLabel(.snippets)
            }

            Tab(value: AppTab.files) {
                FilesView(theme: theme)
            } label: {
                slotLabel(.files)
            }

            Tab(value: AppTab.settings) {
                NavigationStack(path: $settingsPath) {
                    SettingsView(theme: theme)
                        .navigationDestination(for: SettingsRoute.self) { route in
                            switch route {
                            case .keys:
                                KnownHostsView(theme: theme)
                                    .environmentObject(profiles)
                            case .font:
                                FontSettingsView(theme: theme)
                            }
                        }
                }
            } label: {
                slotLabel(.settings)
            }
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

    /// The design's own glyphs, handed to the system bar.
    ///
    /// A tab label's icon has to be an `Image`: the bar renders it as a template
    /// through UIKit, and a drawn SwiftUI view handed to it silently disappears,
    /// leaving the labels alone in the bar. `DesignIcon` is therefore rasterised
    /// once and passed as a template image, so the system still owns the tint for
    /// the selected and unselected states.
    private func slotLabel(_ tab: AppTab) -> some View {
        Label {
            Text(localized: tab.title)
        } icon: {
            Image(uiImage: AppTab.barIcon(tab.glyph))
        }
    }
}

extension AppTab {
    /// Rasterised at the design's 21 points with its 1.9 stroke. Cached because a
    /// tab label is rebuilt on every selection change and `ImageRenderer` is not
    /// cheap enough to run four times a tap.
    @MainActor private static var icons: [DesignIcon.Glyph: UIImage] = [:]

    @MainActor static func barIcon(_ glyph: DesignIcon.Glyph) -> UIImage {
        if let cached = icons[glyph] { return cached }
        let renderer = ImageRenderer(
            content: DesignIcon(glyph: glyph, size: 21, strokeWidth: 1.9, color: .black)
        )
        renderer.scale = UIScreen.main.scale
        let image = (renderer.uiImage ?? UIImage()).withRenderingMode(.alwaysTemplate)
        icons[glyph] = image
        return image
    }
}
