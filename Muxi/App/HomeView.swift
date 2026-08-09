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
    /// A failure screen can send the user to the profile that needs changing;
    /// the editor opens once the terminal screen is gone.
    @State private var editRequest: ConnectionProfile?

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
                                    // Without this the gaps between the labels are
                                    // dead, and a tap has to find drawn text.
                                    .contentShape(Rectangle())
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
                ProfileEditorView(profile: profile, theme: theme) { edited in
                    profiles.save(edited)
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView(theme: theme)
            }
            .sheet(isPresented: $showingKnownHosts) {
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
                if let duration = session.connectionDurationLabel {
                    Label(duration, systemImage: "clock")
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
        .background(Color(theme.sunken), in: RoundedRectangle(cornerRadius: 6))
    }
}
