# 05 — Save Profiles and list them on the home screen

**What to build:** Every connection is currently retyped from scratch into a four-field form, and nothing is remembered between launches. Give the user saved Profiles: a name, address, port, username, credential, Transport choice, environment variables, and whether to attach tmux automatically. They persist across restarts and appear as a list on the home screen, each showing enough at a glance — address, port, credential kind — to pick the right machine among several similar ones.

Tapping a Profile starts a Session. A Profile that failed on its last attempt says so in the list, so the same problem does not surprise the user twice.

The Profile editor is one screen, not a stack of sub-pages: the core fields, then segmented controls for credential type and Transport, then the tmux and environment sections. Options the app cannot yet honour — Mosh, private key and agent credentials — are visible but not selectable.

**Blocked by:** None — can start immediately.

**Status:** ready-for-agent

- [ ] A Profile can be created, edited and deleted, and survives an app restart
- [ ] The home screen lists saved Profiles with address, port and credential kind visible without tapping in
- [ ] Tapping a Profile starts a Session against that Host
- [ ] A Profile whose last attempt failed is marked as such in the list
- [ ] Environment variables set on a Profile reach the remote shell
- [ ] Automatic tmux attach, when enabled, runs as the first command in the Session and its output appears in the terminal
- [ ] Transport and credential options the app cannot honour are not selectable
