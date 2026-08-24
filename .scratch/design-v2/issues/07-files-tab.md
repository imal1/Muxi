# 07 — Build the Files tab on top of the SFTP client

**What to build:** SFTP is the one thing a terminal genuinely cannot replace: binary files, images, a several-hundred-megabyte dump that vim will not open. Ticket 06 provides the client; this is the screen.

The tab opens on the Profile list, active ones marked as running, and drills into one host's tree from there. There is no implicit "current host". A user with four live Sessions would have that guess made for them and it would be wrong often enough to matter, and the cost of it being wrong is browsing the wrong machine.

Each tree starts at `~`. Not at the Profile's configured working directory — that field decides where a Session opens, which is a different question, and coupling the two means a user changing one silently changes the other. `~` is the only start that is correct without the user configuring anything first.

Rows show name, size, modification time and whether the entry is a directory, with the design's `owner only` marker for permissions that restrict the file to its owner.

Downloads show speed and time remaining. A transfer continues when the user leaves the tab, and survives being sent to the background: on return, an interrupted transfer resumes from its offset rather than starting over. A transfer can be cancelled, and cancelling discards the partial file rather than leaving a truncated one that looks complete.

Long-pressing any entry offers "open this directory in the terminal", which opens a Session at that path. This is the path that made the terminal a full-screen cover over the tab bar in ticket 03 rather than a push inside the Sessions tab.

**Blocked by:** 03 (the Files tab), 06 (the SFTP client).

**Status:** done

- [x] The tab's root is the Profile list, with active Profiles marked as running
- [x] Entering a Profile connects and lists `~`, and a failure to connect says why rather than showing an empty directory
- [x] Rows show name, size, modification time, directory state and the owner-only marker
- [x] Navigating into and back out of directories keeps the scroll position of the level being returned to
- [x] A download shows speed and remaining time, and continues when the user leaves the tab
- [x] Backgrounding the app and returning resumes an interrupted transfer from its offset
- [x] Cancelling a transfer discards the partial file
- [x] Long-pressing an entry offers to open its directory in the terminal, and doing so reaches the terminal directly from this tab

## Comments

Two objects and one screen. `FilesStore` holds a connection per Profile and the
transfers pulled from them; `FilesView` is the tab root, and `FileListView` is one
directory. The store is app-level, beside `SessionStore`, because a transfer
outlives the screen that started it — leaving the tab must not stop the bytes.

Directory levels are a `NavigationStack` push rather than one view swapping its
contents. That is the whole of the scroll-position criterion: a pushed level leaves
its parent view alive, offset and all, so coming back needs no code and stores no
offsets.

`~` is the shell's, and SFTP has no shell. The tree starts at `SSH_FXP_REALPATH`
of `.`, which is the home directory as an absolute path — also what makes "open
this directory in the terminal" able to hand a shell something it can `cd` to. The
Profile's working directory is not consulted, as the ticket asks.

Resumption is the file on disk. A transfer seeks to the end of what it already
wrote and asks the host from that offset, so there is no progress state to keep
across a drop, a backgrounding or a relaunch. `resumeInterrupted()` on returning to
the foreground is one line for the same reason. Cancelling deletes the partial
file: a truncated file under the name of a whole one is the one a user opens a week
later and believes.

The owner-only marker is `permissions & 0o077 == 0`, drawn as the design's `600`
tag in `--warn` plus "owner only" in the meta line.

Two deviations from the design, both deliberate:

- The transfer card's action is "Cancel", not "Background". The transfer is already
  in the background the moment the tab is left, so a control that only said so
  would do nothing.
- Directory rows carry a modification time where the design shows an item count.
  Counting would mean a listing per row, which is a round trip per row on a
  directory the user has not opened.

`TerminalSession.openingDirectory` is written into the shell on connection. With
tmux it is folded into `tmux new -A -s … -c …` rather than sent as a following
`cd`, which would race the attach and land in whatever the terminal was showing.
`-A` ignores `-c` when the session already exists, which is the directory the user
left it in.

Verified in the simulator as far as it goes: the root, the header, the path row and
a refused connection reporting `NIOConnectionError` in the card rather than showing
an empty directory. Listing and downloading against a real host is not covered
here — there is no SSH server on this machine to point it at — so the protocol side
rests on ticket 06's tests plus three new ones: a transfer asking only for the
bytes it does not have, an interrupted one keeping what arrived, and cancelling
discarding the partial file. `SFTPHost` moved out of `SFTPClientTests` into its own
file so both suites drive the same fake, and its `reply` now also receives the
packet, which is how a fake serves the offset it was asked for.
