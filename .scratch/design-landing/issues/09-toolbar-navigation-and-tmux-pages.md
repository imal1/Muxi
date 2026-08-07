# 09 — Add the navigation and tmux pages to the key toolbar

**What to build:** The toolbar from ticket 08 carries modifiers only. Add its other two pages and the control that moves between them.

One page holds the arrow keys, Home, End and Page Down — enough to move around a file without a hardware keyboard. The other holds the tmux prefix and the follow-up keys used most: new window, next window, the two split chords, copy mode and detach. The prefix key is visually distinct from the rest, since it is the one that changes what the following key means.

Three labelled tabs switch between the pages, and the pages can be swiped.

**Blocked by:** 08 — the toolbar, its layout behaviour and its key encoding path all come from that ticket.

**Status:** ready-for-agent

- [ ] Arrow keys, Home, End and Page Down are available and produce the correct bytes
- [ ] The tmux prefix and its common follow-up keys are available on their own page
- [ ] The prefix key is visually distinguished from ordinary keys
- [ ] Tabs switch between the three pages and the current page is indicated
- [ ] Pages can also be changed by swiping
- [ ] Moving around a file in vim, and creating and switching tmux windows, are demonstrably possible with no hardware keyboard
