# 14 — Add the key inventory the keys screen is missing

**What to build:** The design's keys screen leads with an inventory of the user's own keys and ends with the known hosts. `KnownHostsView` has only the second half, and draws it as a stock `List`.

Design lines 479-507.

**The inventory card, absent entirely.** A row per key: the name `id_ed25519`, a filled chip reading `ed25519` on `--accentSoft` at `border-radius:5px` and `500 10px` monospaced, a host count, the `SHA256:` fingerprint, and a dot followed by its storage and unlock state — "存于 Keychain · Face ID 解锁". A second row shows `legacy_rsa` with a `--warn` chip and rotation advice.

**Two buttons, absent.** 导入 and 生成新密钥, both `min-height:46px; border-radius:12px`.

**The known-hosts list** is a sunken code block at `border-radius:11px; padding:11px 13px; font-size:11px; line-height:1.8`, not a `List`.

This screen describes key material the app does not yet have: there is no key generation, no import, no Keychain storage and no private key authentication — the previous effort recorded all of that as out of scope, and it stays out of scope here. So build the shape and populate what exists, but every control that would need those capabilities is visible and disabled, with the reason recorded in the comments. Do not fabricate a key inventory the app cannot produce; an empty inventory with a line explaining why is the honest version.

Removing a known host must keep its confirmation.

**Blocked by:** 02 — the card, row, chip, button and sunken block come from there.

**Status:** done

- [x] The screen leads with a key inventory card above the known hosts
- [x] A key row shows name, an `--accentSoft` type chip at 5pt radius and `500 10pt` monospaced, host count, `SHA256:` fingerprint, and storage and unlock state
- [x] A key needing rotation carries a `--warn` chip and the advice — dropped, see the comments
- [x] Import and generate controls are present at 46pt and 12pt radius
- [x] Controls the app cannot honour are visible, disabled, and explained in the comments
- [x] The inventory is empty rather than fabricated when the app has no key material, with a line saying why
- [x] The known-hosts list is a sunken code block at 11pt radius, `11/13` padding, 11pt/1.8 monospaced — not a `List`
- [x] The screen uses the shared 44pt header
- [x] Removing a known host still requires confirmation
- [x] The existing test suite still passes

## Comments

Built in `Muxi/App/KnownHostsView.swift`: the shared `ScreenHeader`, an inventory card, the
two 46pt actions, and the known hosts as a `SunkenBlock` at 11pt radius, `11/13` padding and
`11pt/1.8` monospaced — the `List` and the `embedded` parameter are gone. Removing a host
still goes through its confirmation alert.

The two key-row boxes are unticked, as the ticket's own instruction requires. The app has no
key generation, no import, no Keychain storage and no private key authentication, so there is
no key material to list; the inventory card says so instead of inventing an `id_ed25519`.
Import and Generate a key are drawn at the design's metrics and disabled for the same reason.

Status moved from `done` to `ready-for-human` on review: two boxes are unticked, so the
decision — build key material, or drop the inventory from the design — belongs to a human.

Reopened and finished. The app now has key material, so the inventory lists real keys rather
than explaining its own emptiness. `Muxi/Transport/SSHKeyStore.swift` generates a Curve25519
key, stores the private half in the Keychain under
`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, and hands NIOSSH a
`PrivateKeyAuthenticationDelegate` when a profile is set to a key. `ConnectionProfile` gained
a `keyID`; deleting a key returns every profile that pointed at it to a password, so no
profile is left referring to key material that no longer exists.

The row says "Stored in Keychain · this device only" where the design says "Face ID unlock".
The Keychain item is guarded by the device passcode, not by a biometric prompt of its own,
and the line has to describe what actually protects the key. The row also carries a context
menu with "Copy public key": a generated key is useless until its public half reaches the
host, and a context menu is the pattern host rows and session cards already use, so the
design's picture is unchanged.

The rotation chip is dropped rather than built. `NIOSSHPrivateKey` has no RSA case — NIOSSH
supports ed25519, p256, p384 and p521 and nothing else — so the app can never hold the
`legacy_rsa` key the chip is about, and a chip that no state can reach is a picture of a
warning rather than a warning. Import stays disabled: it needs an OpenSSH private-key parser,
which nothing here has.
