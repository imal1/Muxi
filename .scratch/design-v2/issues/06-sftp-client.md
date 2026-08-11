# 06 — Write a read-only SFTP client on the SSH subsystem channel

**What to build:** swift-nio-ssh gives the SSH transport and the channel machinery, and nothing else — there is no SFTP in it. The Files tab needs one, so write the read-only subset of SFTP version 3 over a subsystem channel: `SSH_FXP_INIT`/`VERSION` to negotiate, `OPENDIR`/`READDIR`/`CLOSE` to list, `OPEN`/`READ`/`CLOSE` to fetch, `STAT` for attributes, and `SSH_FXP_STATUS`/`HANDLE`/`DATA`/`NAME` on the way back.

No UI in this ticket. This is the protocol layer and it is the only part of Files that can be tested cleanly, so test it that way: drive encoded packets in and assert on what comes back out.

Resumption is why the offset matters. `SSH_FXP_READ` carries an explicit offset, so a transfer interrupted by a dropped connection resumes by reopening and reading from where it stopped — there is nothing extra to design for it, but the client's read interface has to expose the offset rather than hiding it behind a stream.

Parsing `ls -l` over an exec channel was rejected. It breaks on filenames containing spaces or newlines, and being wrong about filenames is the one thing a file browser cannot afford. Pulling in a second SSH implementation — libssh2 or similar — alongside swift-nio-ssh was also rejected, as too much surface for one feature.

The client opens its own SSH connection from a `ConnectionProfile`; it does not take a `TerminalSession`. See ADR-0005 for why the design's "transfers ride the same SSH connection" is not implementable.

Uploading, deleting and renaming are out of scope.

**Blocked by:** nothing.

**Status:** todo

- [ ] The client negotiates SFTP version 3 on a subsystem channel and reports a clear error when the Host offers no SFTP subsystem
- [ ] Directories list with name, size, modification time and whether each entry is a directory
- [ ] Filenames containing spaces, newlines and non-ASCII characters survive the round trip intact
- [ ] Reads take an explicit offset, so an interrupted transfer resumes without refetching what arrived
- [ ] `SSH_FXP_STATUS` failures surface as typed errors, not as empty results
- [ ] The client is constructed from a `ConnectionProfile` and owns its own SSH connection
- [ ] Tests drive encoded packets through the client and assert on decoded results, including a multi-packet `READDIR` and a resumed read
