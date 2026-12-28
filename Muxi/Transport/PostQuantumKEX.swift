import CryptoKit
import Foundation

/// IETF `mlkem768x25519-sha256` post-quantum hybrid SSH key exchange built natively
/// on iOS 26 `CryptoKit.MLKEM768` (NIST FIPS 203) + `Curve25519.KeyAgreement`.
///
/// Wire format (OpenSSH 10+ default):
/// - `C_INIT`  = `mlkem768_ek (1184 B) || x25519_pub (32 B)` = 1216 bytes
/// - `S_REPLY` = `mlkem768_ct (1088 B) || x25519_pub (32 B)` = 1120 bytes
/// - `K`       = `SHA256(mlkem768_ss (32 B) || x25519_ss (32 B))` = 32 bytes
enum MLKEM768X25519KeyExchange {
    static let algorithmName = "mlkem768x25519-sha256"
    static let mlkemPublicKeyLength = 1184
    static let mlkemCiphertextLength = 1088
    static let x25519PublicKeyLength = 32
    static let clientInitLength = mlkemPublicKeyLength + x25519PublicKeyLength
    static let serverReplyLength = mlkemCiphertextLength + x25519PublicKeyLength

    enum Error: Swift.Error, Equatable, Sendable {
        case invalidClientInitLength(Int)
        case invalidServerReplyLength(Int)
        case invalidPeerPublicKey
    }

    struct ClientState {
        private let mlkemPrivateKey: MLKEM768.PrivateKey
        private let x25519PrivateKey: Curve25519.KeyAgreement.PrivateKey

        let clientInit: Data

        init() throws {
            let mlkem = try MLKEM768.PrivateKey.generate()
            let x25519 = Curve25519.KeyAgreement.PrivateKey()
            self.mlkemPrivateKey = mlkem
            self.x25519PrivateKey = x25519

            var payload = Data()
            payload.reserveCapacity(MLKEM768X25519KeyExchange.clientInitLength)
            payload.append(mlkem.publicKey.rawRepresentation)
            payload.append(x25519.publicKey.rawRepresentation)
            self.clientInit = payload
        }

        func finish(serverReply: Data) throws -> SymmetricKey {
            guard serverReply.count == MLKEM768X25519KeyExchange.serverReplyLength else {
                throw Error.invalidServerReplyLength(serverReply.count)
            }
            let ciphertext = serverReply.prefix(MLKEM768X25519KeyExchange.mlkemCiphertextLength)
            let serverX25519Bytes = serverReply.suffix(MLKEM768X25519KeyExchange.x25519PublicKeyLength)

            guard let serverX25519 = try? Curve25519.KeyAgreement.PublicKey(rawRepresentation: serverX25519Bytes) else {
                throw Error.invalidPeerPublicKey
            }

            let mlkemSecret = try mlkemPrivateKey.decapsulate(ciphertext)
            let x25519Secret = try x25519PrivateKey.sharedSecretFromKeyAgreement(with: serverX25519)
            return MLKEM768X25519KeyExchange.combineSecrets(mlkem: mlkemSecret, x25519: x25519Secret)
        }
    }

    struct ServerResult: Sendable {
        let serverReply: Data
        let sharedKey: SymmetricKey
    }

    static func respond(to clientInit: Data) throws -> ServerResult {
        guard clientInit.count == clientInitLength else {
            throw Error.invalidClientInitLength(clientInit.count)
        }
        let mlkemKeyBytes = clientInit.prefix(mlkemPublicKeyLength)
        let x25519KeyBytes = clientInit.suffix(x25519PublicKeyLength)

        guard let clientMLKEM = try? MLKEM768.PublicKey(rawRepresentation: mlkemKeyBytes),
              let clientX25519 = try? Curve25519.KeyAgreement.PublicKey(rawRepresentation: x25519KeyBytes) else {
            throw Error.invalidPeerPublicKey
        }

        let encapsulated = try clientMLKEM.encapsulate()
        let serverX25519 = Curve25519.KeyAgreement.PrivateKey()
        let x25519Secret = try serverX25519.sharedSecretFromKeyAgreement(with: clientX25519)

        var reply = Data()
        reply.reserveCapacity(serverReplyLength)
        reply.append(encapsulated.encapsulated)
        reply.append(serverX25519.publicKey.rawRepresentation)

        let combined = combineSecrets(mlkem: encapsulated.sharedSecret, x25519: x25519Secret)
        return ServerResult(serverReply: reply, sharedKey: combined)
    }

    private static func combineSecrets(mlkem: SymmetricKey, x25519: SharedSecret) -> SymmetricKey {
        var hasher = SHA256()
        mlkem.withUnsafeBytes { hasher.update(bufferPointer: $0) }
        x25519.withUnsafeBytes { hasher.update(bufferPointer: $0) }
        let digest = hasher.finalize()
        return SymmetricKey(data: digest)
    }
}
