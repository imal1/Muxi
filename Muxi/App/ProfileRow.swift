import SwiftUI

/// A host at a glance — address, port and credential kind — so the right machine
/// can be picked among several similar ones.
struct ProfileRow: View {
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
                Image(systemName: "exclamationmark.triangle")
                    .foregroundStyle(Color(theme.danger))
                    .accessibilityLabel("Last attempt failed")
            }
        }
        // The row is a button wherever it is used, and the gap the spacer leaves
        // is most of its width. Without this a tap has to land on drawn text.
        .contentShape(Rectangle())
    }
}
