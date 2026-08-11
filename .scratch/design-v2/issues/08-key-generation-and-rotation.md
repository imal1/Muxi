# 08 — Generate and import keys, and say so when one is old

**What to build:** Keys can be used but not made. There is no way to generate one inside the app, importing is undocumented, and an RSA key from 2014 gets exactly as much comment as a fresh ed25519 one — which is none.

Add generation of ed25519 keys, import of existing ones, and an advisory badge on any RSA key suggesting rotation, matching the design's "Rotate to ed25519". New keys go into the Keychain through `SSHKeyStore`, under the same access control ticket 04 adds.

Nothing is written to the Host. Completing a rotation means appending the new public key to the remote `authorized_keys`, and an app that gets that wrong locks the user out of their own machine — with no way back in, because the way back in was the key it just broke. The app generates the key and offers the public half for copying; putting it on the server is the user's move, and the screen should say so rather than leaving the user to discover that the button did less than its label implied.

The badge is advice, not an error state. An RSA key still connects, and nothing about it is blocked.

**Blocked by:** nothing. (If 04 lands first, new keys inherit its access control; if this lands first, 04 covers them when it does.)

**Status:** done

- [x] An ed25519 key can be generated in the app and is stored in the Keychain
- [x] An existing private key can be imported, and a malformed one is rejected with a readable reason rather than stored broken
- [x] The public half of any key can be copied
- [ ] RSA keys carry an advisory rotation badge, and still connect normally — **not built; see below**
- [x] The rotation flow states plainly that the public key must be added to the Host by the user
- [x] Nothing in this ticket writes to a Host
- [x] A test covers generation, import of a valid key and rejection of a malformed one

## Comments

Generation was already here from an earlier ticket, so what this one adds is
import, the statement after generating, and an honest answer about RSA.

`OpenSSHPrivateKey` reads the `openssh-key-v1` container `ssh-keygen` has written
since 2014: base64 between the two markers, then SSH wire strings. It takes the
ed25519 seed out of the private section and refuses everything else **by name** —
a passphrase, a key type this app cannot sign with, and a file that is not a key
are three different problems with three different answers, and one "could not
import" would leave the user to guess which they have. Nothing refused is
written to the Keychain.

Import is `.fileImporter` over `.data`, because an OpenSSH private key file has
no extension and a narrower type would grey out the very file being looked for.
The key keeps the file's name, which is how a user with several tells them apart.

Generating now ends in a statement that the host does not have the key yet, with
Copy public key beside it. The app still writes nothing to a host: completing a
rotation is appending a line to `authorized_keys`, and an app that got that wrong
would lock the user out of the machine with the key it had just replaced.

**The RSA badge was not built, and the criterion as written cannot hold.** NIOSSH
signs with Curve25519 and the NIST curves and has no RSA at all, so "an RSA key
still connects normally" is not true of this app and never has been: an RSA key
stored here could never authenticate. Import therefore refuses `ssh-rsa` with a
sentence saying so and pointing at generation, which is the useful half of the
advice the badge was meant to carry. With no RSA key able to exist in the store,
a badge keyed on the key type would be a branch nothing can reach, so the type
chip was made to read the stored type rather than the hardcoded `ed25519` and
left at that. Supporting RSA properly means signing outside NIOSSH's key types,
which is a different ticket.

Two tests cover the parser and the store: a key built to the same format as
`ssh-keygen`'s imports with the public half it already had — checked against the
private half read back out of the Keychain — and junk, a truncated file, an
`ssh-rsa` key and a passphrase-protected one are each refused with their own
error. The fixtures are built in the test rather than checked in, since a real
key file in the repository is a private key in the repository whatever it was
generated for.

Verified in the simulator: the Import button is live, generating writes a key
that lists as `ed25519` with its fingerprint, and the statement appears with
Copy public key. Picking a file through the document picker is not covered —
there is no key file on this simulator to pick — so the file-reading side rests
on the parser tests.
