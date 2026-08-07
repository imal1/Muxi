# Session reports "connected" even when the Host refuses a PTY or shell

Status: ready-for-agent

## Problem

In `SSHTransport.openShell`, all three channel requests are fired with `wantReply: false` and nothing is awaited:

```swift
child.triggerUserOutboundEvent(SSHChannelRequestEvent.PseudoTerminalRequest(wantReply: false, …), promise: nil)
// EnvironmentRequest(wantReply: false) …
child.triggerUserOutboundEvent(SSHChannelRequestEvent.ShellRequest(wantReply: false), promise: nil)
```

`connect` then yields `.connected` immediately. If the Host refuses the pseudo-terminal or the shell, the app shows a connected Session with a permanently blank terminal and no error anywhere.

## Fix

Send `ShellRequest` with `wantReply: true` and await the reply before yielding `.connected`; surface a failure as `.disconnected(error)`. Consider the same for `PseudoTerminalRequest` — a refused PTY is equally fatal to a terminal, and environment requests are the one case where `wantReply: false` is genuinely fine (servers routinely reject unknown variables and it does not matter).

## Notes

Found while reviewing the design bundle against the codebase; unrelated to that work. This is also the seam that the third establishment Stage hangs off — see `docs/adr/0003-stages-are-reported-not-declared.md`.

## Comments

Fixed in 210509d, 95640b4. The pseudo-terminal and shell requests are sent with `wantReply: true` and awaited before `.connected` is yielded; a refusal surfaces as `SSHTransportError.pseudoTerminalRefused` or `.shellRefused` and reaches the failure screen. Environment requests still go unanswered on purpose.

The shell reply is also the third establishment stage, so ticket 10 hangs off the same seam.
