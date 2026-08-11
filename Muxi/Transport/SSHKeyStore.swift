import CryptoKit
import Foundation
import LocalAuthentication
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

enum SSHKeyStoreError: LocalizedError, Equatable {
    case keychain(OSStatus)
    /// The Keychain asked for Face ID, the passcode, or both, and did not get a
    /// pass. The key stays where it is.
    case presenceRefused
    case missing

    var errorDescription: String? {
        switch self {
        case .keychain(let status):
            let message = SecCopyErrorMessageString(status, nil) as String? ?? "\(status)"
            return "The Keychain refused to store the key: \(message)"
        case .presenceRefused:
            return "The key is unlocked with Face ID and the check did not pass, so it was not read."
        case .missing:
            return "That key is no longer stored on this device."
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

    /// Everything about a key that is safe to show, written into the item's own
    /// attributes so that listing the keys never reads the private half — and so
    /// never asks the user for Face ID to draw a screen.
    private struct StoredKey: Codable {
        var keyType: String
        var fingerprint: String
        var publicKeyLine: String
        var createdAt: Date
    }

    private let service: String
    private let requiresPresence: () -> Bool
    /// Injected so a test can refuse the presence check the way the Keychain does.
    private let copyMatching: (CFDictionary, UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus

    init(
        service: String = "dev.imali.Muxi.keys",
        requiresPresence: @escaping () -> Bool = {
            UserDefaults.standard.object(forKey: SettingsKey.keyPresence) as? Bool ?? SettingsDefault.keyPresence
        },
        copyMatching: @escaping (CFDictionary, UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus = SecItemCopyMatching
    ) {
        self.service = service
        self.requiresPresence = requiresPresence
        self.copyMatching = copyMatching
    }

    /// Oldest first, so a generated key lands at the bottom of the card rather
    /// than reshuffling the ones above it.
    var keys: [SSHKey] {
        described().sorted { $0.createdAt < $1.createdAt }
    }

    func key(_ id: UUID) -> SSHKey? {
        keys.first { $0.id == id }
    }

    @discardableResult
    func generate() throws -> SSHKey {
        let crypto = Curve25519.Signing.PrivateKey()
        let described = Self.describe(crypto)
        let key = SSHKey(
            id: UUID(),
            name: nextName(),
            createdAt: Date(),
            keyType: described.keyType,
            fingerprint: described.fingerprint,
            publicKeyLine: described.publicKeyLine
        )
        try add(key, raw: crypto.rawRepresentation, presence: requiresPresence())
        return key
    }

    func delete(_ key: SSHKey) {
        SecItemDelete(itemQuery(key.id) as CFDictionary)
    }

    /// The private half. The transport is the only caller, and this is the call
    /// the Keychain gates on the user being present.
    func privateKey(_ id: UUID) throws -> NIOSSHPrivateKey {
        // The read is `try`, not `try?`: a refused presence check is its own
        // sentence and must not be reported as a key that is no longer there.
        let raw = try rawKey(id)
        guard let crypto = try? Curve25519.Signing.PrivateKey(rawRepresentation: raw) else {
            throw SSHKeyStoreError.missing
        }
        return NIOSSHPrivateKey(ed25519Key: crypto)
    }

    /// Puts every stored key behind the presence check, or takes them out from
    /// behind it. An item's access control cannot be changed in place, so each key
    /// is read once — which the check itself gates while it is on — and written
    /// back. A write that fails is put back the way it was rather than dropped.
    func applyPresenceRequirement(_ required: Bool) throws {
        for key in keys {
            let raw = try rawKey(key.id)
            SecItemDelete(itemQuery(key.id) as CFDictionary)
            do {
                try add(key, raw: raw, presence: required)
            } catch {
                try? add(key, raw: raw, presence: !required)
                throw error
            }
        }
    }

    /// `id_ed25519`, the name OpenSSH would have given it, and a numbered suffix
    /// once that one is taken.
    private func nextName() -> String {
        let taken = Set(described().map(\.name))
        let base = "id_ed25519"
        guard taken.contains(base) else { return base }
        var suffix = 2
        while taken.contains("\(base)_\(suffix)") { suffix += 1 }
        return "\(base)_\(suffix)"
    }

    private func itemQuery(_ id: UUID) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: id.uuidString
        ]
    }

    private func add(_ key: SSHKey, raw: Data, presence: Bool) throws {
        let stored = StoredKey(
            keyType: key.keyType,
            fingerprint: key.fingerprint,
            publicKeyLine: key.publicKeyLine,
            createdAt: key.createdAt
        )
        var attributes = itemQuery(key.id)
        attributes[kSecAttrLabel as String] = key.name
        attributes[kSecAttrGeneric as String] = try JSONEncoder().encode(stored)
        attributes[kSecValueData as String] = raw
        attributes.merge(Self.protection(presence: presence)) { current, _ in current }

        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else { throw SSHKeyStoreError.keychain(status) }
    }

    /// This key belongs to this phone. A backup restored onto another one must not
    /// carry it, and nothing here is readable while the phone is locked.
    ///
    /// `.userPresence` is Face ID *or* the device passcode, in that order: a phone
    /// with no biometry enrolled still asks, and a user who declines the scan is
    /// offered the passcode rather than shut out of their own key.
    private static func protection(presence: Bool) -> [String: Any] {
        guard presence,
              let control = SecAccessControlCreateWithFlags(
                  nil,
                  kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
                  .userPresence,
                  nil
              ) else {
            return [kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
        }
        return [kSecAttrAccessControl as String: control]
    }

    private func rawKey(_ id: UUID) throws -> Data {
        var query = itemQuery(id)
        query[kSecReturnData as String] = true
        let context = LAContext()
        context.localizedReason = String(localized: "Unlock the SSH key to connect")
        query[kSecUseAuthenticationContext as String] = context

        var result: CFTypeRef?
        let status = copyMatching(query as CFDictionary, &result)
        switch status {
        case errSecSuccess:
            guard let data = result as? Data else { throw SSHKeyStoreError.missing }
            return data
        case errSecItemNotFound:
            throw SSHKeyStoreError.missing
        case errSecUserCanceled, errSecAuthFailed, errSecInteractionNotAllowed:
            throw SSHKeyStoreError.presenceRefused
        default:
            throw SSHKeyStoreError.keychain(status)
        }
    }

    private func described() -> [SSHKey] {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecMatchLimit as String: kSecMatchLimitAll,
            kSecReturnAttributes as String: true
        ]
        var result: CFTypeRef?
        guard copyMatching(query as CFDictionary, &result) == errSecSuccess,
              let rows = result as? [[String: Any]] else {
            return []
        }
        return rows.compactMap(describe)
    }

    private func describe(_ row: [String: Any]) -> SSHKey? {
        guard let account = row[kSecAttrAccount as String] as? String,
              let id = UUID(uuidString: account) else {
            return nil
        }
        let name = row[kSecAttrLabel as String] as? String ?? "id_ed25519"
        if let blob = row[kSecAttrGeneric as String] as? Data,
           let stored = try? JSONDecoder().decode(StoredKey.self, from: blob) {
            return SSHKey(
                id: id,
                name: name,
                createdAt: stored.createdAt,
                keyType: stored.keyType,
                fingerprint: stored.fingerprint,
                publicKeyLine: stored.publicKeyLine
            )
        }

        // Written before the description was stored alongside the item. Those keys
        // predate the presence check as well, so reading one asks for nothing.
        guard let raw = try? rawKey(id), let described = Self.describe(raw) else { return nil }
        return SSHKey(
            id: id,
            name: name,
            createdAt: row[kSecAttrCreationDate as String] as? Date ?? Date(),
            keyType: described.keyType,
            fingerprint: described.fingerprint,
            publicKeyLine: described.publicKeyLine
        )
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
