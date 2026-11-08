# tmux is the oracle for what the terminal shows; xterm decides where they differ

The terminal's tests used to check sequences against answers written by hand. That finds the bugs someone already thought of, and the bugs that reached a device were the other kind: a sequence nobody had listed (`VPA`, which nano uses for every line it draws), or an interaction between two that each looked right alone (a line feed below a scroll region). The end-to-end bench (docs/E2E-TESTING.md) compares Muxi with a real terminal instead, and the choice of which real terminal is the decision recorded here.

xterm itself is the reference Muxi claims to be — `TERM=xterm-256color` — but it is an X11 program that cannot report its own screen. A purpose-built reference emulator in the test target would be a second implementation to keep correct, and its mistakes would agree with ours as often as not. tmux is a complete xterm-compatible emulator in wide daily use, it runs headless, and it will say exactly what it has on screen: every cell's text and attributes with `capture-pane -e`, the cursor, and the modes as format variables. It is also already a program Muxi users run, so its behaviour is the behaviour they see.

So tmux is the oracle. A program's raw output is captured with `pipe-pane`, fed to Muxi, and the two screens compared; keys go in through `send-keys -H` as the bytes Muxi's encoder produced.

Where tmux knowingly differs from xterm, xterm wins, because it is what the terminfo entry Muxi advertises describes and what programs on the host were written against. Those cases are taken out of the oracle suites and asserted explicitly in `XtermPolicyTests`, each with the reason: the cursor's column after a pending wrap, `CHT`/`HPR`/`VPR`/`REP` which tmux does not implement, `DECSTR` clearing attributes, mode 1048, insert-line outside the scroll region, invalid UTF-8 shown as U+FFFD rather than dropped, and the replies to queries, which tmux makes on the program's behalf.

One case runs the other way. With a wrap pending — the last column just written — erase-to-end-of-line and erase-characters erase nothing in tmux, VTE and xterm.js, which treat the cursor as past the last character, and erase that last cell in xterm and Alacritty. top writes its reverse header bar to the full width and then erases to the end of the line, so the xterm behaviour cuts the bar short. Muxi follows tmux and the majority there, and the oracle suites check it (`testEraseLineInPendingWrap`).

## Consequences

A new case is one line and needs no expected value: whatever tmux shows is the answer. The bench needs tmux on the machine running it, which is why it ships with a Docker image, and why the oracle suites skip rather than fail without it.

Muxi inherits tmux's view of character widths through glibc's `wcwidth`, which is also what programs on a Linux host use to lay out a line — the agreement that matters.

A disagreement is not automatically Muxi's bug. It is investigated, and when tmux is the one departing from xterm the case moves to the policy suite with the reason written down. Moving a case is a decision, not a way to make a red test green.
