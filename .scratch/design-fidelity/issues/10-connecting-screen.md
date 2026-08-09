# 10 — Build the connecting screen the design draws

**What to build:** `ConnectingView` is 40 lines: a centred list of SF Symbol labels and a Cancel button. The design has five elements it does not, and a different structure.

Design lines 266-284.

**A back row** at the top left: `‹取消` at `min-height:44px` in `--accent`. The app's cancel is a plain button at the bottom.

**A host title** at `font:500 20px/1.3 ui-monospace` reading the target — `imali@sh-node-3` — with a subtitle under it at `400 12.5px/1.5` in `--ink3` naming the transport and tmux command: `mosh · tmux -A -s muxi`. Neither exists.

**An animated hairline** at `height:1px; background:var(--rule); margin:26px 0 22px`, carrying a 34%-wide accent gradient sweeping across it on `mxSweep 1.1s linear infinite`.

**The stage rows** are three columns, not a label: a 16px mark, the stage name at `400 13.5px` monospaced, and a right-aligned note column reading `DNS`, `SYN`, `KEX`, `UP` (line 668). Rows are `gap:14px` apart; the app uses `spacing: 10` and a 14pt system font.

The stages themselves are reported rather than declared (ADR-0003) and that stays: this ticket changes how a stage is drawn, not when it fires.

**Blocked by:** 01 — the sweep and the marks are accent-coloured.

**Status:** ready-for-agent

- [ ] A `‹` cancel control sits top-left in `--accent` in a 44pt row
- [ ] The target reads `user@host` at `500 20pt/1.3` monospaced
- [ ] A subtitle under it names transport and tmux command at `400 12.5pt/1.5` in `--ink3`
- [ ] A 1pt `--rule` hairline sits `26/22` above and below the stages
- [ ] An accent gradient 34% of the hairline's width sweeps across it on a 1.1s linear loop
- [ ] Each stage row is a 16pt mark, a `400 13.5pt` monospaced name and a right-aligned note
- [ ] The notes read `DNS`, `SYN`, `KEX`, `UP`
- [ ] Stage rows are 14pt apart
- [ ] Stages still appear only as the transport reports them
- [ ] The existing test suite still passes
