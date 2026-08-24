# Muxi

An iOS remote terminal. The vocabulary below separates the things a user connects *to*, the things they connect *with*, and the things they come back *to* — three concepts that all get casually called "session" in conversation.

## Language

**Session**:
One live byte stream between the app and a remote shell, backed by exactly one Transport and one terminal buffer. A Session is what the user returns to; it is the first-class noun on the home screen.
_Avoid_: connection (means Profile), tab, terminal

**Host**:
A remote machine the user can reach. A Host has no state of its own in the app beyond its known host key.
_Avoid_: server, box, machine

**Profile**:
The saved configuration for reaching a Host — address, port, user, credential, Transport choice, environment, tmux options. Starting a Session requires a Profile; a Profile can start many Sessions over time.
_Avoid_: connection, config, host entry

**Transport**:
A byte-stream implementation that carries a Session. SSH and Mosh are the two Transports. A Transport is chosen per Profile, not switched mid-Session.
_Avoid_: protocol, backend, mode

**Stage**:
One observable, completed step of establishing a Session, reported by the Transport as it happens. Stages are Transport-specific and are not known in advance.
_Avoid_: step, phase, progress

**tmux window**:
A window inside a tmux session on the Host. It is *not* a Muxi Session — switching between tmux windows happens inside the remote shell, not in the app's session list.
_Avoid_: session, pane, tab

**Unconfirmed text**:
Characters the app has echoed locally but the Host has not yet acknowledged. Only Mosh can produce it, because only Mosh has an acknowledgement.
_Avoid_: predicted text, pending text, local echo

**Runbook**:
A saved name and an ordered list of shell commands, belonging to the user rather than to any Host. Running one writes a single step into a Session and waits for the user to advance it — the app never judges whether a step worked. A Runbook is not a Session and holds no connection of its own.
_Avoid_: script, macro, playbook, session

**Snippet**:
A Runbook with exactly one step. Not a separate kind of thing — the same stored record, reached from the key toolbar and inserted into a Session in one tap. The word is the design's, and it names a use, not a type.
_Avoid_: command, shortcut, alias

**Procedure**:
A Runbook with more than one step. The counterpart to a Snippet, and the same stored record: what distinguishes it is that its steps are advanced one at a time rather than written in a single tap. Promoting a Snippet to a Procedure is an append, not a migration.
_Avoid_: multi-step snippet, script, batch

**Transfer**:
One file moving from a Host to the device over SFTP, on a connection the Files tab opened from a Profile — never on the Session's connection (ADR-0005). A Transfer outlives the screen that started it and resumes from its offset after a drop.
_Avoid_: download, copy, sync
