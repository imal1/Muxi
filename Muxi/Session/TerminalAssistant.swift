import Foundation
import FoundationModels

/// Structured terminal assistance output produced by iOS 26 on-device `FoundationModels`.
@Generable(description: "Terminal command diagnosis and actionable shell suggestion")
struct TerminalSuggestion: Equatable, Sendable {
    @Guide(description: "Short plain-language explanation of the issue or command")
    var explanation: String

    @Guide(description: "Single shell command ready to insert into the terminal")
    var command: String

    @Guide(description: "Optional ordered shell commands if the fix requires multiple steps")
    var steps: [String]
}

/// Captures live OSC 133 / OSC 7 shell integration metadata to ground on-device AI prompts.
struct TerminalAssistantContext: Equatable, Sendable {
    var pwd: String?
    var lastCommand: SemanticCommandRecord?

    init(semanticPrompt: SemanticPromptState) {
        self.pwd = semanticPrompt.pwd
        self.lastCommand = semanticPrompt.lastCommand
    }

    init(pwd: String? = nil, lastCommand: SemanticCommandRecord? = nil) {
        self.pwd = pwd
        self.lastCommand = lastCommand
    }

    var hasFailure: Bool {
        guard let code = lastCommand?.exitCode else { return false }
        return code != 0
    }

    func buildPrompt(userQuery: String) -> String {
        var sections: [String] = []
        if let pwd, !pwd.isEmpty {
            sections.append("Working directory: \(pwd)")
        }
        if let lastCommand {
            if !lastCommand.command.isEmpty {
                sections.append("Last command: \(lastCommand.command)")
            }
            if let code = lastCommand.exitCode {
                sections.append("Exit code: \(code)")
            }
            if !lastCommand.output.isEmpty {
                let tail = String(lastCommand.output.suffix(1200))
                sections.append("Recent output:\n\(tail)")
            }
        }
        sections.append("User request: \(userQuery)")
        return sections.joined(separator: "\n\n")
    }
}

enum TerminalAssistantError: LocalizedError, Equatable, Sendable {
    case modelUnavailable

    var errorDescription: String? {
        switch self {
        case .modelUnavailable:
            return "Apple Intelligence on-device model is unavailable on this device."
        }
    }
}

protocol TerminalAssistantEngine: Sendable {
    var isAvailable: Bool { get }
    func suggest(prompt: String) async throws -> TerminalSuggestion
}

/// On-device Apple Intelligence engine backed by iOS 26 `FoundationModels`.
struct AppleFoundationModelsEngine: TerminalAssistantEngine {
    private static let instructions = """
    You are an expert POSIX/Linux/macOS terminal assistant embedded inside Muxi.
    Return concise, safe shell commands grounded in the provided working directory,
    last command, exit code, and terminal output. Never invent destructive commands
    without clear intent.
    """

    var isAvailable: Bool {
        if case .available = SystemLanguageModel.default.availability {
            return true
        }
        return false
    }

    func suggest(prompt: String) async throws -> TerminalSuggestion {
        guard isAvailable else {
            throw TerminalAssistantError.modelUnavailable
        }
        let session = LanguageModelSession(instructions: Self.instructions)
        let response = try await session.respond(to: prompt, generating: TerminalSuggestion.self)
        return response.content
    }
}

/// Orchestrates OSC 133 context assembly and structured on-device suggestions.
struct TerminalAssistant: Sendable {
    private let engine: TerminalAssistantEngine

    init(engine: TerminalAssistantEngine = AppleFoundationModelsEngine()) {
        self.engine = engine
    }

    var isOnDeviceAvailable: Bool { engine.isAvailable }

    func assist(query: String, context: TerminalAssistantContext) async throws -> TerminalSuggestion {
        let prompt = context.buildPrompt(userQuery: query)
        return try await engine.suggest(prompt: prompt)
    }

    func runbook(from suggestion: TerminalSuggestion, named title: String) -> Runbook? {
        let cleaned = suggestion.steps
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if !cleaned.isEmpty {
            return Runbook(name: title, steps: cleaned)
        }
        let single = suggestion.command.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !single.isEmpty else { return nil }
        return Runbook(name: title, steps: [single])
    }
}
