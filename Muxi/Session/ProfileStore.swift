import Foundation
import Observation

/// The saved hosts, in the order the user put them.
@MainActor
@Observable
final class ProfileStore {
    private(set) var profiles: [ConnectionProfile] = []

    private let defaults: UserDefaults
    private let storageKey = "dev.imali.Muxi.profiles"
    private let vault: MuxiSwiftDataVault?

    init(defaults: UserDefaults = .standard, vault: MuxiSwiftDataVault? = nil) {
        self.defaults = defaults
        self.vault = vault
        if let vault {
            let stored = vault.loadProfiles()
            if !stored.isEmpty {
                profiles = stored
            } else {
                let legacy = loadLegacy(from: defaults, key: "dev.imali.Muxi.profiles")
                profiles = legacy
                if !legacy.isEmpty {
                    vault.saveProfiles(legacy)
                }
            }
        } else {
            profiles = loadLegacy(from: defaults, key: "dev.imali.Muxi.profiles")
        }
    }

    func save(_ profile: ConnectionProfile) {
        if let index = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[index] = profile
        } else {
            profiles.append(profile)
        }
        persist()
    }

    func delete(_ profile: ConnectionProfile) {
        profiles.removeAll { $0.id == profile.id }
        persist()
    }

    func delete(atOffsets offsets: IndexSet) {
        profiles.remove(atOffsets: offsets)
        persist()
    }

    /// So that a host which failed last time says so before it is tried again.
    func recordAttempt(_ profile: ConnectionProfile, failed: Bool) {
        guard let index = profiles.firstIndex(where: { $0.id == profile.id }),
              profiles[index].lastAttemptFailed != failed else { return }
        profiles[index].lastAttemptFailed = failed
        persist()
    }

    /// Passwords are not persisted, so one typed during this run is carried
    /// forward for the rest of it rather than asked for on every connection.
    func rememberPassword(_ password: String, for profile: ConnectionProfile) {
        guard let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        profiles[index].password = password
    }

    /// A deleted key leaves profiles pointing at nothing. They fall back to a
    /// password rather than keeping a reference that can never be honoured.
    func forgetKey(_ id: UUID) {
        var changed = false
        for index in profiles.indices where profiles[index].keyID == id {
            profiles[index].keyID = nil
            profiles[index].credential = .password
            changed = true
        }
        if changed { persist() }
    }

    private func loadLegacy(from defaults: UserDefaults, key: String) -> [ConnectionProfile] {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode([ConnectionProfile].self, from: data) else {
            return []
        }
        return decoded
    }

    private func persist() {
        if let vault {
            vault.saveProfiles(profiles)
            return
        }
        guard let data = try? JSONEncoder().encode(profiles) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
