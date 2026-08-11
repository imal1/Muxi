import SwiftUI

/// A host at a glance — user, address, port and credential kind — so the right
/// machine can be picked among several similar ones.
struct ProfileRow: View {
    let profile: ConnectionProfile
    let theme: TerminalTheme
    /// The host already has a session on it. Files says so, because browsing a
    /// machine you are also typing into is worth knowing before you start.
    var isRunning = false

    @Environment(\.languageMetrics) private var metrics
    @Environment(\.locale) private var locale

    var body: some View {
        DesignRow(
            theme: theme,
            minHeight: 56,
            padding: EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14)
        ) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: profile.title)
                    .font(Design.text(metrics.row, .semibold))
                    .foregroundStyle(Color(theme.ink))
                    .lineLimit(1)

                // A failure replaces the subtitle rather than sitting beside it:
                // the address is not what the user needs to read at that moment.
                // The address itself is the host's; only the credential's name is
                // this app's word for it.
                subtitle
                    .font(Design.mono(11.5))
                    .foregroundStyle(Color(profile.lastAttemptFailed ? theme.danger : theme.ink3))
                    .lineLimit(1)
                    .truncationMode(.tail)
            }

            Spacer(minLength: 0)

            if isRunning {
                DesignChip(text: String(localized: "running", in: locale), theme: theme)
            }

            DesignChip(text: profile.transportKind.label.lowercased(), theme: theme, style: .bordered)

            Text(verbatim: "›")
                .font(Design.text(16))
                .foregroundStyle(Color(theme.ink3))
        }
        // The row is a button wherever it is used, and the gap the spacer leaves
        // is most of its width. Without this a tap has to land on drawn text.
        .contentShape(Rectangle())
    }

    private var subtitle: Text {
        guard !profile.lastAttemptFailed else { return Text("Last attempt failed") }
        return Text(verbatim: profile.endpoint)
            + Text(verbatim: " · ")
            + Text(localized: profile.credential.label)
    }
}
