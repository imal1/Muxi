# 10 — Show establishment Stage by Stage, and stop reporting success that did not happen

**What to build:** Connecting is currently opaque, and worse, it lies. The pseudo-terminal, environment and shell requests are all sent without waiting for a reply, and the Session reports itself connected immediately afterwards — so a Host that refuses to allocate a terminal produces a screen that claims success and then stays blank forever, with no error anywhere.

Fix that by sending the shell request expecting a reply and awaiting it before reporting connected. This is also what makes the third Stage real.

Then show establishment as its Stages settling one at a time rather than an indeterminate spinner: TCP established, authentication complete, shell open. Each is reported by the Transport as it completes and appended by the screen — there is no up-front declaration of how many there will be, because Mosh will have four and a future Transport may have a different set (ADR-0003). A sweep animation carries "still working"; the user can cancel at any point.

Automatic tmux attach is deliberately not a Stage. It is the first command written into the shell once the Session is up, and its output — including its failures, like tmux not being installed — belongs in the terminal where the user can read it.

**Blocked by:** 02 (the Stage event and the injected Transport), 05 (a Profile is needed to start an establishment from).

**Status:** ready-for-agent

- [x] A Host that refuses a pseudo-terminal or a shell produces a visible error, never a connected Session with a blank screen
- [x] The Session reports connected only after the shell is confirmed open
- [x] The connecting screen shows Stages appearing one at a time as they complete
- [x] Cancelling during establishment returns to the previous screen and tears down the attempt
- [x] The Stage list is built from what the Transport reports, with no hardcoded count
- [x] tmux attach output appears in the terminal, not as a Stage
- [x] A test drives Stages through the Transport double and asserts they are forwarded in order, with connected reported only after the last

## Comments

Implemented in 7d4b321, 210509d, 787ce52, 897a3d3, 95640b4.

`SSHTransport` reports TCP established, authentication complete and shell open, and the pseudo-terminal and shell requests are now awaited. tmux attach is written into the shell, not staged.
