import CryptoKit
import Foundation
import LocalAuthentication
import NIOCore
import NIOSSH
import Security
import Synchronization

/// Supported SSH client key algorithms.
enum SSHKeyAlgorithm: String, Codable, CaseIterable, Sendable {
    case ed25519 = "ssh-ed25519"
    case p256 = "ecdsa-sha2-nistp256"
    case secureEnclaveP256 = "ecdsa-sha2-nistp256-se"

    var defaultBaseName: String {
        switch self {
        case .ed25519: return "id_ed25519"
        case .p256: return "id_ecdsa"
        case .secureEnclaveP256: return "id_se_p256"
        }
    }

    var isHardwareBacked: Bool { self == .secureEnclaveP256 }
}

/// One of the user's own keys, described by everything that is safe to show. The
/// private half stays in the Keychain item (or Secure Enclave) it was written to
/// and is read only when a connection needs to sign with it.
struct SSHKey: Identifiable, Equatable, Sendable {
    let id: UUID
    var name: String
    var createdAt: Date
    /// OpenSSH wire algorithm (`ssh-ed25519` or `ecdsa-sha2-nistp256`).
    var keyType: String
    var fingerprint: String
    /// The `authorized_keys` line.
    var publicKeyLine: String
    /// True when the private key is non-exportably bound to Apple Secure Enclave hardware.
    var isHardwareBacked = false
}

enum SSHKeyStoreError: LocalizedError, Equatable, Sendable {
    case keychain(OSStatus)
    case presenceRefused
    case missing
    case unreadable
    case encrypted
    case unsupportedType(String)
    case secureEnclaveUnavailable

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
            return "Muxi signs with ed25519 and ecdsa-sha2-nistp256 keys, and that is a \(type) key. Generate a key here and add its public half to the host."
        case .secureEnclaveUnavailable:
            return "Secure Enclave hardware keys are not available on this device."
        }
    }
}

/// Parsed OpenSSH v1 private key payload ready to store in Keychain.
enum ImportedOpenSSHKey: Equatable, Sendable {
    case ed25519(Data)
    case p256(Data)
}

/// Reads the private half out of an OpenSSH key file (`openssh-key-v1`).
enum OpenSSHPrivateKey {
    private static let header = "-----BEGIN OPENSSH PRIVATE KEY-----"
    private static let footer = "-----END OPENSSH PRIVATE KEY-----"
    private static let magic = Array("openssh-key-v1\u{0}".utf8)

    /// The 32-byte seed a `Curve25519.Signing.PrivateKey` is built from.
    static func ed25519Seed(from text: String) throws -> Data {
        switch try parse(from: text) {
        case .ed25519(let seed):
            return seed
        case .p256:
            throw SSHKeyStoreError.unsupportedType("ecdsa-sha2-nistp256")
        }
    }

    static func parse(from text: String) throws -> ImportedOpenSSHKey {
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
              reader.uint32() != nil,  // key count
              reader.blob() != nil,    // public section
              let privateSection = reader.blob() else {
            throw SSHKeyStoreError.unreadable
        }
        guard cipher == "none" else { throw SSHKeyStoreError.encrypted }

        var section = Reader(privateSection)
        guard section.uint32() != nil, section.uint32() != nil, let type = section.string() else {
            throw SSHKeyStoreError.unreadable
        }
        switch type {
        case "ssh-ed25519":
            guard section.blob() != nil, let secret = section.blob(), secret.count == 64 else {
                throw SSHKeyStoreError.unreadable
            }
            return .ed25519(Data(secret.prefix(32)))
        case "ecdsa-sha2-nistp256":
            guard let curve = section.string(), curve == "nistp256",
                  section.blob() != nil,
                  let scalarBytes = section.blob() else {
                throw SSHKeyStoreError.unreadable
            }
            let normalized = normalizeP256Scalar(scalarBytes)
            guard normalized.count == 32 else { throw SSHKeyStoreError.unreadable }
            return .p256(normalized)
        default:
            throw SSHKeyStoreError.unsupportedType(type)
        }
    }

    /// OpenSSH encodes the P-256 scalar as an mpint (potentially prefixed with 0x00
    /// or shorter than 32 bytes when leading bytes are zero).
    private static func normalizeP256Scalar(_ bytes: [UInt8]) -> Data {
        var trimmed = bytes
        while trimmed.count > 32, trimmed.first == 0 {
            trimmed.removeFirst()
        }
        if trimmed.count < 32 {
            trimmed = [UInt8](repeating: 0, count: 32 - trimmed.count) + trimmed
        }
        return Data(trimmed)
    }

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

/// Generates and holds the user's own keys: software Ed25519, software ECDSA P-256,
/// and hardware-isolated Apple Secure Enclave P-256 keys.
final class SSHKeyStore: Sendable {
    static let shared = SSHKeyStore()

    private struct StoredKey: Codable {
        var keyType: String
        var fingerprint: String
        var publicKeyLine: String
        var createdAt: Date
        var algorithm: SSHKeyAlgorithm?
    }

    private let service: String
    private let requiresPresence: @Sendable () -> Bool
    private let copyMatching: @Sendable (CFDictionary, UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus
    private let algorithmCache = Mutex<[UUID: SSHKeyAlgorithm]>([:])

    init(
        service: String = "dev.imali.Muxi.keys",
        requiresPresence: @escaping @Sendable () -> Bool = {
            UserDefaults.standard.object(forKey: SettingsKey.keyPresence) as? Bool ?? SettingsDefault.keyPresence
        },
        copyMatching: @escaping @Sendable (CFDictionary, UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus = SecItemCopyMatching
    ) {
        self.service = service
        self.requiresPresence = requiresPresence
        self.copyMatching = copyMatching
    }

    var keys: [SSHKey] {
        described().sorted { $0.createdAt < $1.createdAt }
    }

    func key(_ id: UUID) -> SSHKey? {
        keys.first { $0.id == id }
    }

    @discardableResult
    func generate(algorithm: SSHKeyAlgorithm = .ed25519) throws -> SSHKey {
        let presence = requiresPresence()
        let raw: Data
        let described: (keyType: String, fingerprint: String, publicKeyLine: String)

        switch algorithm {
        case .ed25519:
            let crypto = Curve25519.Signing.PrivateKey()
            raw = crypto.rawRepresentation
            described = Self.describe(NIOSSHPrivateKey(ed25519Key: crypto).publicKey)
        case .p256:
            let crypto = P256.Signing.PrivateKey()
            raw = crypto.rawRepresentation
            described = Self.describe(NIOSSHPrivateKey(p256Key: crypto).publicKey)
        case .secureEnclaveP256:
            guard SecureEnclave.isAvailable else {
                throw SSHKeyStoreError.secureEnclaveUnavailable
            }
            let access = Self.secureEnclaveAccessControl(presence: presence)
            let enclaveKey = try SecureEnclave.P256.Signing.PrivateKey(
                compactRepresentable: true,
                accessControl: access
            )
            raw = enclaveKey.dataRepresentation
            described = Self.describe(NIOSSHPrivateKey(secureEnclaveP256Key: enclaveKey).publicKey)
        }

        let key = SSHKey(
            id: UUID(),
            name: nextName(algorithm.defaultBaseName),
            createdAt: Date(),
            keyType: described.keyType,
            fingerprint: described.fingerprint,
            publicKeyLine: described.publicKeyLine,
            isHardwareBacked: algorithm.isHardwareBacked
        )
        try add(key, algorithm: algorithm, raw: raw, presence: algorithm.isHardwareBacked ? false : presence)
        algorithmCache.withLock { $0[key.id] = algorithm }
        return key
    }

    @discardableResult
    func importKey(_ text: String, name: String) throws -> SSHKey {
        let parsed = try OpenSSHPrivateKey.parse(from: text)
        let algorithm: SSHKeyAlgorithm
        let raw: Data
        let described: (keyType: String, fingerprint: String, publicKeyLine: String)

        switch parsed {
        case .ed25519(let seed):
            guard let crypto = try? Curve25519.Signing.PrivateKey(rawRepresentation: seed) else {
                throw SSHKeyStoreError.unreadable
            }
            algorithm = .ed25519
            raw = crypto.rawRepresentation
            described = Self.describe(NIOSSHPrivateKey(ed25519Key: crypto).publicKey)
        case .p256(let scalar):
            guard let crypto = try? P256.Signing.PrivateKey(rawRepresentation: scalar) else {
                throw SSHKeyStoreError.unreadable
            }
            algorithm = .p256
            raw = crypto.rawRepresentation
            described = Self.describe(NIOSSHPrivateKey(p256Key: crypto).publicKey)
        }

        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = SSHKey(
            id: UUID(),
            name: nextName(trimmed.isEmpty ? algorithm.defaultBaseName : trimmed),
            createdAt: Date(),
            keyType: described.keyType,
            fingerprint: described.fingerprint,
            publicKeyLine: described.publicKeyLine,
            isHardwareBacked: false
        )
        try add(key, algorithm: algorithm, raw: raw, presence: requiresPresence())
        algorithmCache.withLock { $0[key.id] = algorithm }
        return key
    }

    func delete(_ key: SSHKey) {
        algorithmCache.withLock { $0[key.id] = nil }
        SecItemDelete(itemQuery(key.id) as CFDictionary)
    }

    func privateKey(_ id: UUID) throws -> NIOSSHPrivateKey {
        let raw = try rawKey(id)
        let algorithm = algorithmCache.withLock { $0[id] } ?? (raw.count == 32 ? .ed25519 : .secureEnclaveP256)

        switch algorithm {
        case .ed25519:
            guard let crypto = try? Curve25519.Signing.PrivateKey(rawRepresentation: raw) else {
                throw SSHKeyStoreError.missing
            }
            return NIOSSHPrivateKey(ed25519Key: crypto)
        case .p256:
            guard let crypto = try? P256.Signing.PrivateKey(rawRepresentation: raw) else {
                throw SSHKeyStoreError.missing
            }
            return NIOSSHPrivateKey(p256Key: crypto)
        case .secureEnclaveP256:
            let context = LAContext()
            context.localizedReason = String(localized: "Unlock the SSH key to connect", in: AppLanguage.stored.locale)
            guard let enclaveKey = try? SecureEnclave.P256.Signing.PrivateKey(
                dataRepresentation: raw,
                authenticationContext: context
            ) else {
                throw SSHKeyStoreError.missing
            }
            return NIOSSHPrivateKey(secureEnclaveP256Key: enclaveKey)
        }
    }

    func applyPresenceRequirement(_ required: Bool) throws {
        for key in keys where !key.isHardwareBacked {
            let algorithm = algorithmCache.withLock { $0[key.id] } ?? .ed25519
            let raw = try rawKey(key.id)
            SecItemDelete(itemQuery(key.id) as CFDictionary)
            do {
                try add(key, algorithm: algorithm, raw: raw, presence: required)
            } catch {
                try? add(key, algorithm: algorithm, raw: raw, presence: !required)
                throw error
            }
        }
    }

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

    private func add(_ key: SSHKey, algorithm: SSHKeyAlgorithm, raw: Data, presence: Bool) throws {
        let stored = StoredKey(
            keyType: key.keyType,
            fingerprint: key.fingerprint,
            publicKeyLine: key.publicKeyLine,
            createdAt: key.createdAt,
            algorithm: algorithm
        )
        var attributes = itemQuery(key.id)
        attributes[kSecAttrLabel as String] = key.name
        attributes[kSecAttrGeneric as String] = try JSONEncoder().encode(stored)
        attributes[kSecValueData as String] = raw
        attributes.merge(Self.protection(presence: presence)) { current, _ in current }

        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else { throw SSHKeyStoreError.keychain(status) }
    }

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

    static func secureEnclaveAccessControl(presence: Bool) -> SecAccessControl {
        let flags: SecAccessControlCreateFlags = presence ? [.privateKeyUsage, .userPresence] : [.privateKeyUsage]
        return SecAccessControlCreateWithFlags(
            nil,
            kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            flags,
            nil
        )!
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
            let resolvedAlgorithm = stored.algorithm ?? (stored.keyType == "ecdsa-sha2-nistp256" ? .p256 : .ed25519)
            algorithmCache.withLock { $0[id] = resolvedAlgorithm }
            return SSHKey(
                id: id,
                name: name,
                createdAt: stored.createdAt,
                keyType: stored.keyType,
                fingerprint: stored.fingerprint,
                publicKeyLine: stored.publicKeyLine,
                isHardwareBacked: resolvedAlgorithm.isHardwareBacked
            )
        }

        guard let raw = try? rawKey(id), let described = Self.describe(raw) else { return nil }
        return SSHKey(
            id: id,
            name: name,
            createdAt: row[kSecAttrCreationDate as String] as? Date ?? Date(),
            keyType: described.keyType,
            fingerprint: described.fingerprint,
            publicKeyLine: described.publicKeyLine,
            isHardwareBacked: false
        )
    }

    private static func describe(_ raw: Data) -> (keyType: String, fingerprint: String, publicKeyLine: String)? {
        guard let crypto = try? Curve25519.Signing.PrivateKey(rawRepresentation: raw) else { return nil }
        return describe(NIOSSHPrivateKey(ed25519Key: crypto).publicKey)
    }

    private static func describe(
        _ publicKey: NIOSSHPublicKey
    ) -> (keyType: String, fingerprint: String, publicKeyLine: String) {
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
