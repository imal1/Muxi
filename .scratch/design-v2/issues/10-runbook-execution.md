# 10 — Run a Runbook one step at a time, with the user as the judge

**What to build:** Ticket 05 stores multi-step Runbooks but offers no way to run one. The design shows `Run 3 steps` and `step by step`, and nothing about what those mean.

Running a step writes its text into the terminal and stops there. The user reads the output and taps for the next one.

The app does not decide whether a step succeeded, because it cannot. A byte stream carries no completion signal, and the alternative — matching the shell prompt to infer that a command finished — is fragile in general and breaks outright under tmux, which redraws the screen underneath. The confirmation in "step by step" comes from the person, not the program. This is ADR-0003's position on Stages, which are reported rather than declared, applied to a different problem: the app reports where it is in the list and does not pretend to know how the Host reacted.

Output goes to the terminal, where it already is. Do not open a panel to mirror it.

The progress control shows which step is next out of how many, offers the next step, and offers to stop. Stopping closes the control. It does not roll anything back — what has already been written to the shell has been run, and the app has no way to undo it, so the control should not suggest otherwise.

**Blocked by:** 05 (the Runbook model and its storage).

**Status:** todo

- [ ] A multi-step Runbook can be started from the Snippets tab and from the toolbar page
- [ ] Starting shows a progress control naming the next step and the total count
- [ ] Advancing writes exactly one step into the terminal and then waits
- [ ] The app never reports a step as succeeded or failed
- [ ] Step output appears in the terminal and nowhere else
- [ ] Stopping closes the control, rolls nothing back, and says nothing about undoing what already ran
- [ ] Leaving the terminal and returning finds the run still at the same step
- [ ] A test drives a three-step Runbook through the transport double and asserts one step is written per advance
