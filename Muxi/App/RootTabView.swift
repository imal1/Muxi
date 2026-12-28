import SwiftUI

/// The slots the design draws along the bottom.
///
/// Settings is not one of them. It is the whole app's, not a place beside the
/// three lists, so it is raised from the front door one layer above them instead
/// (ADR-0007) — and the keys screen and the font picker are pushed inside it,
/// which is where the design reaches them from.
enum AppTab: String, CaseIterable, Identifiable {
    case sessions
    case snippets
    case files
    /// Not a place of its own in the design's pills: the magnifier is drawn
    /// as a pill of its own beside them, and only the system's search role puts
    /// it there — the bar shrinks by exactly the width the pill takes. What the
    /// role does *not* do is open a sheet, so this slot is never really selected:
    /// `body` sends the selection back and raises the sheet instead.
    case search

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sessions: return "Sessions"
        case .snippets: return "Snippets"
        case .files: return "Files"
        case .search: return "Search"
        }
    }

    /// SF Symbols, not the design's own glyphs. A tab bar icon is the system's
    /// to draw: it is the symbol that morphs with the selection indicator, that
    /// follows the bar when it shrinks on scroll, and that carries the weight and
    /// optical size the bar asks for. A bitmap rasterised at one size does none of
    /// those, and the design's glyphs are already SF Symbols in all but origin.
    var symbol: String {
        switch self {
        case .sessions: return "terminal"
        case .snippets: return "curlybraces"
        case .files: return "folder"
        case .search: return "magnifyingglass"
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

    @Environment(ProfileStore.self) private var profiles
    @Environment(SessionStore.self) private var sessions
    @Environment(RunbookStore.self) private var runbooks

    /// The selection, and the two sheets below, are the root's: the front door is
    /// a sibling of this view and raises the same two.
    @Binding var tab: AppTab
    @Binding var showSettings: Bool
    @Binding var editedProfile: ConnectionProfile?

    @State private var settingsPath: [SettingsRoute] = []
    /// A failure screen can send the user to the profile that needs changing; the
    /// editor opens once the terminal is gone, which is why it is held here rather
    /// than opened from under the cover.
    @State private var editRequest: ConnectionProfile?
    /// The toolbar's last slot asks for the Snippets tab, which is behind the
    /// terminal. Like `editRequest`, it is honoured once the cover is gone.
    @State private var snippetsRequest = false
    /// Set when a host-key mismatch asks to open Known hosts once the terminal closes.
    @State private var knownHostsRequest = false
    /// The search sheet's field is the system's; the query it holds is the app's,
    /// so it lives here rather than inside the list that reads it.
    @State private var searchQuery = ""
    @State private var isSearching = false
    /// The field's own presentation, which is what focuses it. Raising the sheet
    /// is not the same thing as putting the cursor in the field, and tapping a
    /// magnifier is asking for both.
    @State private var searchPresented = false

    var body: some View {
        @Bindable var sessions = sessions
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

            Tab(value: AppTab.search, role: .search) {
                // Never shown. The selection is turned away in `onChange` before
                // this can appear, because what the magnifier opens is the sheet.
                Color.clear
            } label: {
                slotLabel(.search)
            }
        }
        // Without this the bar turns itself into a search field on the tap, which
        // is the one thing this slot is not for.
        .tabViewSearchActivation(.searchTabSelection)
        .onChange(of: tab) { previous, selected in
            guard selected == .search else { return }
            tab = previous
            isSearching = true
        }
        .sheet(isPresented: $isSearching) { searchSheet }
        .sheet(isPresented: $showSettings, onDismiss: { settingsPath = [] }) { settingsSheet }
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
            if knownHostsRequest {
                knownHostsRequest = false
                settingsPath = [.keys]
                showSettings = true
            }
        } content: { session in
            TerminalScreen(
                session: session,
                editRequest: $editRequest,
                snippetsRequest: $snippetsRequest,
                knownHostsRequest: $knownHostsRequest
            )
                .environment(sessions)
                .environment(profiles)
                .environment(runbooks)
        }
        // Keyed on the terminal being open, so leaving it refreshes the cards the
        // user is looking at again. A plain `.task` runs once and never notices
        // that the session it described has since connected.
        .task(id: sessions.presented?.id) {
            await sessions.refreshPreviews()
        }
    }

    private func slotLabel(_ tab: AppTab) -> some View {
        Label {
            Text(localized: tab.title)
        } icon: {
            Image(systemName: tab.symbol)
        }
    }

    /// The whole of Settings, raised rather than pushed. The keys screen and the
    /// font picker are still pushed inside it, so `dismiss` stays a pop for them.
    private var settingsSheet: some View {
        NavigationStack(path: $settingsPath) {
            SettingsView(theme: theme)
                .navigationDestination(for: SettingsRoute.self) { route in
                    switch route {
                    case .keys:
                        KnownHostsView(theme: theme)
                            .environment(profiles)
                            .toolbar {
                                ToolbarItem(placement: .confirmationAction) {
                                    Button("Done") { showSettings = false }
                                }
                            }
                    case .font:
                        FontSettingsView(theme: theme)
                    }
                }
        }
    }

    // MARK: Search

    /// The Sessions list again, filtered. A session is its profile, so one query
    /// finds a live shell and the host it was dialled from, and there is nothing
    /// else on that screen to search.
    private var searchSheet: some View {
        NavigationStack {
            HomeView(theme: theme, editedProfile: $editedProfile, search: $searchQuery)
                .searchable(text: $searchQuery, isPresented: $searchPresented, prompt: Text("Search sessions and hosts"))
                .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear { searchPresented = true }
        // Cancelling the field is cancelling the search, and there is nothing
        // behind the field worth staying for.
        .onChange(of: searchPresented) { _, presented in
            if !presented { isSearching = false }
        }
        // The terminal and the editor are presented by the root, and a sheet
        // cannot put either over itself. This one steps aside; the root's own
        // presentation picks the session up once it has.
        .onChange(of: sessions.presented?.id) { _, opened in
            if opened != nil { isSearching = false }
        }
        .onChange(of: editedProfile?.id) { _, edited in
            if edited != nil { isSearching = false }
        }
    }
}

