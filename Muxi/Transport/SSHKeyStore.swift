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
    /// Offered for import and not an OpenSSH private key, or one that has been
    /// cut short. Nothing was stored.
    case unreadable
    case encrypted
    /// An OpenSSH private key of a kind this app cannot sign with.
    case unsupportedType(String)

    var errorDescription: String? {
        switch self {
        case .keychain(let status):
            let message = SecCopyErrorMessageString(status, nil) as String? ?? "\(status)"
            return "The Keychain refused to store the key: \(message)"
        case .presenceRefused:
            return "The key is unlocked with Face ID and the check did not pass, so it was not read."
        case .missing:
            return "That key is no longer stored on this device."
        case .unreadable:
            return "That is not an OpenSSH private key, so nothing was stored. The file to import is the one without a .pub on the end."
        case .encrypted:
            return "That key is protected by a passphrase, which Muxi cannot ask for or remove. Import a copy with the passphrase taken off it."
        case .unsupportedType(let type):
            return "Muxi signs with ed25519 keys only, and that is a \(type) key. Generate an ed25519 key here and add its public half to the host."
        }
    }
}

/// Reads the private half out of an OpenSSH key file — the `openssh-key-v1`
/// format `ssh-keygen` has written since 2014.
///
/// Only the unencrypted ed25519 case is understood, and everything else is told
/// apart well enough to say which it was: a passphrase and an RSA key are
/// different problems with different answers, and "could not import" would leave
/// the user to guess which one they have.
enum OpenSSHPrivateKey {
    private static let header = "-----BEGIN OPENSSH PRIVATE KEY-----"
    private static let footer = "-----END OPENSSH PRIVATE KEY-----"
    private static let magic = Array("openssh-key-v1\u{0}".utf8)

    /// The 32-byte seed a `Curve25519.Signing.PrivateKey` is built from. OpenSSH
    /// stores 64: the seed followed by the public half, which is derived from it.
    static func ed25519Seed(from text: String) throws -> Data {
        let lines = text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
        guard lines.first == header, lines.last == footer, lines.count > 2 else {
            throw SSHKeyStoreError.unreadable
        }
        guard let decoded = Data(base64Encoded: lines.dropFirst().dropLast().joined()),
              Array(decoded.prefix(magic.count)) == magic else {
            throw SSHKeyStoreError.unreadable
        }

        var reader = Reader(Array(decoded.dropFirst(magic.count)))
        guard let cipher = reader.string(),
              reader.string() != nil,  // kdfname
              reader.blob() != nil,    // kdfoptions
              reader.uint32() != nil,  // how many keys, always 1 in practice
              reader.blob() != nil,    // the public half, which is in the private one too
              let privateSection = reader.blob() else {
            throw SSHKeyStoreError.unreadable
        }
        // Anything else is a passphrase-derived cipher, and what follows is
        // ciphertext rather than a key.
        guard cipher == "none" else { throw SSHKeyStoreError.encrypted }

        var section = Reader(privateSection)
        // Two check integers the format uses to notice a wrong passphrase. With
        // no passphrase they carry nothing.
        guard section.uint32() != nil, section.uint32() != nil, let type = section.string() else {
            throw SSHKeyStoreError.unreadable
        }
        guard type == "ssh-ed25519" else { throw SSHKeyStoreError.unsupportedType(type) }
        guard section.blob() != nil, let secret = section.blob(), secret.count == 64 else {
            throw SSHKeyStoreError.unreadable
        }
        return Data(secret.prefix(32))
    }

    /// The SSH wire format: 32-bit big-endian lengths in front of everything.
    private struct Reader {
        private let bytes: [UInt8]
        private var offset = 0

        init(_ bytes: [UInt8]) { self.bytes = bytes }

        mutating func uint32() -> UInt32? {
            guard offset + 4 <= bytes.count else { return nil }
            defer { offset += 4 }
            return bytes[offset..<offset + 4].reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
        }

        mutating func blob() -> [UInt8]? {
            guard let length = uint32(), offset + Int(length) <= bytes.count else { return nil }
            defer { offset += Int(length) }
            return Array(bytes[offset..<offset + Int(length)])
        }

        mutating func string() -> String? {
            blob().flatMap { String(bytes: $0, encoding: .utf8) }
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
            name: nextName("id_ed25519"),
            createdAt: Date(),
            keyType: described.keyType,
            fingerprint: described.fingerprint,
            publicKeyLine: described.publicKeyLine
        )
        try add(key, raw: crypto.rawRepresentation, presence: requiresPresence())
        return key
    }

    /// Takes a key the user already has. A file that is not a key, is encrypted,
    /// or is of a kind this app cannot sign with is refused by name — the point
    /// is to say which, rather than to store something broken and fail at the
    /// moment a connection needs it.
    @discardableResult
    func importKey(_ text: String, name: String) throws -> SSHKey {
        let seed = try OpenSSHPrivateKey.ed25519Seed(from: text)
        guard let crypto = try? Curve25519.Signing.PrivateKey(rawRepresentation: seed) else {
            throw SSHKeyStoreError.unreadable
        }
        let described = Self.describe(crypto)
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = SSHKey(
            id: UUID(),
            name: nextName(trimmed.isEmpty ? "id_ed25519" : trimmed),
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

    /// The name asked for — `id_ed25519` for a generated key, the file's own name
    /// for an imported one — with a numbered suffix once that one is taken.
    private func nextName(_ base: String) -> String {
        let taken = Set(described().map(\.name))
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
        context.localizedReason = String(localized: "Unlock the SSH key to connect", in: AppLanguage.stored.locale)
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
