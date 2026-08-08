import SwiftUI

/// Types into the shell for the user. Nothing parses the byte stream: what the
/// remote tool writes comes back to the terminal untouched.
struct AIDrawer: View {
    let theme: TerminalTheme
    let bracketedPaste: Bool
    let send: ([UInt8]) -> Void
    let onClose: () -> Void

    @State private var text = ""

    private static let starters = [
        "explain the last command's error",
        "write a shell command that ",
        "summarise this file: "
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Ask")
                    .font(.caption.weight(.semibold))
                Spacer()
                Button("Close", action: onClose)
                    .font(.caption)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Self.starters, id: \.self) { starter in
                        Button(starter) {
                            text = starter
                        }
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Color(theme.background), in: Capsule())
                        .buttonStyle(.plain)
                    }
                }
            }

            HStack(alignment: .bottom, spacing: 8) {
                TextField("Message", text: $text, axis: .vertical)
                    .lineLimit(1...4)
                    .textFieldStyle(.roundedBorder)
                    // What is typed here is sent to a shell verbatim. Left to
                    // itself the keyboard capitalises the command and turns the
                    // quotes into curly ones, and neither survives the shell.
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                Button {
                    submit()
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                }
                .disabled(text.isEmpty)
            }
        }
        .padding(10)
        .background(Color(theme.chrome))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color(theme.chromeBorder))
                .frame(height: 1)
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
