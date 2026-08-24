import SwiftUI

/// Types into the shell for the user. Nothing parses the byte stream: what the
/// remote tool writes comes back to the terminal untouched — which is what the
/// design's own label says out loud.
struct AIDrawer: View {
    let theme: TerminalTheme
    let bracketedPaste: Bool
    let send: ([UInt8]) -> Void
    let onClose: () -> Void

    @Environment(\.languageMetrics) private var metrics
    @Environment(\.locale) private var locale
    @State private var text = ""
    @State private var risen = false

    /// Short, the way the design writes them. A chip is a starting point, not a
    /// sentence to read.
    private static let starters = [
        "explain error",
        "write a test",
        "/resume"
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(Color(theme.rule2))
                    .frame(width: 26, height: 3)

                Text("CLAUDE · OUTPUT STAYS IN THE TERMINAL")
                    .font(Design.mono(11, .semibold))
                    .tracking(11 * 0.08)
                    .foregroundStyle(Color(theme.ink3))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 0)

                // "Collapse", not "Close": the drawer folds away and the same word
                // elsewhere closes a session, which is not what this does.
                Button("Collapse", action: onClose)
                    .font(Design.text(metrics.body))
                    .foregroundStyle(Color(theme.ink3))
                    .padding(4)
            }
            .padding(.bottom, 9)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(Self.starters, id: \.self) { starter in
                        // The chip is the message: what it reads is what lands in
                        // the field, so one lookup has to serve both. A prompt is
                        // written to the tool in the language being read.
                        let phrase = String(localized: String.LocalizationValue(starter), in: locale)
                        Button {
                            text = phrase
                        } label: {
                            Text(verbatim: phrase)
                        }
                        .font(Design.mono(11.5))
                        .foregroundStyle(Color(theme.ink2))
                        .padding(.vertical, 8)
                        .padding(.horizontal, 10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(Color(theme.rule), lineWidth: 1)
                        )
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.bottom, 9)

            HStack(alignment: .bottom, spacing: 8) {
                TextField("Message", text: $text, axis: .vertical)
                    .font(Design.text(metrics.segment))
                    .lineLimit(1...4)
                    // What is typed here is sent to a shell verbatim. Left to
                    // itself the keyboard capitalises the command and turns the
                    // quotes into curly ones, and neither survives the shell.
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(.horizontal, 12)
                    .frame(minHeight: 42)
                    .background(Color(theme.sunken), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color(theme.rule), lineWidth: 1)
                    )

                Button {
                    submit()
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(Color(theme.accent), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(text.isEmpty)
                .opacity(text.isEmpty ? 0.5 : 1)
                .accessibilityLabel("Send")
            }
        }
        .padding(.top, 9)
        .padding(.horizontal, 12)
        .padding(.bottom, 12)
        .background(Color(theme.paper))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color(theme.rule2))
                .frame(height: 1)
        }
        // `animation:mxRise .22s ease-out` — opacity 0 and 5pt below rest.
        .opacity(risen ? 1 : 0)
        .offset(y: risen ? 0 : 5)
        .onAppear {
            withAnimation(.easeOut(duration: 0.22)) { risen = true }
        }
    }

    /// Written through the same path any key takes. Newlines inside the message
    /// are sent as they are; the remote program decides what they mean.
    private func submit() {
        guard !text.isEmpty else { return }
        send(TerminalInputEncoder.bracketedPasteBytes(for: text, enabled: bracketedPaste && text.contains("\n")))
        send([0x0d])
        text = ""
    }
}
