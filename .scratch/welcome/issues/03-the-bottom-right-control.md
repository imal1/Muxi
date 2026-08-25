# 03 — The bottom-right control

**What to build:** The floating `⋯` button at the front door's bottom right, and the layer it expands into.

**Blocked by:** 02.

**Status:** done

The design's markup has a `⋯` button that toggles a `moreOpen` layer, and its design note describes a bare gear instead. The markup wins, with one change: the expanded layer carries **two** actions, not one. A single destination behind two taps does not earn a layer.

- **Settings** — the gear. This is now settings' only entrance in the app; ticket 05 removes the other one.
- **New host** — `+`. The front door otherwise cannot reach it, because `+` lives in the Sessions header, and "connect to a machine" is exactly what someone standing at the front door wants.

Tapping outside the expanded layer closes it. Both actions present the same sheets the rest of the app presents — settings and the profile editor are already root-owned, so this is a binding to set, not a new presentation.

Bottom right, because that is where the thumb already is. It floats, which the terminal's zero-occlusion rule permits: that rule binds the terminal screen only, and the navigation layer pays for floating with the scroll padding ticket 02 added.

- [x] `⋯` sits bottom right on glass, drawing no border or shadow of its own
- [x] It expands to a gear and a `+`, and a tap outside closes it
- [x] The gear presents settings; the `+` presents the profile editor
- [x] At rest, neither the button nor the expanded layer covers a card
- [x] Builds, and both actions reach the right sheet on a device
