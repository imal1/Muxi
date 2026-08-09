import SwiftUI

/// A failure offers the next action rather than an acknowledgement button — and
/// shows the log without asking. Someone who has just failed to connect needs the
/// reason, not a disclosure triangle.
struct FailureView: View {
    enum Action {
        case retry
        case editProfile
        case dismiss
    }

    let failure: SessionFailure
    let profile: ConnectionProfile
    let theme: TerminalTheme
    let perform: (Action) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { perform(.dismiss) } label: {
                HStack(spacing: 3) {
                    Text("‹")
                        .font(Design.text(19))
                        .padding(.bottom, 2)
                    Text("Sessions")
                        .font(Design.text(14))
                }
                .foregroundStyle(Color(theme.accent))
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .padding(.bottom, 10)

            Spacer()

            Text("!")
                .font(Design.mono(17, .medium))
                .foregroundStyle(Color(theme.danger))
                .frame(width: 34, height: 34)
                .background(Color(theme.sunken), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(Color(theme.rule), lineWidth: 1)
                )
                .padding(.bottom, 16)

            Text(title)
                .font(Design.text(19, .semibold))
                .lineSpacing(Design.lineSpacing(size: 19, lineHeight: 1.35))
                .tracking(-19 * 0.01)
                .foregroundStyle(Color(theme.ink))

            Text(failure.summary)
                .font(Design.text(13))
                .lineSpacing(Design.lineSpacing(size: 13, lineHeight: 1.65))
                .foregroundStyle(Color(theme.ink2))
                .padding(.top, 7)

            if failure.kind == .hostKeyChanged {
                Text("To connect again, remove this host from Known hosts, having checked the fingerprint against the machine itself.")
                    .font(Design.text(13))
                    .lineSpacing(Design.lineSpacing(size: 13, lineHeight: 1.65))
                    .foregroundStyle(Color(theme.ink2))
                    .padding(.top, 7)
            }

            log
                .padding(.top, 18)
                .padding(.bottom, 20)

            VStack(spacing: 9) {
                switch failure.kind {
                case .hostKeyChanged:
                    // No one-tap way to continue, by design: the machine answering
                    // is not the one that answered last time.
                    Button("Back") { perform(.dismiss) }
                        .buttonStyle(DesignButtonStyle(kind: .primary, theme: theme))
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
    }

    /// Always visible. The last line of a failed handshake is usually the one that
    /// says why, so it takes `--danger`.
    private var log: some View {
        SunkenBlock(theme: theme, fontSize: 11.5, lineHeight: 1.7) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    let lines = failure.detail.split(separator: "\n", omittingEmptySubsequences: false)
                    ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                        Text(String(line))
                            .foregroundStyle(Color(index == lines.count - 1 ? theme.danger : theme.ink3))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .textSelection(.enabled)
            }
            .frame(maxHeight: 120)
        }
    }

    private var title: String {
        switch failure.kind {
        case .authentication: return "\(profile.host) refused these credentials"
        case .hostKeyChanged: return "\(profile.host) is not the machine it was"
        case .terminalRefused: return "\(profile.host) gave no terminal"
        case .other: return "Could not connect to \(profile.host)"
        }
    }
}
