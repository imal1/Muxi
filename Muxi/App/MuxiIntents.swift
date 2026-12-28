import ActivityKit
import AppIntents
import Foundation

/// Live Activity / Dynamic Island payload tracking SFTP transfers and background grace windows.
struct TransferActivityAttributes: ActivityAttributes, Sendable {
    struct ContentState: Codable, Hashable, Sendable {
        var receivedBytes: UInt64
        var totalBytes: UInt64
        var bytesPerSecond: Double?
        var isFinished: Bool
    }

    var fileName: String
    var hostTitle: String
    var isUpload: Bool
}

/// Shared launch request bridge between App Intents (Spotlight / Siri / Shortcuts) and the running UI.
@MainActor
enum MuxiShortcutBridge {
    static var pendingHostName: String?
    static var pendingRunbookName: String?

    static func consumePendingHost() -> String? {
        defer { pendingHostName = nil }
        return pendingHostName
    }

    static func consumePendingRunbook() -> String? {
        defer { pendingRunbookName = nil }
        return pendingRunbookName
    }
}

/// Spotlight & Shortcuts intent to open a saved Muxi host directly into a live Session.
struct OpenHostIntent: AppIntent {
    static let title: LocalizedStringResource = "Connect to Host"
    static let description = IntentDescription("Opens a saved SSH or Mosh host in Muxi.")
    static let openAppWhenRun = true

    @Parameter(title: "Host Name")
    var hostName: String

    init() {
        self.hostName = ""
    }

    init(hostName: String) {
        self.hostName = hostName
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        MuxiShortcutBridge.pendingHostName = hostName
        return .result(dialog: "Opening \(hostName) in Muxi.")
    }
}

/// Spotlight & Shortcuts intent to trigger a saved Runbook or Snippet.
struct RunSnippetIntent: AppIntent {
    static let title: LocalizedStringResource = "Run Snippet or Runbook"
    static let description = IntentDescription("Queues a saved Muxi Runbook for the active Session.")
    static let openAppWhenRun = true

    @Parameter(title: "Runbook Name")
    var runbookName: String

    init() {
        self.runbookName = ""
    }

    init(runbookName: String) {
        self.runbookName = runbookName
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        MuxiShortcutBridge.pendingRunbookName = runbookName
        return .result(dialog: "Prepared \(runbookName) in Muxi.")
    }
}

struct MuxiShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenHostIntent(),
            phrases: ["Connect to a host in \(.applicationName)"],
            shortTitle: "Connect Host",
            systemImageName: "terminal"
        )
        AppShortcut(
            intent: RunSnippetIntent(),
            phrases: ["Run a snippet in \(.applicationName)"],
            shortTitle: "Run Snippet",
            systemImageName: "curlybraces"
        )
    }
}
