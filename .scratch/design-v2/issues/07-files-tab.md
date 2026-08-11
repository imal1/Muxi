# 07 — Build the Files tab on top of the SFTP client

**What to build:** SFTP is the one thing a terminal genuinely cannot replace: binary files, images, a several-hundred-megabyte dump that vim will not open. Ticket 06 provides the client; this is the screen.

The tab opens on the Profile list, active ones marked as running, and drills into one host's tree from there. There is no implicit "current host". A user with four live Sessions would have that guess made for them and it would be wrong often enough to matter, and the cost of it being wrong is browsing the wrong machine.

Each tree starts at `~`. Not at the Profile's configured working directory — that field decides where a Session opens, which is a different question, and coupling the two means a user changing one silently changes the other. `~` is the only start that is correct without the user configuring anything first.

Rows show name, size, modification time and whether the entry is a directory, with the design's `owner only` marker for permissions that restrict the file to its owner.

Downloads show speed and time remaining. A transfer continues when the user leaves the tab, and survives being sent to the background: on return, an interrupted transfer resumes from its offset rather than starting over. A transfer can be cancelled, and cancelling discards the partial file rather than leaving a truncated one that looks complete.

Long-pressing any entry offers "open this directory in the terminal", which opens a Session at that path. This is the path that made the terminal a full-screen cover over the tab bar in ticket 03 rather than a push inside the Sessions tab.

**Blocked by:** 03 (the Files tab), 06 (the SFTP client).

**Status:** todo

- [ ] The tab's root is the Profile list, with active Profiles marked as running
- [ ] Entering a Profile connects and lists `~`, and a failure to connect says why rather than showing an empty directory
- [ ] Rows show name, size, modification time, directory state and the owner-only marker
- [ ] Navigating into and back out of directories keeps the scroll position of the level being returned to
- [ ] A download shows speed and remaining time, and continues when the user leaves the tab
- [ ] Backgrounding the app and returning resumes an interrupted transfer from its offset
- [ ] Cancelling a transfer discards the partial file
- [ ] Long-pressing an entry offers to open its directory in the terminal, and doing so reaches the terminal directly from this tab
