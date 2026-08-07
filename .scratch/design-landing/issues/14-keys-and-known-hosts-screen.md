# 14 — Show the Hosts whose keys have been trusted

**What to build:** Ticket 03 records Host key fingerprints but keeps them invisible, so the user cannot check what the app has trusted, nor compare a fingerprint against what the machine itself reports — which is the only way trust on first use is actually worth anything.

Give them a screen listing every trusted Host with its fingerprint and key type, in monospace small enough to read and quiet enough not to compete with the rest of the screen. Trusting a Host again after a key change has to be possible, and it has to be a deliberate act rather than a convenient one — so removing an entry is available here, and that is the route back.

Credential management — importing and generating keys — is out of scope; it arrives with Keychain storage and private key authentication later.

**Blocked by:** 03 — there are no fingerprints to display until they are recorded.

**Status:** ready-for-agent

- [x] Every trusted Host is listed with its fingerprint and key type
- [x] Fingerprints are shown in full enough form to be compared against what a machine reports
- [x] An entry can be removed, and doing so returns that Host to first-use state
- [x] Removal requires confirmation
- [x] The screen is reachable from both the home screen and the Profile editor

## Comments

Implemented in 7d4b321, 210509d, 787ce52, 897a3d3, 95640b4.

Reachable from the home screen and from the profile editor; removal is behind a confirmation and is the only route back after a key change.
