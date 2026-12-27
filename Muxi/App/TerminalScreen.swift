import SwiftUI

/// Nothing floats over terminal text: the bar, the toolbar and the drawer are
/// siblings of the terminal, so it gives up height for them.
struct TerminalScreen: View {
    /// Which session is on screen. Switching from the grid changes this rather
    /// than pushing another screen.
    @State private var session: TerminalSession
    /// Set when a failure sends the user to the profile that needs changing;
    /// the home screen opens the editor once this screen is gone.
    @Binding var editRequest: ConnectionProfile?
    /// Set when the toolbar's last slot is tapped; the root switches tabs once
    /// this screen is gone.
    @Binding var snippetsRequest: Bool

    @EnvironmentObject private var sessions: SessionStore
    @EnvironmentObject private var profiles: ProfileStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var systemColorScheme
    @AppStorage(SettingsKey.theme) private var themeChoice = SettingsDefault.theme
    @AppStorage(SettingsKey.fontFace) private var fontFace = SettingsDefault.fontFace
    @AppStorage(SettingsKey.fontSize) private var fontSize = SettingsDefault.fontSize
    @AppStorage(SettingsKey.stickyModifiers) private var stickyModifiers = SettingsDefault.stickyModifiers
    @AppStorage(SettingsKey.optionAsMeta) private var optionAsMeta = SettingsDefault.optionAsMeta

    @State private var showingGrid = false
    @State private var showingDrawer = false
    @State private var control = false
    @State private var alt = false

    init(session: TerminalSession, editRequest: Binding<ConnectionProfile?>, snippetsRequest: Binding<Bool>) {
        _session = State(initialValue: session)
        _editRequest = editRequest
        _snippetsRequest = snippetsRequest
    }

    private var theme: TerminalTheme { themeChoice.resolved(for: systemColorScheme) }

    var body: some View {
        VStack(spacing: 0) {
            TerminalTopBar(
                session: session,
                theme: theme,
                drawerOpen: showingDrawer,
                onBack: { dismiss() },
                onGrid: { showingGrid = true },
                onAI: { showingDrawer.toggle() }
            )
            // Pulled down from the top of the terminal, as well as tapped.
            .gesture(
                DragGesture(minimumDistance: 20)
                    .onEnded { drag in
                        if drag.translation.height > 20 {
                            showingGrid = true
                        }
                    }
            )

            Observing(session: session) {
                switch session.state {
                case .connecting, .idle:
                    ConnectingView(session: session, theme: theme) {
                        session.disconnect()
                        dismiss()
                    }
                case .failed(let failure):
                    FailureView(failure: failure, profile: session.profile, theme: theme) { action in
                        handle(action)
                    }
                case .connected, .disconnected:
                    terminal
                }
            }
        }
        .background(Color(theme.background))
        // A sheet at a detent rather than a full cover: the terminal being
        // switched away from stays visible behind it, which is what makes a tile
        // recognisable, and the system draws the material and the separation.
        .sheet(isPresented: $showingGrid) {
            SessionGridView(
                theme: theme,
                onSelect: { picked in
                    showingGrid = false
                    switchTo(picked)
                },
                onDone: { showingGrid = false }
            )
            .environmentObject(sessions)
            .environmentObject(profiles)
            .presentationDetents([.medium, .large])
        }
        .task(id: session.id) {
            // Tapping a disconnected session is the reconnect gesture; nothing
            // reconnects on its own except the session on screen.
            if session.state == .idle || session.state == .disconnected {
                await connect()
            }
        }
    }

    private var terminal: some View {
        VStack(spacing: 0) {
            TerminalHostView(
                session: session,
                theme: theme,
                fontFace: fontFace,
                fontSize: fontSize,
                optionAsMeta: optionAsMeta,
                control: $control,
                alt: $alt
            )
            .id(session.id)

            if session.state == .disconnected {
                Button("Reconnect") {
                    Task { await connect() }
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color(theme.accent))
                .padding(8)
                .frame(maxWidth: .infinity)
                .background(Color(theme.paper))
            }

            if showingDrawer {
                AIDrawer(theme: theme, bracketedPaste: session.bracketedPasteEnabled, send: session.write) {
                    showingDrawer = false
                }
            }

            if let runbook = session.runbook {
                RunbookBar(
                    runbook: runbook,
                    step: session.runbookStep,
                    theme: theme,
                    advance: session.advanceRunbook,
                    stop: session.stopRunbook
                )
            }

            KeyToolbar(
                theme: theme,
                stickyModifiers: stickyModifiers,
                send: session.write,
                startRunbook: session.startRunbook,
                openSnippets: {
                    snippetsRequest = true
                    dismiss()
                },
                control: $control,
                alt: $alt
            )
        }
    }

    private func switchTo(_ picked: TerminalSession) {
        sessions.displayed = picked.id
        session = picked
    }

    private func connect() async {
        await session.connect()
        profiles.recordAttempt(session.profile, failed: session.state.isFailure)
    }

    private func handle(_ action: FailureView.Action) {
        switch action {
        case .retry:
            Task { await connect() }
        case .editProfile:
            editRequest = session.profile
            dismiss()
        case .dismiss:
            dismiss()
        }
    }
}

/// The session is held in @State above so the grid can swap it, and @State does
/// not subscribe to an ObservableObject. Anything that reads the session's own
/// state goes in here, which does.
private struct Observing<Content: View>: View {
    @ObservedObject var session: TerminalSession
    @ViewBuilder var content: () -> Content

    var body: some View { content() }
}

/// A run in progress: which step is next, how many there are, and the one control
/// that writes it. It sits between the terminal and the toolbar because the
/// output it is about is directly above it.
///
/// There is no tick, cross or status anywhere on it. Whether `make test` passed
/// is on the screen above, and an app that guessed would be wrong at the moment
/// it mattered most.
private struct RunbookBar: View {
    let runbook: Runbook
    /// How many steps have been written. Also the index of the next one.
    let step: Int
    let theme: TerminalTheme
    let advance: () -> Void
    let stop: () -> Void

    @Environment(\.languageMetrics) private var metrics
    @Environment(\.locale) private var locale

    private var isFinished: Bool { step >= runbook.steps.count }

    var body: some View {
        HStack(spacing: 10) {
            Text(verbatim: "\(min(step + 1, runbook.steps.count))/\(runbook.steps.count)")
                .font(Design.mono(10.5, .semibold))
                .foregroundStyle(Color(theme.accent))
                .padding(.vertical, 4)
                .padding(.horizontal, 6)
                .background(Color(theme.accentSoft), in: RoundedRectangle(cornerRadius: 5, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: runbook.name)
                    .font(Design.text(metrics.segment, .semibold))
                    .foregroundStyle(Color(theme.ink))
                    .lineLimit(1)
                // The step is a command; only the line standing in for a finished
                // run is this app's own sentence.
                Text(verbatim: isFinished ? String(localized: "Nothing left to run", in: locale) : runbook.steps[step])
                    .font(Design.mono(11))
                    .foregroundStyle(Color(theme.ink3))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 0)

            if isFinished {
                Button("Done", action: stop)
                    .font(Design.text(metrics.segment, .semibold))
                    .foregroundStyle(Color(theme.accent))
                    .frame(minWidth: 44, minHeight: 44)
            } else {
                Button("Run step", action: advance)
                    .font(Design.text(metrics.segment, .semibold))
                    .foregroundStyle(Color(theme.paper))
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .background(Color(theme.accent), in: Capsule())

                Button(action: stop) {
                    Text(verbatim: "×")
                        .font(Design.text(17))
                        .foregroundStyle(Color(theme.ink3))
                        .frame(width: 34, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Stop runbook")
            }
        }
        .padding(.leading, 12)
        .padding(.trailing, 4)
        .frame(height: 52)
        // Glass rather than paper plus a rule, like the toolbar below it and the
        // drawer above: `--glassRule` is transparent, because what separates a
        // chrome bar from the output it sits under is the material, not a line
        // the app draws (ADR-0006).
        .glassEffect(.regular, in: .rect(cornerRadius: 0))
    }
}

private struct TerminalTopBar: View {
    @ObservedObject var session: TerminalSession
    let theme: TerminalTheme
    /// The AI control is the only one in the bar with an active state.
    let drawerOpen: Bool
    let onBack: () -> Void
    let onGrid: () -> Void
    let onAI: () -> Void

    var body: some View {
        HStack(spacing: 9) {
            Button(action: onBack) {
                Text(verbatim: "‹")
                    .font(Design.text(21))
                    .foregroundStyle(Color(theme.ink2))
                    .frame(width: 40, height: 38)
                    .padding(.bottom, 3)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back")

            // Host and path share a baseline; stacking them made the bar read as
            // two rows of chrome above the terminal.
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(verbatim: session.profile.title)
                    .font(Design.mono(13, .medium))
                    .foregroundStyle(Color(theme.ink))
                    .lineLimit(1)
                if let path = session.remoteTitle {
                    // The path is the host's, and comes out of the byte stream.
                    Text(verbatim: path)
                        .font(Design.mono(11))
                        .foregroundStyle(Color(theme.ink3))
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                Spacer(minLength: 0)
            }

            LatencyBars(samples: session.latencySamples, theme: theme, barCount: 10, maxHeight: 12)

            Button(action: onAI) {
                Text(verbatim: "AI")
                    .font(Design.mono(11, .semibold))
                    .tracking(11 * 0.06)
                    .foregroundStyle(Color(drawerOpen ? theme.color(.ansi(5)) : theme.ink3))
                    .frame(height: 38)
                    .padding(.horizontal, 8)
            }
            .buttonStyle(.plain)

            Button(action: onGrid) {
                VStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 1, style: .continuous)
                            .fill(Color(theme.ink2))
                            .frame(width: 14, height: 1.5)
                    }
                }
                .frame(width: 34, height: 38)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Sessions")
            .accessibilityIdentifier("terminal.sessions")
        }
        .padding(.leading, 4)
        .padding(.trailing, 6)
        .frame(height: 38)
        .glassEffect(.regular, in: .rect(cornerRadius: 0))
    }
}
