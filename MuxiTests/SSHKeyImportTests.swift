import CryptoKit
import XCTest
@testable import Muxi

/// Taking a key the user already has. Generation is covered in
/// `SSHKeyStoreTests`; what is new here is reading an OpenSSH key file and
/// refusing the ones that cannot be used.
final class SSHKeyImportTests: XCTestCase {
    private var store: SSHKeyStore!

    override func setUp() {
        super.setUp()
        // Its own Keychain service, so a failure leaves nothing behind for the
        // next case — or for the app on the same simulator — to trip over.
        store = SSHKeyStore(service: "SSHKeyImportTests.\(UUID().uuidString)", requiresPresence: { false })
    }

    override func tearDown() {
        store.keys.forEach { store.delete($0) }
        store = nil
        super.tearDown()
    }

    func testAnExistingKeyIsImportedWithThePublicHalfItAlreadyHad() throws {
        let crypto = Curve25519.Signing.PrivateKey()
        let key: SSHKey
        do {
            key = try store.importKey(Self.keyFile(crypto), name: "work_key")
        } catch let error as SSHKeyStoreError {
            if case .keychain = error {
                throw XCTSkip("this host's Keychain refused the item: \(error.localizedDescription)")
            }
            throw error
        }

        XCTAssertEqual(key.name, "work_key")
        XCTAssertEqual(key.keyType, "ssh-ed25519")
        // The `authorized_keys` line the host already holds. A key that imported
        // as anything else would authenticate against nothing.
        XCTAssertEqual(key.publicKeyLine, Self.publicKeyLine(crypto))
        XCTAssertEqual(store.keys.map(\.publicKeyLine), [Self.publicKeyLine(crypto)])
        XCTAssertEqual(
            try KnownHostStore.describe(store.privateKey(key.id).publicKey).fingerprint,
            key.fingerprint,
            "the private half that was stored is the one the public line belongs to"
        )
    }

    /// Each refusal says which problem it is: a passphrase, a kind of key this
    /// app cannot sign with, and a file that is not a key at all need three
    /// different things from the user.
    func testAKeyThatCannotBeUsedIsRefusedByNameRatherThanStoredBroken() {
        XCTAssertThrowsError(try store.importKey("hello", name: "junk")) { error in
            XCTAssertEqual(error as? SSHKeyStoreError, .unreadable)
        }

        // The right header around a body that stops early, which is what a
        // half-selected copy and paste looks like.
        let truncated = """
        -----BEGIN OPENSSH PRIVATE KEY-----
        b3BlbnNzaC1rZXktdjEAAAAABG5vbmUAAAAEbm9uZQAAAAAAAAAB
        -----END OPENSSH PRIVATE KEY-----
        """
        XCTAssertThrowsError(try store.importKey(truncated, name: "junk")) { error in
            XCTAssertEqual(error as? SSHKeyStoreError, .unreadable)
        }

        let rsa = Self.keyFile(
            type: "ssh-rsa",
            publicKey: [UInt8](repeating: 7, count: 32),
            secret: [UInt8](repeating: 7, count: 64)
        )
        XCTAssertThrowsError(try store.importKey(rsa, name: "old")) { error in
            XCTAssertEqual(error as? SSHKeyStoreError, .unsupportedType("ssh-rsa"))
        }

        let locked = Self.keyFile(Curve25519.Signing.PrivateKey(), cipher: "aes256-ctr")
        XCTAssertThrowsError(try store.importKey(locked, name: "locked")) { error in
            XCTAssertEqual(error as? SSHKeyStoreError, .encrypted)
        }

        XCTAssertTrue(store.keys.isEmpty, "nothing refused was written to the Keychain")
    }

    func testInvalidEncodingAndWrongSizedSeedAreRejectedBeforeStorage() {
        let fixtures = [
            "-----BEGIN OPENSSH PRIVATE KEY-----\n%%%\n-----END OPENSSH PRIVATE KEY-----",
            "-----BEGIN OPENSSH PRIVATE KEY-----\nYWJj\n-----END OPENSSH PRIVATE KEY-----",
            Self.keyFile(publicKey: Array(repeating: 1, count: 32), secret: Array(repeating: 2, count: 63)),
            Self.keyFile(publicKey: Array(repeating: 1, count: 32), secret: Array(repeating: 2, count: 65))
        ]
        for fixture in fixtures {
            XCTAssertThrowsError(try OpenSSHPrivateKey.ed25519Seed(from: fixture)) {
                XCTAssertEqual($0 as? SSHKeyStoreError, .unreadable)
            }
        }
        XCTAssertTrue(store.keys.isEmpty)
    }

    // MARK: Fixtures

    /// What `ssh-keygen` writes, built here rather than checked in: a real key
    /// file in the repository is a private key in the repository, whatever it was
    /// generated for.
    private static func keyFile(
        _ crypto: Curve25519.Signing.PrivateKey,
        cipher: String = "none"
    ) -> String {
        let publicKey = Array(crypto.publicKey.rawRepresentation)
        return keyFile(
            cipher: cipher,
            publicKey: publicKey,
            secret: Array(crypto.rawRepresentation) + publicKey
        )
    }

    private static func keyFile(
        type: String = "ssh-ed25519",
        cipher: String = "none",
        publicKey: [UInt8],
        secret: [UInt8]
    ) -> String {
        var body = Array("openssh-key-v1\u{0}".utf8)
        body += string(cipher)
        body += string("none")                          // kdfname
        body += blob([])                                // kdfoptions
        body += [0, 0, 0, 1]                            // one key, as ssh-keygen writes
        body += blob(string(type) + blob(publicKey))

        var section = [UInt8](repeating: 0, count: 8)   // the two check integers
        section += string(type)
        section += blob(publicKey)
        section += blob(secret)
        section += string("muxi-test")
        body += blob(section)

        let base64 = Data(body).base64EncodedString(options: [.lineLength64Characters, .endLineWithLineFeed])
        return """
        -----BEGIN OPENSSH PRIVATE KEY-----
        \(base64)
        -----END OPENSSH PRIVATE KEY-----
        """
    }

    /// Built from the raw public bytes rather than by the code the store uses, so
    /// the assertion is against the format and not against itself.
    private static func publicKeyLine(_ crypto: Curve25519.Signing.PrivateKey) -> String {
        let blob = string("ssh-ed25519") + self.blob(Array(crypto.publicKey.rawRepresentation))
        return "ssh-ed25519 " + Data(blob).base64EncodedString()
    }

    private static func string(_ text: String) -> [UInt8] {
        blob(Array(text.utf8))
    }

    private static func blob(_ bytes: [UInt8]) -> [UInt8] {
        let length = UInt32(bytes.count)
        return [
            UInt8(truncatingIfNeeded: length >> 24),
            UInt8(truncatingIfNeeded: length >> 16),
            UInt8(truncatingIfNeeded: length >> 8),
            UInt8(truncatingIfNeeded: length)
        ] + bytes
    }
}
