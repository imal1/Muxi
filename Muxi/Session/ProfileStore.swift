import Foundation

/// The saved hosts, in the order the user put them.
@MainActor
final class ProfileStore: ObservableObject {
    @Published private(set) var profiles: [ConnectionProfile] = []

    private let defaults: UserDefaults
    private let storageKey = "dev.imali.Muxi.profiles"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        profiles = load()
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

    private func load() -> [ConnectionProfile] {
        guard let data = defaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([ConnectionProfile].self, from: data) else {
            return []
        }
        return decoded
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(profiles) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
