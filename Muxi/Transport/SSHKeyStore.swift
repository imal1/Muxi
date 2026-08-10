import CryptoKit
import Foundation
import NIOCore
import NIOSSH
import Security

/// One of the user's own keys, described by everything that is safe to show. The
/// private half stays in the Keychain item it was written to and is read only when
/// a connection needs to sign with it.
struct SSHKey: Identifiable, Equatable {
    let id: UUID
    var name: String
    var createdAt: Date
    /// `ssh-ed25519`, as OpenSSH names it.
    var keyType: String
    var fingerprint: String

    /// The `authorized_keys` line, which is the only useful thing to do with a key
    /// the app just made: it has to reach the host somehow.
    var publicKeyLine: String
}

enum SSHKeyStoreError: LocalizedError {
    case keychain(OSStatus)

    var errorDescription: String? {
        switch self {
        case .keychain(let status):
            let message = SecCopyErrorMessageString(status, nil) as String? ?? "\(status)"
            return "The Keychain refused to store the key: \(message)"
        }
    }
}

/// Generates and holds the user's own keys.
///
/// ed25519 only, and that is a property of what the app can authenticate with
/// rather than a preference: NIOSSH signs with Curve25519 and the NIST curves and
/// has no RSA at all, so an RSA key could be stored here and never used.
final class SSHKeyStore {
    static let shared = SSHKeyStore()

    private let service: String

    init(service: String = "dev.imali.Muxi.keys") {
        self.service = service
    }

    /// Oldest first, so a generated key lands at the bottom of the card rather
    /// than reshuffling the ones above it.
    var keys: [SSHKey] {
        items()
            .compactMap { item in
                guard let described = Self.describe(item.raw) else { return nil }
                return SSHKey(
                    id: item.id,
                    name: item.name,
                    createdAt: item.createdAt,
                    keyType: described.keyType,
                    fingerprint: described.fingerprint,
                    publicKeyLine: described.publicKeyLine
                )
            }
            .sorted { $0.createdAt < $1.createdAt }
    }

    func key(_ id: UUID) -> SSHKey? {
        keys.first { $0.id == id }
    }

    @discardableResult
    func generate() throws -> SSHKey {
        let crypto = Curve25519.Signing.PrivateKey()
        let id = UUID()
        let name = nextName()
        let attributes: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: id.uuidString,
            kSecAttrLabel as String: name,
            // This key belongs to this phone. A backup restored onto another one
            // must not carry it, and nothing here is readable while locked.
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            kSecValueData as String: crypto.rawRepresentation
        ]
        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else { throw SSHKeyStoreError.keychain(status) }

        let described = Self.describe(crypto)
        return SSHKey(
            id: id,
            name: name,
            createdAt: Date(),
            keyType: described.keyType,
            fingerprint: described.fingerprint,
            publicKeyLine: described.publicKeyLine
        )
    }

    func delete(_ key: SSHKey) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key.id.uuidString
        ]
        SecItemDelete(query as CFDictionary)
    }

    /// The private half. The transport is the only caller.
    func privateKey(_ id: UUID) -> NIOSSHPrivateKey? {
        guard let raw = items().first(where: { $0.id == id })?.raw,
              let crypto = try? Curve25519.Signing.PrivateKey(rawRepresentation: raw) else {
            return nil
        }
        return NIOSSHPrivateKey(ed25519Key: crypto)
    }

    /// `id_ed25519`, the name OpenSSH would have given it, and a numbered suffix
    /// once that one is taken.
    private func nextName() -> String {
        let taken = Set(items().map(\.name))
        let base = "id_ed25519"
        guard taken.contains(base) else { return base }
        var suffix = 2
        while taken.contains("\(base)_\(suffix)") { suffix += 1 }
        return "\(base)_\(suffix)"
    }

    private func items() -> [(id: UUID, name: String, createdAt: Date, raw: Data)] {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecMatchLimit as String: kSecMatchLimitAll,
            kSecReturnAttributes as String: true,
            kSecReturnData as String: true
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let rows = result as? [[String: Any]] else {
            return []
        }
        return rows.compactMap { row in
            guard let account = row[kSecAttrAccount as String] as? String,
                  let id = UUID(uuidString: account),
                  let raw = row[kSecValueData as String] as? Data else {
                return nil
            }
            return (
                id,
                row[kSecAttrLabel as String] as? String ?? "id_ed25519",
                row[kSecAttrCreationDate as String] as? Date ?? Date(),
                raw
            )
        }
    }

    private static func describe(_ raw: Data) -> (keyType: String, fingerprint: String, publicKeyLine: String)? {
        guard let crypto = try? Curve25519.Signing.PrivateKey(rawRepresentation: raw) else { return nil }
        return describe(crypto)
    }

    /// The fingerprint comes from the same function the known hosts use, so a key
    /// the app made and a key the host reports are described the same way.
    private static func describe(
        _ crypto: Curve25519.Signing.PrivateKey
    ) -> (keyType: String, fingerprint: String, publicKeyLine: String) {
        let publicKey = NIOSSHPrivateKey(ed25519Key: crypto).publicKey
        let described = KnownHostStore.describe(publicKey)
        return (described.keyType, described.fingerprint, String(openSSHPublicKey: publicKey))
    }
}

/// Offers one key, once. A second offer of the same key would only be refused
/// again, and going round is how a client ends up locked out for rate limiting.
final class PrivateKeyAuthenticationDelegate: NIOSSHClientUserAuthenticationDelegate {
    private let username: String
    private let key: NIOSSHPrivateKey
    private var offered = false

    init(username: String, key: NIOSSHPrivateKey) {
        self.username = username
        self.key = key
    }

    func nextAuthenticationType(
        availableMethods: NIOSSHAvailableUserAuthenticationMethods,
        nextChallengePromise: EventLoopPromise<NIOSSHUserAuthenticationOffer?>
    ) {
        guard availableMethods.contains(.publicKey), !offered else {
            nextChallengePromise.succeed(nil)
            return
        }
        offered = true
        nextChallengePromise.succeed(
            NIOSSHUserAuthenticationOffer(username: username, serviceName: "", offer: .privateKey(.init(privateKey: key)))
        )
    }
}
