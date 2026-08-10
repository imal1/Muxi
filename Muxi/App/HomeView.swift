import SwiftUI

/// Organised around sessions rather than hosts: returning to a live shell
/// matters more than dialling a cold machine.
///
/// A scroll of free-standing cards, not a `List`. The design's session card carries
/// a status dot, a transport chip, a latency sparkline, a coloured preview and a
/// footer, none of which survive a system grouped list's insets and separators.
struct HomeView: View {
    let theme: TerminalTheme

    @EnvironmentObject private var profiles: ProfileStore
    @EnvironmentObject private var sessions: SessionStore
    @State private var editedProfile: ConnectionProfile?
    @State private var openSession: TerminalSession?
    @State private var showingSettings = false
    @State private var showingKnownHosts = false
    @State private var searching = false
    @State private var query = ""
    @FocusState private var searchFocused: Bool
    @State private var passwordPrompt: ConnectionProfile?
    @State private var typedPassword = ""
    /// A failure screen can send the user to the profile that needs changing;
    /// the editor opens once the terminal screen is gone.
    @State private var editRequest: ConnectionProfile?

    var body: some View {
        VStack(spacing: 0) {
            header

            if searching {
                searchField
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if !shownSessions.isEmpty {
                        SectionHeader(title: "Active", theme: theme)
                            .padding(.top, 6)
                            .padding(.bottom, 9)

                        ForEach(shownSessions) { session in
                            Button {
                                open(session)
                            } label: {
                                SessionCard(session: session, theme: theme)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button("Close", role: .destructive) {
                                    sessions.close(session)
                                }
                            }
                            .padding(.bottom, 10)
                        }
                        .padding(.bottom, 12)
                    }

                    SectionHeader(title: "Hosts", theme: theme)
                        .padding(.bottom, 9)

                    hosts

                    // Searching narrows the two lists that hold what was searched
                    // for; the app's own doors are not results, so they go away.
                    if !searching {
                        appButtons
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
        }
        .background(Color(theme.paper))
        .sheet(item: $editedProfile) { profile in
            ProfileEditorView(profile: profile, theme: theme) { edited in
                profiles.save(edited)
            }
        }
        // Full-screen, not sheets: the design reaches both with a back control to
        // Sessions rather than a card that slides up.
        .fullScreenCover(isPresented: $showingSettings) {
            SettingsView(theme: theme)
        }
        .fullScreenCover(isPresented: $showingKnownHosts) {
            KnownHostsView(theme: theme)
                .environmentObject(profiles)
        }
        .fullScreenCover(item: $openSession) {
            if let requested = editRequest {
                editRequest = nil
                editedProfile = requested
            }
        } content: { session in
            TerminalScreen(session: session, editRequest: $editRequest)
                .environmentObject(sessions)
                .environmentObject(profiles)
        }
        // Keyed on the terminal being open, so leaving it refreshes the cards the
        // user is looking at again. A plain `.task` runs once and never notices
        // that the session it described has since connected.
        .task(id: openSession?.id) {
            await sessions.refreshPreviews()
        }
        .alert("Password", isPresented: passwordPromptBinding) {
            SecureField("Password", text: $typedPassword)
            Button("Cancel", role: .cancel) {
                passwordPrompt = nil
                typedPassword = ""
            }
            Button("Connect") {
                guard var profile = passwordPrompt else { return }
                profile.password = typedPassword
                profiles.rememberPassword(typedPassword, for: profile)
                passwordPrompt = nil
                typedPassword = ""
                launch(profile)
            }
        } message: {
            Text("Passwords are not stored on disk, so they are asked for once per launch.")
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Sessions")
                    .font(Design.text(27, .semibold))
                    .tracking(-27 * 0.015)
                    .foregroundStyle(Color(theme.ink))
                Text(meta)
                    .font(Design.mono(12))
                    .foregroundStyle(Color(theme.ink3))
                    .padding(.top, 5)
            }

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                // The design draws a magnifier here and wires it to its keys
                // screen, which a magnifier does not mean anywhere else. It
                // searches; the keys screen keeps its own row further down.
                Button {
                    searching.toggle()
                    if searching {
                        searchFocused = true
                    } else {
                        query = ""
                    }
                } label: {
                    Image(systemName: searching ? "xmark" : "magnifyingglass")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(Color(searching ? theme.ink : theme.ink2))
                        .frame(width: 44, height: 44)
                        .background(Color(theme.keyGrad), in: Circle())
                }
                .accessibilityLabel(searching ? "Close search" : "Search")

                Button {
                    editedProfile = ConnectionProfile(host: "", port: 22, username: "", password: "")
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(Color(theme.paper))
                        .frame(width: 44, height: 44)
                        .background(Color(theme.accent), in: Circle())
                }
                .accessibilityLabel("New host")
            }
        }
        .padding(.top, 2)
        .padding(.horizontal, 18)
        .padding(.bottom, 12)
    }

    private var meta: String {
        let live = sessions.sessions.filter { $0.state.isLive }.count
        let hosts = profiles.profiles.count
        return "\(live) active · \(hosts) host\(hosts == 1 ? "" : "s")"
    }

    // MARK: Search

    /// One field over both lists. A session is its profile, so the same match
    /// finds a live shell and the host it was dialled from.
    private var searchField: some View {
        SunkenBlock(theme: theme, fontSize: 13.5) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color(theme.ink3))
                TextField("Search sessions and hosts", text: $query)
                    .focused($searchFocused)
                    .foregroundStyle(Color(theme.ink))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
            }
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 12)
    }

    private var shownSessions: [TerminalSession] {
        guard searching else { return sessions.sessions }
        return sessions.sessions.filter { $0.profile.matches(query) }
    }

    private var shownProfiles: [ConnectionProfile] {
        guard searching else { return profiles.profiles }
        return profiles.profiles.filter { $0.matches(query) }
    }

    // MARK: Hosts

    private var hosts: some View {
        DesignCard(theme: theme, padding: EdgeInsets()) {
            VStack(spacing: 0) {
                if shownProfiles.isEmpty {
                    DesignRow(theme: theme, minHeight: 56, padding: EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14)) {
                        Text(searching ? "No host matches." : "No hosts yet.")
                            .font(Design.text(14))
                            .foregroundStyle(Color(theme.ink3))
                    }
                }

                ForEach(Array(shownProfiles.enumerated()), id: \.element.id) { index, profile in
                    if index > 0 {
                        DesignHairline(theme: theme)
                    }
                    Button {
                        start(profile)
                    } label: {
                        ProfileRow(profile: profile, theme: theme)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button("Edit") { editedProfile = profile }
                        Button("Delete", role: .destructive) { profiles.delete(profile) }
                    }
                }
            }
        }
    }

    /// `display:flex; gap:8px; padding:22px 0 4px` at the foot of the scroll, under
    /// the hosts card and with no section header of its own.
    private var appButtons: some View {
        HStack(spacing: 8) {
            appButton("Settings", glyph: .settings) { showingSettings = true }
            appButton("Keys", glyph: .keys) { showingKnownHosts = true }
        }
        .padding(.top, 22)
        .padding(.bottom, 4)
    }

    /// `flex:1; min-height:46px; padding:0 12px; border:1px solid var(--rule);
    /// background:var(--surface); border-radius:12px`, a 16pt icon in `--ink2` and a
    /// 13pt medium label in `--ink`. No card shadow: the design gives these a border
    /// and nothing else.
    private func appButton(
        _ title: String,
        glyph: DesignIcon.Glyph,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                DesignIcon(glyph: glyph, color: Color(theme.ink2))
                Text(title)
                    .font(Design.text(13, .medium))
                    .foregroundStyle(Color(theme.ink))
                Spacer(minLength: 0)
            }
        }
        .buttonStyle(AppButtonStyle(theme: theme))
    }

    private var passwordPromptBinding: Binding<Bool> {
        Binding(
            get: { passwordPrompt != nil },
            set: { if !$0 { passwordPrompt = nil } }
        )
    }

    private func start(_ profile: ConnectionProfile) {
        guard let stored = profiles.profiles.first(where: { $0.id == profile.id }) else {
            launch(profile)
            return
        }
        // A profile that signs with a key has no password to ask for.
        guard stored.credential == .password, stored.password.isEmpty else {
            launch(stored)
            return
        }
        if let development = DevelopmentPassword.value {
            var profile = stored
            profile.password = development
            profiles.rememberPassword(development, for: profile)
            launch(profile)
        } else {
            passwordPrompt = stored
        }
    }

    private func launch(_ profile: ConnectionProfile) {
        openSession = sessions.start(profile)
    }

    private func open(_ session: TerminalSession) {
        sessions.displayed = session.id
        openSession = session
    }
}

/// A debug build run against a test host asks for the same password on every
/// launch, which is most of the cost of trying a change. A file beside the
/// sources, ignored by git and read by no release build, answers for it.
///
/// Nothing else in the app keeps a password on disk, and this one is in the
/// clear. It is for a throwaway test host and nothing else.
private enum DevelopmentPassword {
    static var value: String? {
#if DEBUG
        let repository = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let file = repository.appendingPathComponent(".muxi-dev-password")
        guard let contents = try? String(contentsOf: file, encoding: .utf8) else { return nil }
        let password = contents.trimmingCharacters(in: .whitespacesAndNewlines)
        return password.isEmpty ? nil : password
#else
        nil
#endif
    }
}

/// `min-height:46px; padding:0 12px; border:1px solid var(--rule); border-radius:12px`
/// on `--surface`, and the design's `style-hover` takes it to `--sunken` — which is
/// what a press is on a screen with no pointer to hover with.
private struct AppButtonStyle: ButtonStyle {
    let theme: TerminalTheme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(Color(configuration.isPressed ? theme.sunken : theme.surface))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color(theme.rule), lineWidth: 1)
            )
            .contentShape(Rectangle())
            .animation(.easeInOut(duration: 0.08), value: configuration.isPressed)
    }
}

private struct SessionCard: View {
    @ObservedObject var session: TerminalSession
    let theme: TerminalTheme

    var body: some View {
        DesignCard(theme: theme) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color(session.state.isLive ? theme.accent : theme.ink3))
                        .frame(width: 7, height: 7)
                        // `box-shadow:0 0 0 3px var(--accentSoft)` is a ring, not a blur.
                        .overlay(
                            Circle()
                                .strokeBorder(Color(theme.accentSoft), lineWidth: 3)
                                .frame(width: 13, height: 13)
                        )
                        .accessibilityLabel(session.state.label)

                    Text(session.profile.title)
                        .font(Design.text(15, .semibold))
                        .tracking(-15 * 0.01)
                        .foregroundStyle(Color(theme.ink))
                        .lineLimit(1)

                    DesignChip(text: session.profile.transportKind.label.lowercased(), theme: theme)

                    Spacer(minLength: 8)

                    LatencyBars(samples: session.latencySamples, theme: theme)
                }
                .padding(.bottom, 10)

                SessionPreview(lines: session.preview, theme: theme)

                footer
                    .padding(.top, 10)
            }
        }
        // Without this the gaps between the labels are dead, and a tap has to
        // find drawn text.
        .contentShape(Rectangle())
        .task {
            session.refreshPreview()
        }
    }

    private var footer: some View {
        HStack(spacing: 7) {
            if session.profile.attachesTmux {
                // The window count is absent until tmux has answered, so the
                // marker reads as much as is known rather than waiting to be
                // complete.
                Text(tmuxLabel)
                    .font(Design.mono(11))
                    .foregroundStyle(Color(theme.ink3))
                divider
            }

            if let duration = session.connectionDurationLabel {
                Text(duration)
                    .font(Design.mono(11))
                    .foregroundStyle(Color(theme.ink3))
            }

            if session.isAwaitingInput {
                if session.connectionDurationLabel != nil {
                    divider
                }
                Text("awaiting input")
                    .font(Design.mono(11))
                    .foregroundStyle(Color(theme.warn))
            }

            Spacer(minLength: 8)

            Text("Back to session ›")
                .font(Design.text(11.5, .semibold))
                .foregroundStyle(Color(theme.accent))
        }
    }

    private var tmuxLabel: String {
        guard let windows = session.tmuxWindows else { return "tmux: \(session.profile.tmuxSession)" }
        return "tmux: \(session.profile.tmuxSession) · \(windows) window\(windows == 1 ? "" : "s")"
    }

    private var divider: some View {
        Rectangle()
            .fill(Color(theme.rule))
            .frame(width: 1, height: 10)
    }
}

/// The real tail of the session's own output, so a session is recognised rather
/// than read — in the session's own colours, which is how the design draws it.
struct SessionPreview: View {
    let lines: [PreviewLine]
    let theme: TerminalTheme
    /// The home card is `11px/1.55` on `--sunken`; the grid tile is `8.5px/1.5` on
    /// `--termbg`. Same block, different metrics.
    var lineLimit = 3
    var fontSize: CGFloat = 11
    var lineHeight: CGFloat = 1.55
    var background: UIColor?
    var cornerRadius: CGFloat = 9
    var verticalPadding: CGFloat = 9
    var horizontalPadding: CGFloat = 10
    var showsCaret = true

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            let shown = Array(lines.suffix(lineLimit).enumerated())
            ForEach(shown, id: \.offset) { index, line in
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text(attributed(line))
                        .lineLimit(1)
                        .truncationMode(.tail)
                    if showsCaret, index == shown.count - 1 {
                        BlinkingCaret(theme: theme)
                            .padding(.leading, 2)
                            .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 2 }
                    }
                    Spacer(minLength: 0)
                }
                .frame(height: fontSize * lineHeight)
            }
        }
        .font(Design.mono(fontSize))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, verticalPadding)
        .padding(.horizontal, horizontalPadding)
        .background(
            Color(background ?? theme.sunken),
            in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        )
    }

    private func attributed(_ line: PreviewLine) -> AttributedString {
        var result = AttributedString()
        for run in line.runs {
            var piece = AttributedString(run.text)
            piece.foregroundColor = Color(theme.color(run.color))
            result.append(piece)
        }
        return result
    }
}
