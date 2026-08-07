# Mosh wraps the SSH Transport rather than sitting beside it, and is deferred

`ARCHITECTURE.md` says "Mosh should be implemented as a separate transport, not as a special terminal mode". That is right about the seam but reads as though `MoshTransport` and `SSHTransport` are siblings. They are not. Mosh bootstraps over SSH: connect by SSH, run `mosh-server new -s -c 256 …` on the Host, read the `MOSH CONNECT <port> <key>` line it prints, close the SSH connection, then open the UDP session with that port and key. `MoshTransport` therefore *composes* `SSHTransport` for the bootstrap and discards it. Recording this because the natural reading of the existing sentence leads to reimplementing SSH connection and authentication from scratch inside the Mosh Transport.

Mosh is deferred past the first UI pass. There is no Swift implementation of the State Synchronization Protocol to lean on, so the datagram framing and state synchronisation have to be written by hand on NIO — the largest single piece of work in the project. The 30-second background grace plus foreground auto-reconnect from ADR-0001 covers ordinary app-switching, and shipping that first produces the number that decides Mosh's priority: how often a return to the foreground actually lands outside the grace window.

## Consequences

Unconfirmed text — the greyed local echo that appears on four screens of the design — arrives with Mosh and not before. It belongs in `TerminalCore` as a flag bit on the cell, not in the UI, because it is buffer state that gets rewritten when the Host acknowledges. Faking it under SSH was rejected: without Mosh there is no acknowledgement event, so the moment to turn grey text black could only be guessed, and guessing wrong is worse than not showing it.

The latency sparkline is Mosh data too — it is specified as the last twelve round trips, and SSH offers no clean equivalent (`keepalive@openssh.com` is a custom global request and swift-nio-ssh models global requests as a closed enum; RFC 4254 requires `want_reply` to be false on `window-change`). The sparkline component ships now rendering a flat, uncoloured baseline from an empty sample array, so that the layout does not reflow when Mosh fills it in. It never renders synthetic values: a fabricated latency reading is something a user makes reconnect decisions on.

Because Mosh replaces the shell-open step with its own two steps, Sessions have three Stages under SSH (TCP, authentication, shell) and four under Mosh (TCP, authentication, mosh-server, UDP established). See ADR-0003.
