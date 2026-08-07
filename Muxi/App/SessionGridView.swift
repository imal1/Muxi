import SwiftUI

/// Every session as a tile with a miniature of its own output, so switching is
/// recognition rather than reading.
struct SessionGridView: View {
    let theme: TerminalTheme
    let onSelect: (TerminalSession) -> Void

    @EnvironmentObject private var sessions: SessionStore
    @EnvironmentObject private var profiles: ProfileStore
    @Environment(\.dismiss) private var dismiss
    @State private var startingNew = false

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(sessions.sessions) { session in
                        Button {
                            onSelect(session)
                            dismiss()
                        } label: {
                            SessionTile(session: session, theme: theme)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("Close", role: .destructive) {
                                sessions.close(session)
                            }
                        }
                    }

                    Button {
                        startingNew = true
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: "plus")
                            Text("New session").font(.caption)
                        }
                        .frame(maxWidth: .infinity, minHeight: 120)
                        .background(Color(theme.chrome), in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
                .padding(12)
            }
            .navigationTitle("Sessions")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $startingNew) {
                NewSessionPicker(theme: theme) { profile in
                    startingNew = false
                    let session = sessions.start(profile)
                    onSelect(session)
                    dismiss()
                }
                .environmentObject(profiles)
            }
            .task {
                sessions.refreshPreviews()
            }
        }
    }
}

private struct SessionTile: View {
    @ObservedObject var session: TerminalSession
    let theme: TerminalTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(session.profile.title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                Spacer()
                if session.state == .disconnected {
                    Image(systemName: "bolt.slash")
                        .font(.caption2)
                        .foregroundStyle(Color(theme.dimForeground))
                }
                if session.isAwaitingInput {
                    // Marked here rather than interrupting with a notification.
                    Circle()
                        .fill(Color(theme.accent))
                        .frame(width: 6, height: 6)
                        .accessibilityLabel("Waiting for input")
                }
            }

            SessionPreview(lines: session.preview, theme: theme, lineLimit: 5)
                .opacity(session.state == .disconnected ? 0.5 : 1)
        }
        .padding(8)
        .frame(minHeight: 120, alignment: .top)
        .background(Color(theme.chrome), in: RoundedRectangle(cornerRadius: 10))
        .task {
            session.refreshPreview()
        }
    }
}

private struct NewSessionPicker: View {
    let theme: TerminalTheme
    let onPick: (ConnectionProfile) -> Void

    @EnvironmentObject private var profiles: ProfileStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(profiles.profiles) { profile in
                Button {
                    onPick(profile)
                } label: {
                    VStack(alignment: .leading) {
                        Text(profile.title)
                        Text(profile.subtitle)
                            .font(.caption)
                            .foregroundStyle(Color(theme.dimForeground))
                    }
                }
                .buttonStyle(.plain)
            }
            .navigationTitle("Start a session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
