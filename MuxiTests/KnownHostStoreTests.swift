import CryptoKit
import NIOSSH
import XCTest
@testable import Muxi

final class KnownHostStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUp() {
        super.setUp()
        suiteName = "KnownHostStoreTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    func testFirstConnectionRecordsTheFingerprint() throws {
        let store = KnownHostStore(defaults: defaults)
        let key = Self.makeKey()

        try store.verify(host: "example.test", port: 22, key: key)

        let recorded = try XCTUnwrap(store.hosts.first)
        XCTAssertEqual(store.hosts.count, 1)
        XCTAssertEqual(recorded.host, "example.test")
        XCTAssertEqual(recorded.port, 22)
        XCTAssertEqual(recorded.keyType, "ssh-ed25519")
        XCTAssertEqual(recorded.fingerprint, KnownHostStore.describe(key).fingerprint)
        XCTAssertTrue(recorded.fingerprint.hasPrefix("SHA256:"))
    }

    func testReconnectingWithTheSameKeyIsAccepted() throws {
        let store = KnownHostStore(defaults: defaults)
        let key = Self.makeKey()

        try store.verify(host: "example.test", port: 22, key: key)
        XCTAssertNoThrow(try store.verify(host: "example.test", port: 22, key: key))
        XCTAssertEqual(store.hosts.count, 1)
    }

    func testDefaultsObserverCanReadTheFingerprintDuringVerification() throws {
        let store = KnownHostStore(defaults: defaults)
        let key = Self.makeKey()
        let fingerprint = KnownHostStore.describe(key).fingerprint
        let observed = expectation(description: "Known hosts are readable during the defaults notification")
        let token = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: defaults, queue: nil
        ) { _ in
            XCTAssertEqual(store.host(for: "example.test", port: 22)?.fingerprint, fingerprint)
            XCTAssertEqual(store.hosts.map(\.fingerprint), [fingerprint])
            observed.fulfill()
        }
        defer { NotificationCenter.default.removeObserver(token) }

        try store.verify(host: "example.test", port: 22, key: key)
        wait(for: [observed], timeout: 1)
    }

    func testAChangedKeyIsRefusedWithADistinctError() throws {
        let store = KnownHostStore(defaults: defaults)
        let first = Self.makeKey()
        let second = Self.makeKey()
        try store.verify(host: "example.test", port: 22, key: first)

        XCTAssertThrowsError(try store.verify(host: "example.test", port: 22, key: second)) { error in
            guard case SSHTransportError.hostKeyChanged(let expected, let actual) = error else {
                return XCTFail("expected a host key change, got \(error)")
            }
            XCTAssertEqual(expected, KnownHostStore.describe(first).fingerprint)
            XCTAssertEqual(actual, KnownHostStore.describe(second).fingerprint)
        }
    }

    func testTheSameHostOnAnotherPortIsATrustDecisionOfItsOwn() throws {
        let store = KnownHostStore(defaults: defaults)
        try store.verify(host: "example.test", port: 22, key: Self.makeKey())

        XCTAssertNoThrow(try store.verify(host: "example.test", port: 2222, key: Self.makeKey()))
        XCTAssertEqual(store.hosts.count, 2)

        let otherPort = try XCTUnwrap(store.host(for: "example.test", port: 2222))
        store.forget(host: "example.test", port: 22)
        XCTAssertEqual(store.hosts, [otherPort])
    }

    func testFingerprintsSurviveARestart() throws {
        let key = Self.makeKey()
        try KnownHostStore(defaults: defaults).verify(host: "example.test", port: 22, key: key)

        // A second store over the same defaults stands in for a fresh launch.
        let reopened = KnownHostStore(defaults: defaults)
        XCTAssertEqual(reopened.hosts.count, 1)
        XCTAssertThrowsError(try reopened.verify(host: "example.test", port: 22, key: Self.makeKey()))
    }

    func testForgettingAHostReturnsItToFirstUse() throws {
        let store = KnownHostStore(defaults: defaults)
        try store.verify(host: "example.test", port: 22, key: Self.makeKey())
        let recorded = try XCTUnwrap(store.host(for: "example.test", port: 22))
        XCTAssertEqual(recorded, store.hosts.first)

        store.forget(recorded)

        XCTAssertNil(store.host(for: "example.test", port: 22))
        XCTAssertTrue(store.hosts.isEmpty)
        XCTAssertNoThrow(try store.verify(host: "example.test", port: 22, key: Self.makeKey()))
        store.forget(host: "example.test", port: 22)
        XCTAssertTrue(store.hosts.isEmpty)
    }

    private static func makeKey() -> NIOSSHPublicKey {
        NIOSSHPrivateKey(ed25519Key: Curve25519.Signing.PrivateKey()).publicKey
    }
}
