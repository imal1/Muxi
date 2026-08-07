# 15 — A drawer that types into the shell for you

**What to build:** Command-line AI tools are themselves terminal programs, so the app does not need to integrate with them — it needs to make them comfortable to talk to on a phone, where composing a paragraph of prose into a shell prompt is miserable.

Add a drawer at the bottom of the terminal with a comfortable text field and a few starter prompts. What the user writes is encoded and written through exactly the same path any key press takes; the tool's output comes back into the terminal untouched.

Nothing parses the byte stream. The design's structured inline cards, which would recognise diffs and tool calls in a remote tool's output, are deliberately out of scope: that is a heuristic that breaks the moment the tool changes its output format, and the drawer delivers most of the value for almost none of the cost.

The drawer takes layout space like the toolbar does — the terminal gives up height for it, so the user can still read what they are asking about.

**Blocked by:** 08 — the layout occupancy model and the input path both come from that ticket.

**Status:** ready-for-agent

- [ ] A drawer opens from the terminal top bar and closes again, returning the height
- [ ] Text written in the drawer reaches the shell as if typed
- [ ] The remote tool's output appears in the terminal unchanged
- [ ] A few starter prompts are offered and insert into the field
- [ ] Opening the drawer pushes the terminal up rather than covering it
- [ ] Multi-line text is handled sensibly, including when bracketed paste is enabled by the remote program
- [ ] No part of the byte stream is parsed or reinterpreted
