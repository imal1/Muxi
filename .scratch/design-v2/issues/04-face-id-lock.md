# 04 — Gate the app and the stored keys behind Face ID

**What to build:** The design asks for Face ID in two places, and they are not the same thing. One is a door on the app: opening Muxi requires a successful check. The other is the access control on the Keychain items holding the SSH keys, labelled in the design as "In Keychain · unlocked with Face ID".

Only the second is a security boundary. Today a stored key can be read with no presence check at all, so anyone holding an unlocked phone has the user's private keys. Add `SecAccessControl` with `.userPresence` to the key items in `SSHKeyStore`, so the key cannot be read out until the check passes. Do this even though it is the less visible half.

Then add the app-open gate, because the design shows it and it costs one `LAContext` call. Add both under one settings toggle each, in the Security section the design already has.

Shipping only the app-open gate would be the worse outcome of the two: it looks like protection and is a curtain.

Handle the cases where the check cannot happen. A device with no biometry enrolled, or a user who declines, must fall back to the device passcode rather than locking the user out of their own keys.

**Blocked by:** nothing.

**Status:** todo

- [ ] SSH key items in the Keychain carry `.userPresence` access control
- [ ] Reading a key for a connection triggers the check, and a failed check fails the connection with a readable error
- [ ] Opening the app requires a check when the app-lock toggle is on
- [ ] Both toggles live in the Security section of Settings and survive a relaunch
- [ ] A device without enrolled biometry falls back to the passcode, and the user is never locked out of a key they own
- [ ] Declining the check leaves existing Sessions untouched rather than tearing them down
- [ ] A test covers the key store's behaviour when the presence check is refused
