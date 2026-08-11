# 08 — Generate and import keys, and say so when one is old

**What to build:** Keys can be used but not made. There is no way to generate one inside the app, importing is undocumented, and an RSA key from 2014 gets exactly as much comment as a fresh ed25519 one — which is none.

Add generation of ed25519 keys, import of existing ones, and an advisory badge on any RSA key suggesting rotation, matching the design's "Rotate to ed25519". New keys go into the Keychain through `SSHKeyStore`, under the same access control ticket 04 adds.

Nothing is written to the Host. Completing a rotation means appending the new public key to the remote `authorized_keys`, and an app that gets that wrong locks the user out of their own machine — with no way back in, because the way back in was the key it just broke. The app generates the key and offers the public half for copying; putting it on the server is the user's move, and the screen should say so rather than leaving the user to discover that the button did less than its label implied.

The badge is advice, not an error state. An RSA key still connects, and nothing about it is blocked.

**Blocked by:** nothing. (If 04 lands first, new keys inherit its access control; if this lands first, 04 covers them when it does.)

**Status:** todo

- [ ] An ed25519 key can be generated in the app and is stored in the Keychain
- [ ] An existing private key can be imported, and a malformed one is rejected with a readable reason rather than stored broken
- [ ] The public half of any key can be copied
- [ ] RSA keys carry an advisory rotation badge, and still connect normally
- [ ] The rotation flow states plainly that the public key must be added to the Host by the user
- [ ] Nothing in this ticket writes to a Host
- [ ] A test covers generation, import of a valid key and rejection of a malformed one
