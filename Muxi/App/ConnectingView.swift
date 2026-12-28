import SwiftUI

/// Stages settle one at a time. The list is built from what the transport
/// reports — nothing declares how many there will be (ADR-0003).
struct ConnectingView: View {
    let session: TerminalSession
    let theme: TerminalTheme
    let onCancel: () -> Void

    @Environment(\.languageMetrics) private var metrics
    @State private var sweeping = false

    /// The design's right-hand note column, keyed by the stage it labels rather
    /// than by position: a stage the transport grows or reorders then loses its
    /// note instead of borrowing its neighbour's (ADR-0003). A host given as an
    /// address resolves nothing, so `DNS` is one of the stages that does not
    /// always appear — which is why the column is keyed rather than positional.
    private static let notes = [
        "Name resolved": "DNS",
        "TCP established": "SYN",
        "Authentication complete": "KEX",
        "Shell open": "UP",
        "Mosh server started": "MOSH",
        "UDP established": "UDP"
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onCancel) {
                HStack(spacing: 3) {
                    Text(verbatim: "‹")
                        .font(Design.text(19))
                        .padding(.bottom, 2)
                    Text("Cancel")
                        .font(Design.text(metrics.button2))
                }
                .foregroundStyle(Color(theme.accent))
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .padding(.bottom, 10)

            Spacer()

            Text(verbatim: "\(session.profile.username)@\(session.profile.host)")
                .font(Design.mono(20, .medium))
                .tracking(-20 * 0.01)
                .foregroundStyle(Color(theme.ink))
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            // The transport's name and the tmux command are typed as they are
            // typed at a shell.
            Text(verbatim: subtitle)
                .font(Design.mono(12.5))
                .lineSpacing(Design.lineSpacing(size: 12.5, lineHeight: 1.5))
                .foregroundStyle(Color(theme.ink3))
                .padding(.top, 5)

            sweep
                .padding(.top, 26)
                .padding(.bottom, 22)

            VStack(spacing: 14) {
                ForEach(Array(session.stages.enumerated()), id: \.offset) { _, stage in
                    HStack(spacing: 11) {
                        Text(verbatim: "✓")
                            .font(Design.mono(12))
                            .foregroundStyle(Color(theme.ink3))
                            .frame(width: 16)
                        Text(localized: stage)
                            .font(Design.mono(13.5))
                            .foregroundStyle(Color(theme.ink))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        // DNS, SYN, KEX, UP are the protocols' own names.
                        Text(verbatim: Self.notes[stage] ?? "")
                            .font(Design.mono(11))
                            .foregroundStyle(Color(theme.ink3))
                    }
                }
            }

            Spacer()
            Spacer().frame(height: 80)
        }
        .padding(.horizontal, 26)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color(theme.paper))
        .onAppear { sweeping = true }
    }

    /// The design writes the command as `tmux -A -s muxi`. This says `tmux new -A
    /// -s`, which is the command the session actually writes — `-A` is an option
    /// of `new-session`, and the design's form is rejected by tmux itself.
    private var subtitle: String {
        let transport = session.profile.transportKind.label.lowercased()
        guard session.profile.attachesTmux else { return transport }
        return "\(transport) · tmux new -A -s \(session.profile.tmuxSession)"
    }

    /// A 34%-wide accent gradient crossing a 1pt hairline, `mxSweep 1.1s linear
    /// infinite`. Neither a spinner nor a progress bar: nothing here knows how far
    /// along the connection is.
    private var sweep: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            Rectangle()
                .fill(Color(theme.rule))
                .overlay(alignment: .leading) {
                    LinearGradient(
                        colors: [.clear, Color(theme.accent), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: width * 0.34)
                    .offset(x: sweeping ? width : -width * 0.34)
                    .animation(.linear(duration: 1.1).repeatForever(autoreverses: false), value: sweeping)
                }
                .clipped()
        }
        .frame(height: 1)
    }
}
