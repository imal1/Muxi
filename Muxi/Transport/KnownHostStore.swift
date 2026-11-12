#if canImport(CryptoKit)
import CryptoKit
#else
// The end-to-end harness builds the transport on Linux, where swift-crypto
// provides the same API under its own name.
import Crypto
#endif
import Foundation
import NIOCore
import NIOSSH

struct KnownHost: Codable, Equatable, Identifiable {
    var host: String
    var port: Int
    var keyType: String
    var fingerprint: String

    var id: String { "\(host):\(port)" }
}

/// Trust on first use, then pin: the first key seen for a host is recorded, and
/// every later connection to that host must present the same one.
///
/// The store holds fingerprints, which are public information, so user defaults
/// is enough. Credentials are a separate, larger piece of work.
final class KnownHostStore: @unchecked Sendable {
    static let shared = KnownHostStore()

    private let defaults: UserDefaults
    private let storageKey = "dev.imali.Muxi.knownHosts"
    // Verification runs on a NIO event loop thread, listing runs on the main actor.
    private let lock = NSLock()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var hosts: [KnownHost] {
        stored().values.sorted { $0.id < $1.id }
    }

    /// Records the key on first sight; afterwards throws if it has changed.
    func verify(host: String, port: Int, key: NIOSSHPublicKey) throws {
        let (keyType, fingerprint) = Self.describe(key)
        lock.lock()
        defer { lock.unlock() }

        var known = stored()
        let id = "\(host):\(port)"
        if let existing = known[id] {
            guard existing.fingerprint != fingerprint else { return }
            throw SSHTransportError.hostKeyChanged(expected: existing.fingerprint, actual: fingerprint)
        }
        known[id] = KnownHost(host: host, port: port, keyType: keyType, fingerprint: fingerprint)
        write(known)
    }

    /// Returns the host to first-use state, which is the only route back after a
    /// key change and is deliberately a separate, deliberate act.
    func forget(_ host: KnownHost) {
        lock.lock()
        defer { lock.unlock() }

        var known = stored()
        known[host.id] = nil
        write(known)
    }

    /// OpenSSH's own fingerprint form, so it can be compared against what
    /// `ssh-keygen -l` prints on the machine itself.
    static func describe(_ key: NIOSSHPublicKey) -> (keyType: String, fingerprint: String) {
        let openSSH = String(openSSHPublicKey: key)
        let fields = openSSH.split(separator: " ")
        let keyType = fields.first.map(String.init) ?? "unknown"
        let blob = fields.count > 1 ? Data(base64Encoded: String(fields[1])) : nil
        let digest = SHA256.hash(data: blob ?? Data(openSSH.utf8))
        let encoded = Data(digest).base64EncodedString().replacingOccurrences(of: "=", with: "")
        return (keyType, "SHA256:\(encoded)")
    }

    private func stored() -> [String: KnownHost] {
        guard let data = defaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([String: KnownHost].self, from: data) else {
            return [:]
        }
        return decoded
    }

    private func write(_ hosts: [String: KnownHost]) {
        guard let data = try? JSONEncoder().encode(hosts) else { return }
        defaults.set(data, forKey: storageKey)
    }
}

final class KnownHostsAuthenticationDelegate: NIOSSHClientServerAuthenticationDelegate {
    private let host: String
    private let port: Int
    private let store: KnownHostStore

    init(host: String, port: Int, store: KnownHostStore) {
        self.host = host
        self.port = port
        self.store = store
    }

    func validateHostKey(hostKey: NIOSSHPublicKey, validationCompletePromise: EventLoopPromise<Void>) {
        do {
            try store.verify(host: host, port: port, key: hostKey)
            validationCompletePromise.succeed(())
        } catch {
            validationCompletePromise.fail(error)
        }
    }
}
