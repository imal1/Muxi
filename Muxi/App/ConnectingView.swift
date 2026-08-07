import SwiftUI

/// Stages settle one at a time. The list is built from what the transport
/// reports — nothing declares how many there will be.
struct ConnectingView: View {
    @ObservedObject var session: TerminalSession
    let theme: TerminalTheme
    let onCancel: () -> Void

    @State private var sweep = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(session.stages.enumerated()), id: \.offset) { _, stage in
                    Label(stage, systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Color(theme.foreground))
                }

                Label("Working", systemImage: "circle.dotted")
                    .foregroundStyle(Color(theme.dimForeground))
                    .opacity(sweep ? 0.35 : 1)
                    .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: sweep)
            }
            .font(.system(size: 14))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 32)

            Spacer()

            Button("Cancel", role: .cancel, action: onCancel)
                .padding(.bottom, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(theme.background))
        .onAppear { sweep = true }
    }
}
