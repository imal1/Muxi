# Every Host key is accepted without verification

Status: ready-for-human

## Problem

`SSHTransport` installs this as its server authentication delegate:

```swift
private final class AcceptAllHostKeysDelegate: NIOSSHClientServerAuthenticationDelegate {
    func validateHostKey(hostKey: NIOSSHPublicKey, validationCompletePromise: EventLoopPromise<Void>) {
        validationCompletePromise.succeed(())
    }
}
```

Any Host key is accepted, so there is no defence against an attacker who can answer at the address the user typed — they receive the user's password, since `SimplePasswordDelegate` sends it as soon as the (unverified) transport is up. `ConnectionProfile.password` is also a plain `String` held in memory with no Keychain involvement.

## Fix

Trust on first use, then pin: on the first connection to a Host, record the key fingerprint; on later connections, compare and refuse with a distinct error if it changed. A local fingerprint store plus the comparison replaces the delegate above. The design already has a screen for this ("已知主机" on the keys screen) and a fingerprint display for it.

Keychain storage and private key authentication are separate, larger pieces of work and are not part of this issue. Until they land, the authentication segmented control on the edit screen should not offer private key or Agent as selectable options — the UI should not advertise credentials the Transport cannot use.

## Notes

Found while reviewing the design bundle against the codebase; pre-dates that work. Marked `ready-for-human` because it is a security boundary and the trust-on-first-use prompt wording is a product decision.

## Comments

Fixed in 210509d, 95640b4. `KnownHostStore` records the host key fingerprint on first connection, keyed by host and port, and refuses a changed key with `SSHTransportError.hostKeyChanged` — wording that reads nothing like a wrong password. `KnownHostsView` shows what has been trusted; removing an entry, behind a confirmation, is the only route back.

Two decisions were taken without asking, both matching ticket 03: first use is recorded silently rather than behind a prompt, and the changed-key screen offers no way to continue anyway.

Still open, and still not this issue: `ConnectionProfile.password` is a plain `String`. It is now kept out of persistence entirely — a profile restored from disk asks for the password again — but Keychain storage and private key authentication remain separate work. Until they land, the editor shows private key and agent credentials as disabled.
