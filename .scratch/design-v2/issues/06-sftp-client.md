# 06 — Write a read-only SFTP client on the SSH subsystem channel

**What to build:** swift-nio-ssh gives the SSH transport and the channel machinery, and nothing else — there is no SFTP in it. The Files tab needs one, so write the read-only subset of SFTP version 3 over a subsystem channel: `SSH_FXP_INIT`/`VERSION` to negotiate, `OPENDIR`/`READDIR`/`CLOSE` to list, `OPEN`/`READ`/`CLOSE` to fetch, `STAT` for attributes, and `SSH_FXP_STATUS`/`HANDLE`/`DATA`/`NAME` on the way back.

No UI in this ticket. This is the protocol layer and it is the only part of Files that can be tested cleanly, so test it that way: drive encoded packets in and assert on what comes back out.

Resumption is why the offset matters. `SSH_FXP_READ` carries an explicit offset, so a transfer interrupted by a dropped connection resumes by reopening and reading from where it stopped — there is nothing extra to design for it, but the client's read interface has to expose the offset rather than hiding it behind a stream.

Parsing `ls -l` over an exec channel was rejected. It breaks on filenames containing spaces or newlines, and being wrong about filenames is the one thing a file browser cannot afford. Pulling in a second SSH implementation — libssh2 or similar — alongside swift-nio-ssh was also rejected, as too much surface for one feature.

The client opens its own SSH connection from a `ConnectionProfile`; it does not take a `TerminalSession`. See ADR-0005 for why the design's "transfers ride the same SSH connection" is not implementable.

Uploading, deleting and renaming are out of scope.

**Blocked by:** nothing.

**Status:** done

- [x] The client negotiates SFTP version 3 on a subsystem channel and reports a clear error when the Host offers no SFTP subsystem
- [x] Directories list with name, size, modification time and whether each entry is a directory
- [x] Filenames containing spaces, newlines and non-ASCII characters survive the round trip intact
- [x] Reads take an explicit offset, so an interrupted transfer resumes without refetching what arrived
- [x] `SSH_FXP_STATUS` failures surface as typed errors, not as empty results
- [x] The client is constructed from a `ConnectionProfile` and owns its own SSH connection
- [x] Tests drive encoded packets through the client and assert on decoded results, including a multi-packet `READDIR` and a resumed read

## Comments

Split in two. `SFTPClient` is the protocol and has no transport under it: packets
go out through a `send` closure and come back through `receive(_:)`, so every test
is a synchronous exchange of encoded bytes with no socket and no scheduling.
`SFTPConnection` is the thin part that puts it on a real subsystem channel.

Requests are keyed by their SFTP request id and parked as continuations under an
`NSLock`; `receive` reassembles the length-framed stream and resumes them. It
resumes *after* releasing the lock, because the tests' fake host answers from
inside `send` and would otherwise take the lock re-entrantly.

Filenames are read as bytes and decoded separately, which is what makes the space,
the newline and `文件.txt` survive — the reason `ls -l` was rejected in the first
place. `.` and `..` are dropped from a listing: they are the directory the caller
asked for and the one above it.

`read` takes the offset and the length and does one `SSH_FXP_READ`, opening and
closing around it. That is exactly the resumption story the ticket describes — a
transfer that stopped reopens and asks from where the bytes ran out — and it means
no read state has to survive a dropped connection. A short answer is not the end
of a file, so a caller reading a whole file asks until it comes back empty.

`SSH_FXP_STATUS` becomes `SFTPError.status(code:message:)`, except for EOF, which
ends a listing and empties a read rather than failing either. A packet that cannot
be parsed ends the whole conversation, not just its own request: the framing is
lengths this client can no longer trust.

Three things in `SSHTransport` were shared rather than copied: the bootstrap now
lives in `SSHTransport.openConnection`, so the known-hosts check and the credential
handling cannot drift apart between a terminal and a transfer, and the two channel
handlers became internal. `SSHInboundHandler` gained an `includesStandardError`
flag, off for SFTP — a warning printed by the host's login scripts would otherwise
be read as a packet and end the conversation.

Deviation from the design, already recorded in ADR-0005: the connection is the
client's own, so a key-authenticated profile asks for Face ID a second time when
Files opens.
