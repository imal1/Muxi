import Foundation
import NIOCore
import NIOSSH

// The real `SSHKeyStore` keeps keys in the Keychain behind Face ID, which neither
// Linux nor a command-line test process has. The bench logs in with a password,
// so all `SSHTransport` needs from the store is the shape: a shared instance, a
// lookup that has nothing to give, and the delegate type it names.

enum SSHKeyStoreError: LocalizedError, Equatable {
    case missing

    var errorDescription: String? { "The bench stores no keys." }
}

final class SSHKeyStore {
    static let shared = SSHKeyStore()

    func privateKey(_ id: UUID) throws -> NIOSSHPrivateKey {
        throw SSHKeyStoreError.missing
    }
}

final class PrivateKeyAuthenticationDelegate: NIOSSHClientUserAuthenticationDelegate {
    init(username: String, key: NIOSSHPrivateKey) {}

    func nextAuthenticationType(
        availableMethods: NIOSSHAvailableUserAuthenticationMethods,
        nextChallengePromise: EventLoopPromise<NIOSSHUserAuthenticationOffer?>
    ) {
        nextChallengePromise.succeed(nil)
    }
}
