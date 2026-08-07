import SwiftUI

/// A failure offers the next action rather than an acknowledgement button.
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

    @State private var showingLog = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Spacer()

            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(Color(failure.kind == .hostKeyChanged ? theme.palette[1] : theme.foreground))

            Text(failure.summary)
                .font(.system(size: 14))
                .foregroundStyle(Color(theme.foreground))

            VStack(alignment: .leading, spacing: 10) {
                switch failure.kind {
                case .hostKeyChanged:
                    // No one-tap way to continue anyway: the machine answering is
                    // not the one that answered last time.
                    Text("To connect again, remove this host from Known hosts, having checked the fingerprint against the machine itself.")
                        .font(.caption)
                        .foregroundStyle(Color(theme.dimForeground))
                    Button("Back") { perform(.dismiss) }
                case .authentication:
                    Button("Edit credentials") { perform(.editProfile) }
                    Button("Retry") { perform(.retry) }
                case .terminalRefused, .other:
                    Button("Retry") { perform(.retry) }
                    Button("Back") { perform(.dismiss) }
                }
            }

            DisclosureGroup("Raw log", isExpanded: $showingLog) {
                ScrollView {
                    Text(failure.detail)
                        .font(.system(size: 11, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                .frame(maxHeight: 160)
            }
            .font(.caption)

            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color(theme.background))
    }

    private var title: String {
        switch failure.kind {
        case .authentication: return "\(profile.host) refused these credentials"
        case .hostKeyChanged: return "\(profile.host) is not the machine it was"
        case .terminalRefused: return "\(profile.host) gave no terminal"
        case .other: return "Could not connect to \(profile.host)"
        }
    }

    private var symbol: String {
        failure.kind == .hostKeyChanged ? "exclamationmark.shield" : "exclamationmark.triangle"
    }
}
