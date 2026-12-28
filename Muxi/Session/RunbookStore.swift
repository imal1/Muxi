import Foundation
import Observation

/// A name and the commands it stands for, in order.
///
/// A Snippet is a Runbook with one step. There is one model rather than two,
/// because the difference between them is entirely in how they are run — and
/// separate stores would make "promote this snippet to a three-step procedure"
/// a migration instead of an append.
struct Runbook: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var steps: [String]

    /// The one the toolbar can write in a single tap.
    var isSnippet: Bool { steps.count == 1 }

    /// What a row shows under the name when there is no room for the rest.
    var firstStep: String { steps.first ?? "" }
}

/// The saved commands, in the order the user put them. Not tied to a Host: the
/// design says "run in any session", so nothing here refers to a Profile.
@MainActor
@Observable
final class RunbookStore {
    private(set) var runbooks: [Runbook] = []

    private let defaults: UserDefaults
    private let storageKey = "dev.imali.Muxi.runbooks"
    private let vault: MuxiSwiftDataVault?

    init(defaults: UserDefaults = .standard, vault: MuxiSwiftDataVault? = nil) {
        self.defaults = defaults
        self.vault = vault
        if let vault {
            let stored = vault.loadRunbooks()
            if !stored.isEmpty {
                runbooks = stored
            } else {
                let legacy = loadLegacy(from: defaults, key: "dev.imali.Muxi.runbooks")
                runbooks = legacy
                if !legacy.isEmpty {
                    vault.saveRunbooks(legacy)
                }
            }
        } else {
            runbooks = loadLegacy(from: defaults, key: "dev.imali.Muxi.runbooks")
        }
    }

    /// The single-step entries, which are the ones the toolbar offers.
    var snippets: [Runbook] { runbooks.filter(\.isSnippet) }

    /// The rest. They are run a step at a time, from this screen or the toolbar.
    var procedures: [Runbook] { runbooks.filter { !$0.isSnippet } }

    func save(_ runbook: Runbook) {
        if let index = runbooks.firstIndex(where: { $0.id == runbook.id }) {
            runbooks[index] = runbook
        } else {
            runbooks.append(runbook)
        }
        persist()
    }

    func delete(_ runbook: Runbook) {
        runbooks.removeAll { $0.id == runbook.id }
        persist()
    }

    /// Rewrites the positions the given entries occupy, leaving every other entry
    /// where it is. The screen draws snippets and runbooks as two lists over one
    /// array, so dragging inside one of them must not disturb the other.
    func reorder(_ ordered: [Runbook]) {
        let moved = Set(ordered.map(\.id))
        let slots = runbooks.indices.filter { moved.contains(runbooks[$0].id) }
        guard slots.count == ordered.count else { return }
        for (slot, entry) in zip(slots, ordered) {
            runbooks[slot] = entry
        }
        persist()
    }

    private func loadLegacy(from defaults: UserDefaults, key: String) -> [Runbook] {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode([Runbook].self, from: data) else {
            return []
        }
        return decoded
    }

    private func persist() {
        if let vault {
            vault.saveRunbooks(runbooks)
            return
        }
        guard let data = try? JSONEncoder().encode(runbooks) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
