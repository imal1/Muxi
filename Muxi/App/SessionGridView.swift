import SwiftUI

/// Every session as a tile with a miniature of its own output, so switching is
/// recognition rather than reading.
///
/// It drops from the top of the terminal rather than covering it: a sheet takes the
/// whole screen and loses the session you are switching away from, which is exactly
/// the context that makes a tile recognisable.
struct SessionGridView: View {
    let theme: TerminalTheme
    let onSelect: (TerminalSession) -> Void
    let onDone: () -> Void

    @EnvironmentObject private var sessions: SessionStore
    @EnvironmentObject private var profiles: ProfileStore
    @Environment(\.languageMetrics) private var metrics
    @State private var startingNew = false
    @State private var risen = false

    private let columns = [GridItem(.flexible(), spacing: 9), GridItem(.flexible(), spacing: 9)]

    var body: some View {
        ZStack(alignment: .top) {
            Color(red: 20 / 255, green: 18 / 255, blue: 15 / 255, opacity: 0.5)
                .background(.ultraThinMaterial)
                .ignoresSafeArea()
                .onTapGesture(perform: onDone)

            panel
                .padding(.top, 62)
                .opacity(risen ? 1 : 0)
                .offset(y: risen ? 0 : 5)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.22)) { risen = true }
        }
        .sheet(isPresented: $startingNew) {
            NewSessionPicker(theme: theme) { profile in
                startingNew = false
                let session = sessions.start(profile)
                onSelect(session)
            }
            .environmentObject(profiles)
        }
        .task {
            await sessions.refreshPreviews()
        }
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text("SESSIONS · \(sessions.sessions.count)")
                    .font(Design.mono(11, .semibold))
                    .tracking(11 * 0.1)
                    .foregroundStyle(Color(theme.ink3))
                Spacer(minLength: 0)
                Button("Done", action: onDone)
                    .font(Design.text(metrics.segment, .medium))
                    .foregroundStyle(Color(theme.accent))
                    .padding(6)
            }
            .padding(.bottom, 12)

            LazyVGrid(columns: columns, spacing: 9) {
                ForEach(sessions.sessions) { session in
                    Button {
                        onSelect(session)
                    } label: {
                        SessionTile(
                            session: session,
                            theme: theme,
                            active: sessions.displayed == session.id
                        )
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
                    VStack(spacing: 5) {
                        Text(verbatim: "+")
                            .font(.system(size: 22, weight: .light))
                        Text("New session")
                            .font(Design.text(metrics.sub, .medium))
                    }
                    .foregroundStyle(Color(theme.ink3))
                    .frame(maxWidth: .infinity, minHeight: 98)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color(theme.rule2), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 14)
        .padding(.horizontal, 16)
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity)
        .background(Color(theme.paper))
        .clipShape(
            .rect(topLeadingRadius: 0, bottomLeadingRadius: 22, bottomTrailingRadius: 22, topTrailingRadius: 0)
        )
        .shadow(color: .black.opacity(0.25), radius: 25, x: 0, y: 20)
    }
}

private struct SessionTile: View {
    @ObservedObject var session: TerminalSession
    let theme: TerminalTheme
    let active: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 5) {
                Circle()
                    .fill(Color(session.state == .disconnected ? theme.ink3 : theme.accent))
                    .frame(width: 5, height: 5)
                    .accessibilityLabel(Text(localized: session.state.label))

                Text(verbatim: session.profile.title)
                    .font(Design.mono(11.5, .medium))
                    .foregroundStyle(Color(theme.ink))
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: 0)

                if session.isAwaitingInput {
                    // Marked here rather than interrupting with a notification.
                    Text(verbatim: "1")
                        .font(Design.mono(10))
                        .foregroundStyle(Color(theme.warn))
                        .accessibilityLabel("Waiting for input")
                }
            }
            .padding(.vertical, 7)
            .padding(.horizontal, 9)

            DesignHairline(theme: theme)

            SessionPreview(
                lines: session.preview,
                theme: theme,
                lineLimit: 4,
                fontSize: 8.5,
                lineHeight: 1.5,
                background: theme.termbg,
                cornerRadius: 0,
                verticalPadding: 6,
                horizontalPadding: 8,
                showsCaret: false
            )
            .frame(height: 70, alignment: .top)
            .clipped()
            .opacity(session.state == .disconnected ? 0.5 : 1)
        }
        .background(Color(theme.surface))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color(active ? theme.accent : theme.rule), lineWidth: active ? 1.5 : 1)
        )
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
        VStack(spacing: 0) {
            ScreenHeader(
                title: "Start a session",
                backTitle: "Cancel",
                theme: theme,
                back: { dismiss() }
            )

            ScrollView {
                DesignCard(theme: theme, padding: EdgeInsets()) {
                    VStack(spacing: 0) {
                        ForEach(Array(profiles.profiles.enumerated()), id: \.element.id) { index, profile in
                            if index > 0 {
                                DesignHairline(theme: theme)
                            }
                            Button {
                                onPick(profile)
                            } label: {
                                ProfileRow(profile: profile, theme: theme)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
        }
        .background(Color(theme.paper))
    }
}
