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
    @State private var passwordPrompt: ConnectionProfile?
    @State private var typedPassword = ""
    /// A failure screen can send the user to the profile that needs changing;
    /// the editor opens once the terminal screen is gone.
    @State private var editRequest: ConnectionProfile?

    var body: some View {
        VStack(spacing: 0) {
            header

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if !sessions.sessions.isEmpty {
                        SectionHeader(title: "Active", theme: theme)
                            .padding(.top, 6)
                            .padding(.bottom, 9)

                        ForEach(sessions.sessions) { session in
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
                        .padding(.bottom, 20)

                    SectionHeader(title: "App", theme: theme)
                        .padding(.bottom, 9)

                    settingsRow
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
        .task {
            sessions.refreshPreviews()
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
                // A magnifier that opens the keys screen, which is what the design
                // draws and where its own button goes. The glyph and the
                // destination disagree in the design too; the label is what
                // VoiceOver reads, so the label is the honest one.
                Button {
                    showingKnownHosts = true
                } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(Color(theme.ink2))
                        .frame(width: 44, height: 44)
                        .background(Color(theme.keyGrad), in: Circle())
                }
                .accessibilityLabel("Keys and credentials")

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

    // MARK: Hosts

    private var hosts: some View {
        DesignCard(theme: theme, padding: EdgeInsets()) {
            VStack(spacing: 0) {
                if profiles.profiles.isEmpty {
                    DesignRow(theme: theme, minHeight: 56, padding: EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14)) {
                        Text("No hosts yet.")
                            .font(Design.text(14))
                            .foregroundStyle(Color(theme.ink3))
                    }
                }

                ForEach(Array(profiles.profiles.enumerated()), id: \.element.id) { index, profile in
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

    /// The design's home screen has no way into settings — the prototype reaches
    /// that screen from its own jump panel, outside the phone. One row at the foot
    /// of the scroll, in the shapes the rest of the screen already uses.
    private var settingsRow: some View {
        DesignCard(theme: theme, cornerRadius: 13, padding: EdgeInsets()) {
            Button {
                showingSettings = true
            } label: {
                DesignRow(theme: theme, minHeight: 50, spacing: 10) {
                    Text("Settings")
                        .font(Design.text(13.5))
                        .foregroundStyle(Color(theme.ink))
                    Spacer(minLength: 0)
                    Text("›")
                        .font(Design.text(15))
                        .foregroundStyle(Color(theme.ink3))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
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
        guard stored.password.isEmpty else {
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
                Text("tmux")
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
