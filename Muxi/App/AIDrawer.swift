import Observation
import SwiftUI

/// Drives `AIDrawer` state so on-device `FoundationModels` actions are cleanly
/// decoupled and unit-testable under `@Observable`.
@MainActor
@Observable
final class AIDrawerController {
    var text = ""
    var suggestion: TerminalSuggestion?
    var assistantError: String?
    var isThinking = false

    private let assistant: TerminalAssistant

    init(assistant: TerminalAssistant = TerminalAssistant()) {
        self.assistant = assistant
    }

    var isOnDeviceAvailable: Bool { assistant.isOnDeviceAvailable }

    func assist(context: TerminalAssistantContext) async {
        isThinking = true
        assistantError = nil
        let query = text.isEmpty ? "Diagnose the last command and suggest a fix" : text
        do {
            suggestion = try await assistant.assist(query: query, context: context)
        } catch {
            assistantError = error.localizedDescription
        }
        isThinking = false
    }

    func applySuggestion() {
        guard let command = suggestion?.command, !command.isEmpty else { return }
        text = command
    }

    func saveSuggestion(to save: (Runbook) -> Void) {
        guard let suggestion, let runbook = assistant.runbook(from: suggestion, named: "AI Fix") else { return }
        save(runbook)
    }

    func submit(bracketedPaste: Bool, send: ([UInt8]) -> Void) {
        guard !text.isEmpty else { return }
        send(TerminalInputEncoder.bracketedPasteBytes(for: text, enabled: bracketedPaste && text.contains("\n")))
        send([0x0d])
        text = ""
    }
}

/// Types into the shell for the user, and pairs OSC 133 command-block context
/// with iOS 26 on-device `FoundationModels` for offline diagnostics and commands.
struct AIDrawer: View {
    let theme: TerminalTheme
    let bracketedPaste: Bool
    var semanticPrompt: SemanticPromptState = .empty
    var onSaveRunbook: ((Runbook) -> Void)? = nil
    let send: ([UInt8]) -> Void
    let onClose: () -> Void

    @Environment(\.languageMetrics) private var metrics
    @Environment(\.locale) private var locale
    @Namespace private var chipNamespace
    @State private var controller: AIDrawerController
    @State private var risen = false

    init(
        theme: TerminalTheme,
        bracketedPaste: Bool,
        semanticPrompt: SemanticPromptState = .empty,
        controller: AIDrawerController? = nil,
        onSaveRunbook: ((Runbook) -> Void)? = nil,
        send: @escaping ([UInt8]) -> Void,
        onClose: @escaping () -> Void
    ) {
        self.theme = theme
        self.bracketedPaste = bracketedPaste
        self.semanticPrompt = semanticPrompt
        self.onSaveRunbook = onSaveRunbook
        self.send = send
        self.onClose = onClose
        _controller = State(initialValue: controller ?? AIDrawerController())
    }

    private static let starters = [
        "explain error",
        "write a test",
        "/resume"
    ]

    private var context: TerminalAssistantContext {
        TerminalAssistantContext(semanticPrompt: semanticPrompt)
    }

    var body: some View {
        @Bindable var controller = controller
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

                if let code = semanticPrompt.lastCommand?.exitCode, code != 0 {
                    DesignChip(text: "EXIT \(code)", theme: theme, style: .warn, fontSize: 9.5)
                }

                Spacer(minLength: 0)

                Button("Collapse", action: onClose)
                    .font(Design.text(metrics.body))
                    .foregroundStyle(Color(theme.ink3))
                    .padding(4)
            }
            .padding(.bottom, 9)

            if let suggestion = controller.suggestion {
                suggestionCard(suggestion)
                    .padding(.bottom, 9)
            } else if let assistantError = controller.assistantError {
                Text(verbatim: assistantError)
                    .font(Design.mono(11))
                    .foregroundStyle(Color(theme.danger))
                    .padding(.bottom, 9)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                GlassEffectContainer(spacing: 7) {
                    HStack(spacing: 7) {
                        if controller.isOnDeviceAvailable {
                            Button {
                                Task { await controller.assist(context: context) }
                            } label: {
                                Label(controller.isThinking ? "Thinking…" : "On-device AI", systemImage: "sparkles")
                            }
                            .font(Design.mono(11.5, .medium))
                            .foregroundStyle(Color(theme.accent))
                            .padding(.vertical, 8)
                            .padding(.horizontal, 10)
                            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 8, style: .continuous))
                            .glassEffectID("on-device-ai", in: chipNamespace)
                            .buttonStyle(.plain)
                            .disabled(controller.isThinking)
                        }

                        ForEach(Self.starters, id: \.self) { starter in
                            let phrase = String(localized: String.LocalizationValue(starter), in: locale)
                            Button {
                                controller.text = phrase
                            } label: {
                                Text(verbatim: phrase)
                            }
                            .font(Design.mono(11.5))
                            .foregroundStyle(Color(theme.ink2))
                            .padding(.vertical, 8)
                            .padding(.horizontal, 10)
                            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 8, style: .continuous))
                            .glassEffectID(starter, in: chipNamespace)
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.bottom, 9)

            HStack(alignment: .bottom, spacing: 8) {
                TextField("Message", text: $controller.text, axis: .vertical)
                    .font(Design.text(metrics.segment))
                    .lineLimit(1...4)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(.horizontal, 12)
                    .frame(minHeight: 42)
                    .background(Color(theme.sunken), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                Button {
                    controller.submit(bracketedPaste: bracketedPaste, send: send)
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(Color(theme.accent), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(controller.text.isEmpty)
                .opacity(controller.text.isEmpty ? 0.5 : 1)
                .accessibilityLabel("Send")
            }
        }
        .padding(.top, 9)
        .padding(.horizontal, 12)
        .padding(.bottom, 12)
        .glassEffect(.regular, in: .rect(cornerRadius: 0))
        .opacity(risen ? 1 : 0)
        .offset(y: risen ? 0 : 5)
        .onAppear {
            withAnimation(.easeOut(duration: 0.22)) { risen = true }
        }
    }

    private func suggestionCard(_ item: TerminalSuggestion) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: item.explanation)
                .font(Design.text(metrics.caption))
                .foregroundStyle(Color(theme.ink2))
            if !item.command.isEmpty {
                HStack(spacing: 8) {
                    Text(verbatim: item.command)
                        .font(Design.mono(11.5))
                        .foregroundStyle(Color(theme.ink))
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button("Insert") { controller.applySuggestion() }
                        .font(Design.mono(11, .semibold))
                        .foregroundStyle(Color(theme.accent))
                    if let onSaveRunbook {
                        Button("Save") { controller.saveSuggestion(to: onSaveRunbook) }
                            .font(Design.mono(11, .medium))
                            .foregroundStyle(Color(theme.ink2))
                    }
                }
            }
        }
        .padding(10)
        .background(Color(theme.sunken), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
