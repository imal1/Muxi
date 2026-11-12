# Editing over SSH, end to end

Device testing kept finding faults once a Session was connected and the user was editing — in vim, nano, the shell's line editor, a pager, tmux. The unit tests did not see them. The end-to-end bench drives real programs, and a real OpenSSH host, through Muxi's own pipeline and compares what Muxi would show with what tmux shows for the same bytes (ADR-0008).

The plan, the suites, how to run them and what they found: `docs/E2E-TESTING.md`. Entry point: `Scripts/e2e.sh`.

The bench stops at the UIKit boundary. The tickets here are what is left on the far side of it.
