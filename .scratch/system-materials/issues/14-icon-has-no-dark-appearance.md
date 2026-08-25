# 14 — Give the icon a dark appearance

**What to build:** The home screen icon has a dark variant, so a device in dark
mode does not show a cream tile among dark ones.

**Blocked by:** 13.

**Status:** done

`Muxi/Resources/AppIcon.icon/icon.json` declares one `fill` — an automatic
gradient from `extended-srgb:0.94510,0.92941,0.89020` — and no appearance
variants at all. So there is exactly one tile and the system shows it in every
appearance, which is what a device in dark mode is showing today: a light icon.

An Icon Composer package carries per-appearance fills and per-layer overrides
rather than a second package, so this is a change to the manifest and not new
artwork. The chevron and the cursor are vector layers already and should not
need redrawing; what changes is the tile behind them and, if the marks stop
reading against it, their own colour.

Three appearances exist and the design file has values for two of them —
`--paper` is `#F7F5EF` by day and `#171612` by night. The night value turned out
not to be ours to set: `ictool` resolves the dark background to a built-in
`system-dark` gradient no matter what the manifest's `fill-specializations` say,
which is the point of the iOS 26 dark home screen — every icon shares one tile
so the wall of them reads as one surface. What is ours is what sits on it, so
the change is a per-layer fill for the dark appearance and nothing else.

The manifest's per-appearance shape is
`"<property>-specializations": [{ "appearance": "dark", "value": <same shape as the property> }]`,
placed on the layer. Both layers now carry one: the chevron takes the design's
night ink `#FFFDF6`, the cursor its night accent `#7FBF92`. Rendering the Dark
rendition puts the chevron at `(255, 254, 246)` and the cursor at
`(127, 191, 148)` over a `(32, 33, 30)` tile, so both read.

The two dark SVGs an earlier pass added are gone: a second copy of the artwork
is not how the format expresses a colour change, and the layer fill covers it.

- [x] The manifest carries a dark appearance as well as the default one
- [x] ~~The dark tile uses the design's night paper rather than a new value~~ —
      not possible: the dark tile is the system's, not the manifest's
- [x] The chevron and the cursor read against the dark tile
- [x] The tinted appearance is legible with the colour the system picks — the
      layers keep the system's automatic fill there, which is what tinting wants
- [ ] All three look right on a device home screen next to other icons
