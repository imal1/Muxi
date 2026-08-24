# 10 — Run a Runbook one step at a time, with the user as the judge

**What to build:** Ticket 05 stores multi-step Runbooks but offers no way to run one. The design shows `Run 3 steps` and `step by step`, and nothing about what those mean.

Running a step writes its text into the terminal and stops there. The user reads the output and taps for the next one.

The app does not decide whether a step succeeded, because it cannot. A byte stream carries no completion signal, and the alternative — matching the shell prompt to infer that a command finished — is fragile in general and breaks outright under tmux, which redraws the screen underneath. The confirmation in "step by step" comes from the person, not the program. This is ADR-0003's position on Stages, which are reported rather than declared, applied to a different problem: the app reports where it is in the list and does not pretend to know how the Host reacted.

Output goes to the terminal, where it already is. Do not open a panel to mirror it.

The progress control shows which step is next out of how many, offers the next step, and offers to stop. Stopping closes the control. It does not roll anything back — what has already been written to the shell has been run, and the app has no way to undo it, so the control should not suggest otherwise.

**Blocked by:** 05 (the Runbook model and its storage).

**Status:** done

- [x] A multi-step Runbook can be started from the Snippets tab and from the toolbar page
- [x] Starting shows a progress control naming the next step and the total count
- [x] Advancing writes exactly one step into the terminal and then waits
- [x] The app never reports a step as succeeded or failed
- [x] Step output appears in the terminal and nowhere else
- [x] Stopping closes the control, rolls nothing back, and says nothing about undoing what already ran
- [x] Leaving the terminal and returning finds the run still at the same step
- [x] A test drives a three-step Runbook through the transport double and asserts one step is written per advance

## Comments

The run lives on `TerminalSession` — a `Runbook` and how many of its steps have
been written — which is the whole of "leaving the terminal and returning finds
the run at the same step". The session outlives every screen that shows it, so
there is no state to save and restore; `RunbookBar` is drawn from what the
session already publishes.

`advanceRunbook()` writes one step and a carriage return, then stops. It is the
only thing in the app that writes a Runbook step. Nothing listens for output,
nothing matches a prompt, and there is no success or failure anywhere in the
control — the bar shows `2/3` and the text of the next step, and that is all it
claims to know.

Stopping is `runbook = nil`. There is no "undo", no confirmation and no summary
of what ran, because the app has no idea what those commands did.

Starting from the Snippets tab needs a session, and that screen belongs to no
host: the Run button opens a confirmation dialog over the live sessions, or over
the Profiles when there are none, and starting one presents the terminal. The
toolbar's SNIP page now lists every entry rather than only the single-step ones;
tapping a multi-step entry there opens the bar instead of writing anything, and
long-pressing one does nothing, since editing a Runbook means editing all its
steps on its own screen.

The Snippets rows became a tap gesture rather than a `Button`, because the
Runbook card now holds a Run button and a button inside a button gives the tap
to both.

Verified in the simulator as far as the machine allows: the Runbook card with
its `step by step` tag and `Run 2 steps`, the dialog offering the Profile, and
the terminal opening on it. The bar itself is not covered by a screenshot —
there is no SSH server here to connect to, so the terminal reaches the failure
screen instead — and rests on the test, which drives a three-step Runbook
through the transport double and asserts one write per advance, none on
starting, none past the last step, and none on stopping.
