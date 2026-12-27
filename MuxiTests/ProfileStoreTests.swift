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

    /// A profile pointing at a key that has been erased can never connect, so it
    /// falls back to the credential it can still be asked for.
    func testForgettingAKeyReturnsItsProfilesToAPassword() {
        let store = ProfileStore(defaults: defaults)
        let key = UUID()
        var profile = ConnectionProfile.test()
        profile.credential = .privateKey
        profile.keyID = key
        store.save(profile)

        store.forgetKey(key)

        XCTAssertNil(store.profiles.first?.keyID)
        XCTAssertEqual(store.profiles.first?.credential, .password)
        XCTAssertEqual(ProfileStore(defaults: defaults).profiles.first?.credential, .password)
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

/// The home screen's search. Lives here rather than in its own file because it is
/// the same type under test.
final class ConnectionProfileMatchTests: XCTestCase {
    private var profile: ConnectionProfile {
        var profile = ConnectionProfile(host: "build.example.test", port: 2222, username: "deploy", password: "")
        profile.name = "Build box"
        return profile
    }

    func testABlankQueryIsNotAFilter() {
        XCTAssertTrue(profile.matches(""))
        XCTAssertTrue(profile.matches("   "))
    }

    func testEveryVisiblePartOfTheRowIsSearchable() {
        for needle in ["build box", "EXAMPLE", "deploy", "deploy@build.example.test", "2222"] {
            XCTAssertTrue(profile.matches(needle), "\(needle) should match")
        }
    }

    func testSomethingElseDoesNotMatch() {
        XCTAssertFalse(profile.matches("staging"))
    }
}

/// The keys the user owns. Each case gets its own Keychain service so a failure
/// leaves nothing behind for the next one to trip over.
final class SSHKeyStoreTests: XCTestCase {
    private var store: SSHKeyStore!
    private var generated: SSHKey?

    private var service = ""

    override func setUpWithError() throws {
        super.setUp()
        service = "SSHKeyStoreTests.\(UUID().uuidString)"
        // Written without the presence check: a simulator has nobody to be
        // present, and these cases are about what the store keeps, not who is
        // allowed to read it. `testARefusedPresenceCheckLeavesTheKeyWhereItIs`
        // covers the check itself.
        store = SSHKeyStore(service: service, requiresPresence: { false })
        do {
            generated = try store.generate()
        } catch {
            throw XCTSkip("this host's Keychain refused the item: \(error.localizedDescription)")
        }
    }

    override func tearDown() {
        store.keys.forEach { store.delete($0) }
        store = nil
        generated = nil
        super.tearDown()
    }

    func testAGeneratedKeyIsListedAndDescribedTheWayOpenSSHDescribesIt() throws {
        let key = try XCTUnwrap(store.keys.first)
        XCTAssertEqual(store.keys.count, 1)
        XCTAssertEqual(key.name, "id_ed25519")
        XCTAssertEqual(key.keyType, "ssh-ed25519")
        XCTAssertTrue(key.fingerprint.hasPrefix("SHA256:"), key.fingerprint)
        XCTAssertTrue(key.publicKeyLine.hasPrefix("ssh-ed25519 "), key.publicKeyLine)
    }

    /// The listed fingerprint has to be the fingerprint of the key that will
    /// actually sign, or it describes nothing.
    func testTheStoredPrivateKeyMatchesTheListedFingerprint() throws {
        let key = try XCTUnwrap(store.keys.first)
        let stored = try store.privateKey(key.id)
        XCTAssertEqual(KnownHostStore.describe(stored.publicKey).fingerprint, key.fingerprint)
    }

    func testASecondKeyDoesNotTakeTheFirstOnesName() throws {
        try store.generate()
        XCTAssertEqual(store.keys.map(\.name), ["id_ed25519", "id_ed25519_2"])
    }

    func testRewritingProtectionKeepsIdentityNamesAndSigningKeys() throws {
        try store.generate()
        try store.generate()
        let before = store.keys
        XCTAssertEqual(before.map(\.name), ["id_ed25519", "id_ed25519_2", "id_ed25519_3"])
        try store.applyPresenceRequirement(false)
        XCTAssertEqual(store.keys, before)
        for key in before {
            let restored = try store.privateKey(key.id)
            XCTAssertEqual(KnownHostStore.describe(restored.publicKey).fingerprint, key.fingerprint)
        }
    }

    func testDeletingTakesThePrivateHalfWithIt() throws {
        let key = try XCTUnwrap(store.keys.first)
        store.delete(key)
        XCTAssertTrue(store.keys.isEmpty)
        XCTAssertThrowsError(try store.privateKey(key.id)) { error in
            XCTAssertEqual(error as? SSHKeyStoreError, .missing)
        }
    }

    /// What the Keychain does when the user declines Face ID, or fails it: the read
    /// of the private half comes back refused. The key is still there, still listed
    /// and still described — the listing reads attributes only — and the connection
    /// that wanted it fails with a sentence rather than an empty offer.
    func testARefusedPresenceCheckLeavesTheKeyWhereItIs() throws {
        let refusing = SSHKeyStore(service: service, requiresPresence: { false }) { query, result in
            let asked = query as? [String: Any]
            guard asked?[kSecReturnData as String] as? Bool == true else {
                return SecItemCopyMatching(query, result)
            }
            return errSecUserCanceled
        }

        let key = try XCTUnwrap(refusing.keys.first)
        XCTAssertEqual(key.fingerprint, generated?.fingerprint)
        XCTAssertThrowsError(try refusing.privateKey(key.id)) { error in
            XCTAssertEqual(error as? SSHKeyStoreError, .presenceRefused)
        }
        XCTAssertEqual(refusing.keys.count, 1, "the refused read must not remove the key")
    }
}

/// Which branch the transport takes decides whether the connecting screen shows a
/// `DNS` stage at all, so the branch is the thing worth pinning down.
final class SSHTransportResolutionTests: XCTestCase {
    func testAnAddressResolvesToNothing() async throws {
        let resolved = try await SSHTransport.resolve(host: "127.0.0.1", port: 22)
        XCTAssertNil(resolved, "an address literal has no name to resolve")
    }

    func testANameResolves() async throws {
        // `localhost` is in `/etc/hosts`, so this reaches no network.
        let resolved = try await SSHTransport.resolve(host: "localhost", port: 22)
        XCTAssertEqual(resolved?.port, 22)
    }
}
