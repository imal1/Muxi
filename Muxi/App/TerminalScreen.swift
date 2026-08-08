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

    init(session: TerminalSession, editRequest: Binding<ConnectionProfile?>) {
        _session = State(initialValue: session)
        _editRequest = editRequest
    }

    private var theme: TerminalTheme { themeChoice.resolved(for: systemColorScheme) }

    var body: some View {
        VStack(spacing: 0) {
            TerminalTopBar(
                session: session,
                theme: theme,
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
        .sheet(isPresented: $showingGrid) {
            SessionGridView(theme: theme) { picked in
                showingGrid = false
                switchTo(picked)
            }
            .environmentObject(sessions)
            .environmentObject(profiles)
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
                .padding(8)
                .frame(maxWidth: .infinity)
                .background(Color(theme.chrome))
            }

            if showingDrawer {
                AIDrawer(theme: theme, bracketedPaste: session.bracketedPasteEnabled, send: session.write) {
                    showingDrawer = false
                }
            }

            KeyToolbar(
                theme: theme,
                stickyModifiers: stickyModifiers,
                send: session.write,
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

private struct TerminalTopBar: View {
    @ObservedObject var session: TerminalSession
    let theme: TerminalTheme
    let onBack: () -> Void
    let onGrid: () -> Void
    let onAI: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
            }

            VStack(alignment: .leading, spacing: 0) {
                Text(session.profile.title)
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1)
                if let path = session.remoteTitle {
                    Text(path)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Color(theme.dimForeground))
                        .lineLimit(1)
                }
            }

            Spacer()

            LatencySparkline(samples: session.latencySamples, theme: theme)
                .frame(width: 44, height: 14)

            Circle()
                .fill(Color(session.state.isLive ? theme.ok : theme.dimForeground))
                .frame(width: 7, height: 7)
                .accessibilityLabel(session.state.label)

            Button(action: onAI) {
                Image(systemName: "sparkles")
            }

            Button(action: onGrid) {
                Image(systemName: "square.grid.2x2")
            }
        }
        .font(.system(size: 14))
        .padding(.horizontal, 12)
        .frame(height: 38)
        .background(Color(theme.chrome))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color(theme.chromeBorder))
                .frame(height: 1)
        }
    }
}

/// Chrome, not terminal drawing. It renders a flat uncoloured baseline from an
/// empty sample array and never invents a value; real data arrives with Mosh.
struct LatencySparkline: View {
    let samples: [Double]
    let theme: TerminalTheme

    var body: some View {
        GeometryReader { geometry in
            Path { path in
                let height = geometry.size.height
                let width = geometry.size.width
                guard samples.count > 1, let peak = samples.max(), peak > 0 else {
                    path.move(to: CGPoint(x: 0, y: height / 2))
                    path.addLine(to: CGPoint(x: width, y: height / 2))
                    return
                }
                let step = width / CGFloat(samples.count - 1)
                for (index, sample) in samples.enumerated() {
                    let point = CGPoint(x: CGFloat(index) * step, y: height - CGFloat(sample / peak) * height)
                    if index == 0 {
                        path.move(to: point)
                    } else {
                        path.addLine(to: point)
                    }
                }
            }
            .stroke(Color(theme.dimForeground), lineWidth: 1)
        }
    }
}
