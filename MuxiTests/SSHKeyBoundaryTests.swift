import CryptoKit
import NIOCore
import NIOPosix
import NIOSSH
import Security
import XCTest
@testable import Muxi

final class SSHKeyBoundaryTests: XCTestCase {
    func testKeyIsOfferedOnceAndOnlyWhenThePeerAcceptsPublicKeys() async throws {
        let key = NIOSSHPrivateKey(ed25519Key: Curve25519.Signing.PrivateKey())
        let delegate = PrivateKeyAuthenticationDelegate(username: "tester", key: key)
        let loop = MultiThreadedEventLoopGroup.singleton.next()
        func challenge(_ methods: NIOSSHAvailableUserAuthenticationMethods) async throws -> NIOSSHUserAuthenticationOffer? {
            let promise = loop.makePromise(of: NIOSSHUserAuthenticationOffer?.self)
            delegate.nextAuthenticationType(availableMethods: methods, nextChallengePromise: promise)
            return try await promise.futureResult.get()
        }

        let passwordOnly = try await challenge(.password)
        XCTAssertNil(passwordOnly)
        let first = try await challenge([.password, .publicKey])
        XCTAssertEqual(first?.username, "tester")
        guard case .privateKey(let offered) = first?.offer else { return XCTFail("Expected a key offer") }
        XCTAssertEqual(offered.publicKey, key.publicKey)
        let retry = try await challenge(.publicKey)
        XCTAssertNil(retry)
    }

    func testLegacyKeyMetadataIsRebuiltWithoutListingInvalidAccounts() throws {
        let id = UUID()
        let created = Date(timeIntervalSince1970: 1_700_000_000)
        let raw = Curve25519.Signing.PrivateKey().rawRepresentation
        let store = SSHKeyStore(copyMatching: { query, result in
            let rows: [[String: Any]] = [
                [kSecAttrAccount as String: "invalid"],
                [kSecAttrAccount as String: id.uuidString, kSecAttrCreationDate as String: created,
                 kSecAttrGeneric as String: Data([0])]
            ]
            let fields = query as? [String: Any]
            if fields?[kSecReturnAttributes as String] as? Bool == true {
                result?.pointee = rows as CFArray
            } else {
                XCTAssertEqual(fields?[kSecAttrAccount as String] as? String, id.uuidString)
                result?.pointee = raw as CFData
            }
            return errSecSuccess
        })
        XCTAssertEqual(store.keys.count, 1)
        let key = try XCTUnwrap(store.key(id))
        XCTAssertEqual(key.name, "id_ed25519")
        XCTAssertEqual(key.keyType, "ssh-ed25519")
        XCTAssertEqual(key.createdAt, created)
        XCTAssertEqual(key.fingerprint, try KnownHostStore.describe(store.privateKey(id).publicKey).fingerprint)
        XCTAssertNil(store.key(UUID()))
    }

    func testUnexpectedKeychainResultsAreMappedWithoutExposingKeyMaterial() {
        for (status, expected) in [
            (errSecItemNotFound, SSHKeyStoreError.missing), (errSecUserCanceled, .presenceRefused),
            (errSecAuthFailed, .presenceRefused), (errSecInteractionNotAllowed, .presenceRefused),
            (errSecParam, .keychain(errSecParam)), (errSecSuccess, .missing)
        ] {
            let store = SSHKeyStore(copyMatching: { _, _ in status })
            XCTAssertThrowsError(try store.privateKey(UUID())) {
                XCTAssertEqual($0 as? SSHKeyStoreError, expected)
            }
        }
        let truncated = SSHKeyStore(copyMatching: { _, result in
            result?.pointee = Data([7, 8]) as CFData
            return errSecSuccess
        })
        XCTAssertThrowsError(try truncated.privateKey(UUID())) {
            XCTAssertEqual($0 as? SSHKeyStoreError, .missing)
        }
    }

    func testImportFailureMessagesExplainWhatCanBeCorrected() {
        let cases: [(SSHKeyStoreError, String)] = [
            (.keychain(errSecParam), "Keychain"), (.presenceRefused, "Face ID"),
            (.missing, "no longer stored"), (.unreadable, "OpenSSH"),
            (.encrypted, "passphrase"), (.unsupportedType("ssh-rsa"), "ssh-rsa")
        ]
        for (error, detail) in cases {
            XCTAssertTrue(error.localizedDescription.contains(detail))
        }
    }
}
