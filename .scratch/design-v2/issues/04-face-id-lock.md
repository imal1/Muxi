# 04 — Gate the app and the stored keys behind Face ID

**What to build:** The design asks for Face ID in two places, and they are not the same thing. One is a door on the app: opening Muxi requires a successful check. The other is the access control on the Keychain items holding the SSH keys, labelled in the design as "In Keychain · unlocked with Face ID".

Only the second is a security boundary. Today a stored key can be read with no presence check at all, so anyone holding an unlocked phone has the user's private keys. Add `SecAccessControl` with `.userPresence` to the key items in `SSHKeyStore`, so the key cannot be read out until the check passes. Do this even though it is the less visible half.

Then add the app-open gate, because the design shows it and it costs one `LAContext` call. Add both under one settings toggle each, in the Security section the design already has.

Shipping only the app-open gate would be the worse outcome of the two: it looks like protection and is a curtain.

Handle the cases where the check cannot happen. A device with no biometry enrolled, or a user who declines, must fall back to the device passcode rather than locking the user out of their own keys.

**Blocked by:** nothing.

**Status:** done

- [x] SSH key items in the Keychain carry `.userPresence` access control
- [x] Reading a key for a connection triggers the check, and a failed check fails the connection with a readable error
- [x] Opening the app requires a check when the app-lock toggle is on
- [x] Both toggles live in the Security section of Settings and survive a relaunch
- [x] A device without enrolled biometry falls back to the passcode, and the user is never locked out of a key they own
- [x] Declining the check leaves existing Sessions untouched rather than tearing them down
- [x] A test covers the key store's behaviour when the presence check is refused

## Comments

The Keychain half is the one that matters, so it is the one that is real. Each key
item is written with `SecAccessControlCreateWithFlags(kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
.userPresence)`, and `SSHKeyStore.privateKey(_:)` — the transport's only caller — is
the single call that reads `kSecValueData` and therefore the single call the check
gates. Everything the UI shows about a key (name, type, fingerprint, public line,
creation date) now lives in a JSON blob in the item's `kSecAttrGeneric` attribute, so
listing the keys reads attributes only and drawing a screen never asks for Face ID.
Items written before that blob existed are still described by reading the private
half; they predate the access control, so that read prompts for nothing.

An item's access control cannot be changed in place, so the settings toggle goes
through `applyPresenceRequirement(_:)`, which reads each key once, deletes it and
writes it back under the new protection — preserving `createdAt` through the metadata
blob so the list does not reshuffle. A failed write puts the key back the way it was
and throws; the switch only moves after the Keychain agrees, and the user sees the
Keychain's own sentence in an alert if it does not.

`privateKey(_:)` throws rather than returning an optional, so a refused check reaches
`SSHTransport` as `SSHKeyStoreError.presenceRefused` and the connection fails before a
socket is opened, with a sentence about why. `.missing` is still mapped to
`SSHTransportError.keyMissing`, which is the case the profile editor already handles.

`AppLock` is the visible half: `LAPolicy.deviceOwnerAuthentication`, which is Face ID
with the device passcode behind it. Where `canEvaluatePolicy` is false the app does not
lock at all — a device that cannot be asked must not hold the user out. The lock is a
`ZStack` cover over `RootTabView` rather than a replacement for it, so declining costs
the user their view of a session and not the session's connection.

**Deviation:** the design draws one Security toggle ("Require Face ID to open") and
treats the Keychain line as informational. The ticket asks for "one settings toggle
each", so two live toggles shipped, and the second rewrites the stored items. Default
is app lock off, key presence on: the boundary holds unless the user turns it off, and
the curtain is offered rather than imposed.

The test refuses the check the way the Keychain does — a `copyMatching` double that
returns `errSecUserCanceled` for reads of `kSecReturnData` and passes attribute-only
queries through to the real Keychain. That covers both halves of the claim in one
case: the read is refused, and the key is still listed and still described afterwards.
