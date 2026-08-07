# 11 — Turn a failed connection into a next action

**What to build:** When establishing a Session fails, the user currently gets a status string and nothing to do about it. Give failures a screen that explains what happened and offers the next step directly, rather than an acknowledgement button that leaves the user to navigate back and work out which field was wrong.

An authentication failure says what the Host refused and what it will accept, and its main action takes the user straight to the relevant part of the Profile. A Host key mismatch is presented differently and more seriously — it means the machine answering is not the one that answered last time — and does not offer a one-tap way to continue anyway.

The raw log of the failure is available but folded away: there when it is wanted, out of the way when it is not.

**Blocked by:** 03 (the changed-key failure is one of the cases this screen renders), 10 (establishment failures need to surface as distinguishable errors first).

**Status:** ready-for-agent

- [ ] An authentication failure names what the Host refused and what it will accept
- [ ] The main action leads to the part of the Profile that needs changing
- [ ] Retrying is available without editing anything
- [ ] A Host key mismatch is presented distinctly from an authentication failure and offers no one-tap continue
- [ ] A refused pseudo-terminal or shell reaches this screen rather than a blank terminal
- [ ] The raw failure log is available but collapsed by default
