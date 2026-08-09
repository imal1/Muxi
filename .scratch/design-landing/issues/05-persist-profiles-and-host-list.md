# 05 — Save Profiles and list them on the home screen

**What to build:** Every connection is currently retyped from scratch into a four-field form, and nothing is remembered between launches. Give the user saved Profiles: a name, address, port, username, credential, Transport choice, environment variables, and whether to attach tmux automatically. They persist across restarts and appear as a list on the home screen, each showing enough at a glance — address, port, credential kind — to pick the right machine among several similar ones.

Tapping a Profile starts a Session. A Profile that failed on its last attempt says so in the list, so the same problem does not surprise the user twice.

The Profile editor is one screen, not a stack of sub-pages: the core fields, then segmented controls for credential type and Transport, then the tmux and environment sections. Options the app cannot yet honour — Mosh, private key and agent credentials — are visible but not selectable.

**Blocked by:** None — can start immediately.

**Status:** ready-for-agent

- [x] A Profile can be created, edited and deleted, and survives an app restart
- [x] The home screen lists saved Profiles with address, port and credential kind visible without tapping in
- [x] Tapping a Profile starts a Session against that Host
- [x] A Profile whose last attempt failed is marked as such in the list
- [x] Environment variables set on a Profile reach the remote shell
- [x] Automatic tmux attach, when enabled, runs as the first command in the Session and its output appears in the terminal
- [x] Transport and credential options the app cannot honour are not selectable

## Comments

Implemented in 7d4b321, 210509d, 787ce52, 897a3d3, 95640b4.

`ProfileStore` persists everything except the password: storing that would mean plain text in user defaults, and Keychain work is out of scope, so a password is asked for once per launch instead. Environment variables reach the shell as `EnvironmentRequest`s — unverified against a real host.

Environment variables confirmed against the real host on 2026-08-09. `LC_MUXI=reached` was set on the Profile and `echo "LC_MUXI=[$LC_MUXI]"` in the remote shell printed `"LC_MUXI=[reached]"`.

A variable named `MUXI_CHECK` did *not* arrive, and that is the server's doing rather than the app's: this host runs `AcceptEnv LANG LC_*`, so sshd discards every other name. Anything a user sets outside that list is dropped before the shell sees it, whatever the app sends. Worth surfacing in the Profile editor one day; not a defect here.
