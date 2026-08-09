import XCTest
@testable import Muxi

@MainActor
final class ProfileStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUp() {
        super.setUp()
        suiteName = "ProfileStoreTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    func testProfilesSurviveARestart() {
        let store = ProfileStore(defaults: defaults)
        var profile = ConnectionProfile.test()
        profile.name = "Build box"
        profile.attachesTmux = true
        profile.environment = ["LANG": "en_US.UTF-8", "TERM_PROGRAM": "Muxi"]
        store.save(profile)

        let reopened = ProfileStore(defaults: defaults)
        let restored = reopened.profiles.first
        XCTAssertEqual(reopened.profiles.count, 1)
        XCTAssertEqual(restored?.name, "Build box")
        XCTAssertEqual(restored?.host, "example.test")
        XCTAssertEqual(restored?.attachesTmux, true)
        XCTAssertEqual(restored?.environment["TERM_PROGRAM"], "Muxi")
    }

    func testPasswordsAreNotWrittenToDisk() throws {
        let store = ProfileStore(defaults: defaults)
        var profile = ConnectionProfile.test()
        profile.password = "hunter2"
        store.save(profile)

        let raw = try XCTUnwrap(defaults.data(forKey: "dev.imali.Muxi.profiles"))
        let text = String(decoding: raw, as: UTF8.self)
        XCTAssertFalse(text.contains("hunter2"), "a password must not reach user defaults")
        XCTAssertEqual(ProfileStore(defaults: defaults).profiles.first?.password, "")
    }

    func testEditingReplacesRatherThanAppends() {
        let store = ProfileStore(defaults: defaults)
        var profile = ConnectionProfile.test()
        store.save(profile)
        profile.username = "someone-else"
        store.save(profile)

        XCTAssertEqual(store.profiles.count, 1)
        XCTAssertEqual(store.profiles.first?.username, "someone-else")
    }

    func testAFailedAttemptIsRememberedAndCleared() {
        let store = ProfileStore(defaults: defaults)
        let profile = ConnectionProfile.test()
        store.save(profile)

        store.recordAttempt(profile, failed: true)
        XCTAssertEqual(ProfileStore(defaults: defaults).profiles.first?.lastAttemptFailed, true)

        store.recordAttempt(profile, failed: false)
        XCTAssertEqual(store.profiles.first?.lastAttemptFailed, false)
    }

    func testDeletingRemovesTheProfile() {
        let store = ProfileStore(defaults: defaults)
        let profile = ConnectionProfile.test()
        store.save(profile)

        store.delete(profile)

        XCTAssertTrue(store.profiles.isEmpty)
        XCTAssertTrue(ProfileStore(defaults: defaults).profiles.isEmpty)
    }
}
