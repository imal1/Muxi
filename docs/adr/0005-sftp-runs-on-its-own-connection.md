# SFTP opens its own SSH connection rather than riding the Session's

The design says, in as many words, that "transfers ride the same SSH connection and resume after a drop". That is the natural design for a terminal app and it is not implementable here.

A Mosh Session has no SSH connection to ride. ADR-0002 records the bootstrap: connect by SSH, run `mosh-server`, read the connect line, **close the SSH connection**, then open the UDP session. Once a Mosh Session is up, the SSH connection it was born from is gone. There is no channel left to open an SFTP subsystem on.

That leaves three options, and only one survives.

Restricting Files to SSH Sessions makes a whole feature vanish based on a choice the user made on a different screen for a different reason. Transport is picked when saving a Profile, to decide how the connection behaves on a flaky network; nobody picking Mosh expects to lose file transfer, and nothing on that screen tells them they will.

Keeping the bootstrap SSH connection open for the lifetime of a Mosh Session contradicts what ADR-0002 describes. `MoshTransport` composes `SSHTransport` for the bootstrap and discards it; holding it open turns a bootstrap into a second permanent connection, maintained on the chance that the user might browse files.

So the SFTP client takes a `ConnectionProfile` and opens its own SSH connection. It does not take a `TerminalSession` and has no relationship to one.

## Consequences

Transferring a file authenticates a second time. The credential is already in the Keychain, so this is invisible to the user in the ordinary case — but not when the Profile authenticates by password, where it means a second prompt, and not when the Host rate-limits authentication attempts.

The Files tab is rooted on the Profile list rather than on Sessions, which follows from the client taking a Profile. This turns out to be the better screen anyway: a user with several live Sessions should not have the app guess which machine they meant to browse.

Nothing about Files depends on Mosh landing, and Mosh landing will not change any of this.

The design's sentence is wrong and should be read as intent — transfers should feel like part of the same connection, resuming after a drop the way the Session does — rather than as an instruction about which socket carries the bytes. Resumption is still delivered: `SSH_FXP_READ` carries an offset, so a transfer resumes from where it stopped regardless of which connection carries it.
