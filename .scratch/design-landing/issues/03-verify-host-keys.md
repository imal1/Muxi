# 03 — Remember a Host's key on first connection and refuse it if it changes

**What to build:** Today every Host key is accepted without question, and the user's password is then sent over that unverified connection — so anyone able to answer at the address the user typed receives it. Replace this with trust on first use: record the Host's key fingerprint the first time a Session is established, compare on every later connection, and refuse with a distinct, recognisable error if it has changed.

The refusal needs to reach the user as something clearly different from a wrong password. Ticket 11 gives it a proper screen; until then surfacing it through the existing status text is enough, as long as the wording distinguishes it.

The Profile editor must not offer credential types the Transport cannot actually use. Keychain storage, private key and agent authentication are all out of scope here — so those options should not be selectable until they exist.

**Blocked by:** None — can start immediately.

**Status:** ready-for-agent

- [ ] Connecting to a Host for the first time records its key fingerprint
- [ ] Reconnecting to a Host whose key is unchanged proceeds without prompting
- [ ] Connecting to a Host whose key has changed fails, and the failure is distinguishable from an authentication failure
- [ ] The stored fingerprints survive an app restart
- [ ] Credential types the Transport cannot use are not offered as selectable options
- [ ] A test covers the changed-key path without requiring a real server
