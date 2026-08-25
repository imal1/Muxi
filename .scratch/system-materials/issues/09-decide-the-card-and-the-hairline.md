# 09 — Decide the fate of the card and the hairline

**What to build:** A written decision, not code. Two questions that cannot be answered until the conversions above have landed, because their answers depend on how much hand-built surface is left.

**Blocked by:** 03, 04, 05, 06.

**Status:** answered

**Does the card survive?** The grouped card is the design's most repeated shape — home, settings, the editor, the keys screen. The system's inset grouped list is its equivalent and brings its own background, insets and separators, which is exactly what the previous round rejected. But once the header, the tab bar, the drawer and the grid are all system-drawn, a hand-built card may be the last thing holding a set of numbers nothing else honours. Keeping it is defensible; keeping it *by inertia* is not.

**Does the hairline survive?** The rule token draws the separators between rows inside a card. A separator inside a list is arguably not a component border and so not covered by the principle — the system's own inset grouped list draws them. If the card becomes a system list, the system draws them and the token has no reader. If the card stays, the question is whether the principle covers them, and if it does, whether rows can be told apart by height and spacing alone.

Record the answer to both in this file under `## Answer`, and note it in `docs/adr/` if the card decision goes against ADR-0006's direction — a reader who finds a hand-built card after that ADR will otherwise assume it was missed.

- [x] The card's fate is decided and written down, with the reason
- [x] The hairline's fate is decided and written down, with the reason
- [x] Ticket 10's scope is restated to match what actually survived

## Answer

**The card survives, hand-built.** Two reasons, neither of them inertia. The
system's inset grouped list cannot carry `themeEdge` — the bright top rim and
faint bottom one that, since every shadow token went to `0 0 0 transparent`, are
the entire remaining vocabulary for saying a surface is raised. A list that
draws its own background and its own separators leaves nowhere to put them. And
`DesignRow`'s metrics differ per screen by design — 56/12/14 on home, 50 in
settings, 48 in the editor — where a system list has one metric and gives the
caller no say in it. That is the same objection the previous round raised, and
converting the header, the tab bar, the drawer and the grid has not weakened it.

**The hairline survives, as a separator and not as a border.** The design's own
token table settles this. It zeroes `--card`, `--glassShadow`, `--accentShadow`,
`--keyLift` and `--segLift`, and sets `--keyBorder` and `--glassRule` to
`transparent` — while `--rule` keeps a real value in both themes,
`rgba(38,34,28,.10)` by day and `rgba(240,235,222,.10)` by night. A spec that
went through and voided every depth token, and deliberately left this one
standing, is drawing a line between the two uses rather than overlooking one.

So the split is by role, not by token:

- **Separators keep it.** `DesignHairline` between rows inside a card, the 1×10pt
  divider between metadata on the home row, and the track the connecting screen's
  sweep animates along. None of these outlines a component.
- **Outlines lose it.** The bordered chip's perimeter, and the rules along the
  top and bottom edges of the terminal bar, the runbook bar and the editor's
  action bar. Those are component borders, and `--glassRule: transparent` says
  what a chrome bar is separated by instead: its material.

No ADR entry is needed. ADR-0006's principle is that no component draws its own
border or shadow, and a separator between two rows of one component is not a
component's border — this refines the principle rather than departing from it.
