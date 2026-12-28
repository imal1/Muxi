import XCTest
@testable import Muxi

@MainActor
final class PersistenceBoundaryTests: XCTestCase {
    private func isolatedDefaults() throws -> UserDefaults {
        let name = "PersistenceBoundaryTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        addTeardownBlock { defaults.removePersistentDomain(forName: name) }
        return defaults
    }

    func testOldProfilesLoadWithDefaultTmuxNameAndIgnorePasswordFields() throws {
        let profile = ConnectionProfile(host: "build", port: 2222, username: "me", password: "secret")
        let data = try JSONEncoder().encode(profile)
        var legacy = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        legacy.removeValue(forKey: "tmuxSession")
        legacy["password"] = "legacy"
        let restored = try JSONDecoder().decode(
            ConnectionProfile.self, from: JSONSerialization.data(withJSONObject: legacy)
        )
        XCTAssertEqual(restored.tmuxSession, "muxi")
        XCTAssertEqual(restored.title, "me@build")
        XCTAssertEqual(restored.endpoint, "me@build:2222")
        XCTAssertEqual(restored.password, "")
        XCTAssertFalse(restored.matches("legacy"))
        XCTAssertEqual(restored.id, profile.id)
    }

    func testBulkDeleteAndRememberedPasswordAreScopedToIdentity() throws {
        let defaults = try isolatedDefaults()
        let store = ProfileStore(defaults: defaults)
        let rows = ["a", "b", "c", "d"].map {
            ConnectionProfile(name: $0, host: "same", port: 22, username: "user", password: "")
        }
        rows.forEach(store.save)
        store.rememberPassword("temporary", for: rows[1])
        store.delete(atOffsets: IndexSet([0, 2]))
        store.rememberPassword("gone", for: rows[0])
        store.recordAttempt(rows[0], failed: true)
        XCTAssertEqual(store.profiles.map(\.password), ["temporary", ""])
        let reopened = ProfileStore(defaults: defaults)
        XCTAssertEqual(reopened.profiles, [rows[1], rows[3]])
        XCTAssertEqual(reopened.profiles.map(\.title), ["b", "d"])
    }

    func testCorruptDataDoesNotPoisonTheNextWrite() throws {
        let defaults = try isolatedDefaults()
        for key in ["profiles", "runbooks", "knownHosts"] {
            defaults.set(Data([255, 0]), forKey: "dev.imali.Muxi." + key)
        }
        let profiles = ProfileStore(defaults: defaults)
        let runbooks = RunbookStore(defaults: defaults)
        XCTAssertTrue(profiles.profiles.isEmpty)
        XCTAssertTrue(runbooks.runbooks.isEmpty)
        XCTAssertTrue(KnownHostStore(defaults: defaults).hosts.isEmpty)
        let profile = ConnectionProfile(host: "new", port: 22, username: "user", password: "")
        profiles.save(profile)
        let command = Runbook(name: "check", steps: ["pwd"])
        runbooks.save(command)
        XCTAssertEqual(ProfileStore(defaults: defaults).profiles, [profile])
        XCTAssertEqual(RunbookStore(defaults: defaults).runbooks, [command])
    }

    func testStaleReorderCannotReplaceAnotherSavedCommand() throws {
        let defaults = try isolatedDefaults()
        let store = RunbookStore(defaults: defaults)
        let first = Runbook(name: "first", steps: ["ls"])
        let second = Runbook(name: "second", steps: ["cd", "pwd"])
        store.save(first)
        store.save(second)
        store.reorder([first, first])
        store.reorder([Runbook(name: "gone", steps: [])])
        XCTAssertEqual(RunbookStore(defaults: defaults).runbooks, [first, second])
        XCTAssertEqual(first.firstStep, "ls")
        XCTAssertEqual(Runbook(name: "", steps: []).firstStep, "")
    }

    func testUnavailableConnectionOptionsKeepTheirStoredIdentities() {
        XCTAssertEqual(CredentialKind.allCases.filter(\.isAvailable), [.password, .privateKey])
        XCTAssertEqual(CredentialKind.allCases.map(\.id), ["password", "privateKey", "agent"])
        XCTAssertEqual(CredentialKind.allCases.map(\.label), ["Password", "Private key", "Agent"])
        XCTAssertEqual(TransportKind.allCases.filter(\.isAvailable), [.ssh, .mosh])
        XCTAssertEqual(TransportKind.allCases.map(\.id), ["ssh", "mosh"])
        XCTAssertEqual(TransportKind.allCases.map(\.label), ["SSH", "Mosh"])
    }
}
