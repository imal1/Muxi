import SwiftUI

/// A failure offers the next action rather than an acknowledgement button — and
/// shows the log without asking. Someone who has just failed to connect needs the
/// reason, not a disclosure triangle.
struct FailureView: View {
    enum Action {
        case retry
        case editProfile
        case forgetHostKey
        case openKnownHosts
        case dismiss
    }

    let failure: SessionFailure
    let profile: ConnectionProfile
    let theme: TerminalTheme
    let perform: (Action) -> Void

    @Environment(\.languageMetrics) private var metrics
    @State private var confirmingForget = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { perform(.dismiss) } label: {
                HStack(spacing: 3) {
                    Text(verbatim: "‹")
                        .font(Design.text(19))
                        .padding(.bottom, 2)
                    Text("Sessions")
                        .font(Design.text(metrics.button2))
                }
                .foregroundStyle(Color(theme.accent))
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .padding(.bottom, 10)

            Spacer()

            Text(verbatim: "!")
                .font(Design.mono(17, .medium))
                .foregroundStyle(Color(theme.danger))
                .frame(width: 34, height: 34)
                .background(Color(theme.sunken), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .padding(.bottom, 16)

            title
                .font(Design.text(19, .semibold))
                .lineSpacing(Design.lineSpacing(size: 19, lineHeight: 1.35))
                .tracking(-19 * 0.01)
                .foregroundStyle(Color(theme.ink))

            // A summary the transport wrote itself is the system's own sentence
            // and passes through untranslated; the one the app writes is a key.
            Text(localized: failure.summary)
                .font(Design.text(metrics.body))
                .lineSpacing(Design.lineSpacing(size: metrics.body, lineHeight: metrics.bodyLineHeight))
                .foregroundStyle(Color(theme.ink2))
                .padding(.top, 7)

            if failure.kind == .hostKeyChanged {
                Text("Verify the new fingerprint on the server before removing the old one.")
                    .font(Design.text(metrics.body))
                    .lineSpacing(Design.lineSpacing(size: metrics.body, lineHeight: metrics.bodyLineHeight))
                    .foregroundStyle(Color(theme.ink2))
                    .padding(.top, 7)
            }

            log
                .padding(.top, 18)
                .padding(.bottom, 20)

            VStack(spacing: 9) {
                switch failure.kind {
                case .hostKeyChanged:
                    // Always guarded by an explicit destructive confirmation dialog
                    // so a changed host key is never bypassed in a single tap.
                    Button("Forget fingerprint and retry") { confirmingForget = true }
                        .buttonStyle(DesignButtonStyle(kind: .primary, theme: theme))
                    Button("Known hosts") { perform(.openKnownHosts) }
                        .buttonStyle(DesignButtonStyle(kind: .secondary, theme: theme))
                case .authentication:
                    Button("Edit credentials") { perform(.editProfile) }
                        .buttonStyle(DesignButtonStyle(kind: .primary, theme: theme))
                    Button("Retry") { perform(.retry) }
                        .buttonStyle(DesignButtonStyle(kind: .secondary, theme: theme))
                case .terminalRefused, .other:
                    Button("Retry") { perform(.retry) }
                        .buttonStyle(DesignButtonStyle(kind: .primary, theme: theme))
                    Button("Back") { perform(.dismiss) }
                        .buttonStyle(DesignButtonStyle(kind: .secondary, theme: theme))
                }
            }

            Spacer()
            Spacer().frame(height: 70)
        }
        .padding(.horizontal, 22)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color(theme.paper))
        .alert("Remove the saved fingerprint?", isPresented: $confirmingForget) {
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) { perform(.forgetHostKey) }
        } message: {
            Text("Muxi will reconnect immediately and trust the key it receives. Continue only if you have verified the new fingerprint.")
        }
    }

    /// Always visible. The last line of a failed handshake is usually the one that
    /// says why, so it takes `--danger`.
    private var log: some View {
        SunkenBlock(theme: theme, fontSize: 11.5, lineHeight: 1.7) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    let lines = failure.detail.split(separator: "\n", omittingEmptySubsequences: false)
                    ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                        Text(verbatim: String(line))
                            .foregroundStyle(Color(index == lines.count - 1 ? theme.danger : theme.ink3))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .textSelection(.enabled)
            }
            .frame(maxHeight: 120)
        }
    }

    /// The host's name is placed by the catalogue, not by string building: the
    /// two languages do not put it in the same position in the sentence.
    private var title: Text {
        switch failure.kind {
        case .authentication: return Text("\(profile.host) refused these credentials")
        case .hostKeyChanged: return Text("\(profile.host) is not the machine it was")
        case .terminalRefused: return Text("\(profile.host) gave no terminal")
        case .other: return Text("Could not connect to \(profile.host)")
        }
    }
}
