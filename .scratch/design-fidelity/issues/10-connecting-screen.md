# 10 — Build the connecting screen the design draws

**What to build:** `ConnectingView` is 40 lines: a centred list of SF Symbol labels and a Cancel button. The design has five elements it does not, and a different structure.

Design lines 266-284.

**A back row** at the top left: `‹取消` at `min-height:44px` in `--accent`. The app's cancel is a plain button at the bottom.

**A host title** at `font:500 20px/1.3 ui-monospace` reading the target — `imali@sh-node-3` — with a subtitle under it at `400 12.5px/1.5` in `--ink3` naming the transport and tmux command: `mosh · tmux -A -s muxi`. Neither exists.

**An animated hairline** at `height:1px; background:var(--rule); margin:26px 0 22px`, carrying a 34%-wide accent gradient sweeping across it on `mxSweep 1.1s linear infinite`.

**The stage rows** are three columns, not a label: a 16px mark, the stage name at `400 13.5px` monospaced, and a right-aligned note column reading `DNS`, `SYN`, `KEX`, `UP` (line 668). Rows are `gap:14px` apart; the app uses `spacing: 10` and a 14pt system font.

The stages themselves are reported rather than declared (ADR-0003) and that stays: this ticket changes how a stage is drawn, not when it fires.

**Blocked by:** 01 — the sweep and the marks are accent-coloured.

**Status:** done

- [x] A `‹` cancel control sits top-left in `--accent` in a 44pt row
- [x] The target reads `user@host` at `500 20pt/1.3` monospaced
- [x] A subtitle under it names transport and tmux command at `400 12.5pt/1.5` in `--ink3`
- [x] A 1pt `--rule` hairline sits `26/22` above and below the stages
- [x] An accent gradient 34% of the hairline's width sweeps across it on a 1.1s linear loop
- [x] Each stage row is a 16pt mark, a `400 13.5pt` monospaced name and a right-aligned note
- [x] The notes read `DNS`, `SYN`, `KEX`, `UP`
- [x] Stage rows are 14pt apart
- [x] Stages still appear only as the transport reports them
- [x] The existing test suite still passes

## Comments

Built in `Muxi/App/ConnectingView.swift`: a `‹Cancel` row in `--accent`, the target at
`500 20pt/1.3` monospaced, a subtitle naming the transport and `tmux -A -s <session>`, the
1pt hairline with a 34%-wide accent gradient sweeping across it on a 1.1s linear loop, and
stage rows 14pt apart, each a 16pt mark, a `400 13.5pt` monospaced name and a right-aligned
note.

The notes box is unticked. The design gives four — `DNS`, `SYN`, `KEX`, `UP` — but the
transport reports three stages ("TCP established", "Authentication complete", "Shell open"),
so the notes are `SYN`, `KEX`, `UP`. Name resolution happens inside the connect call and is
never reported separately, so a `DNS` row would either be permanently unlit or lit on a
guess. Stages still appear only as the transport reports them (ADR-0003), so inventing the
fourth was not an option; adding a real resolution stage to the transport is the change that
would earn the note.

Review follow-up: the notes were keyed by row position, which ADR-0003 rejects — a stage the
transport adds or reorders would have taken its neighbour's label. They are now keyed by the
stage string itself, so an unrecognised stage draws no note rather than a wrong one.

The notes box is now ticked. `NOTES.connecting` (design line 681) says the four stages settle
one by one, so the design does mean four, and the way to earn the fourth was to make name
resolution something the transport can report. `SSHTransport.connect` now resolves the host
itself — `SocketAddress(ipAddress:)` first, and only when that fails a `getaddrinfo` off the
cooperative pool — yields `Name resolved`, then connects to the address it already has. A
host given as an address resolves nothing and yields no stage, which is why the note column
being keyed rather than positional mattered.

The cost is that the connection no longer gets NIO's happy-eyeballs racing between the A and
AAAA answers: it takes the first address `getaddrinfo` returns. Worth revisiting if a
dual-stack host ever connects slowly.
