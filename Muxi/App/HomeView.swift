import SwiftUI

/// Organised around sessions rather than hosts: returning to a live shell
/// matters more than dialling a cold machine.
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

    var body: some View {
        NavigationStack {
            List {
                if !sessions.sessions.isEmpty {
                    Section("Sessions") {
                        ForEach(sessions.sessions) { session in
                            Button {
                                open(session)
                            } label: {
                                SessionCard(session: session, theme: theme)
                            }
                            .buttonStyle(.plain)
                            .swipeActions {
                                Button("Close", role: .destructive) {
                                    sessions.close(session)
                                }
                            }
                        }
                    }
                }

                Section("Hosts") {
                    ForEach(profiles.profiles) { profile in
                        Button {
                            start(profile)
                        } label: {
                            ProfileRow(profile: profile, theme: theme)
                        }
                        .buttonStyle(.plain)
                        .swipeActions {
                            Button("Delete", role: .destructive) {
                                profiles.delete(profile)
                            }
                            Button("Edit") {
                                editedProfile = profile
                            }
                        }
                    }

                    if profiles.profiles.isEmpty {
                        Text("No hosts yet.")
                            .foregroundStyle(Color(theme.dimForeground))
                    }
                }
            }
            .navigationTitle("Muxi")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button("Settings") { showingSettings = true }
                        Button("Known hosts") { showingKnownHosts = true }
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        editedProfile = ConnectionProfile(host: "", port: 22, username: "", password: "")
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(item: $editedProfile) { profile in
                ProfileEditorView(profile: profile) { edited in
                    profiles.save(edited)
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView(theme: theme)
            }
            .sheet(isPresented: $showingKnownHosts) {
                KnownHostsView(theme: theme)
            }
            .fullScreenCover(item: $openSession) { session in
                TerminalScreen(session: session)
                    .environmentObject(sessions)
                    .environmentObject(profiles)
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
            .task {
                sessions.refreshPreviews()
            }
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
        if stored.password.isEmpty {
            passwordPrompt = stored
        } else {
            launch(stored)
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

private struct SessionCard: View {
    @ObservedObject var session: TerminalSession
    let theme: TerminalTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(session.profile.title)
                    .font(.headline)
                Spacer()
                Text(session.state.label)
                    .font(.caption)
                    .foregroundStyle(Color(session.state.isLive ? theme.accent : theme.dimForeground))
            }

            SessionPreview(lines: session.preview, theme: theme)

            HStack(spacing: 10) {
                Label(session.profile.transportKind.label, systemImage: "network")
                if let duration = session.connectionDuration {
                    Label(Self.duration(duration), systemImage: "clock")
                }
            }
            .font(.caption2)
            .foregroundStyle(Color(theme.dimForeground))
        }
        .padding(.vertical, 4)
        .task {
            session.refreshPreview()
        }
    }

    private static func duration(_ interval: TimeInterval) -> String {
        let seconds = Int(interval)
        if seconds < 60 { return "\(seconds)s" }
        if seconds < 3600 { return "\(seconds / 60)m" }
        return "\(seconds / 3600)h \((seconds % 3600) / 60)m"
    }
}

/// The real tail of the session's own output, so a session is recognised rather
/// than read.
struct SessionPreview: View {
    let lines: [String]
    let theme: TerminalTheme
    var lineLimit = 4

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            ForEach(Array(lines.suffix(lineLimit).enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(.system(size: 10, design: .monospaced))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .foregroundStyle(Color(theme.dimForeground))
        .padding(6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(theme.chrome), in: RoundedRectangle(cornerRadius: 6))
    }
}

private struct ProfileRow: View {
    let profile: ConnectionProfile
    let theme: TerminalTheme

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(profile.title)
                Text(profile.subtitle)
                    .font(.caption)
                    .foregroundStyle(Color(theme.dimForeground))
            }
            Spacer()
            if profile.lastAttemptFailed {
                Label("Failed", systemImage: "exclamationmark.triangle")
                    .labelStyle(.iconOnly)
                    .foregroundStyle(Color(theme.palette[1]))
                    .accessibilityLabel("Last attempt failed")
            }
        }
    }
}
