# 09 — Decide the fate of the card and the hairline

**What to build:** A written decision, not code. Two questions that cannot be answered until the conversions above have landed, because their answers depend on how much hand-built surface is left.

**Blocked by:** 03, 04, 05, 06.

**Status:** ready-for-human

**Does the card survive?** The grouped card is the design's most repeated shape — home, settings, the editor, the keys screen. The system's inset grouped list is its equivalent and brings its own background, insets and separators, which is exactly what the previous round rejected. But once the header, the tab bar, the drawer and the grid are all system-drawn, a hand-built card may be the last thing holding a set of numbers nothing else honours. Keeping it is defensible; keeping it *by inertia* is not.

**Does the hairline survive?** The rule token draws the separators between rows inside a card. A separator inside a list is arguably not a component border and so not covered by the principle — the system's own inset grouped list draws them. If the card becomes a system list, the system draws them and the token has no reader. If the card stays, the question is whether the principle covers them, and if it does, whether rows can be told apart by height and spacing alone.

Record the answer to both in this file under `## Answer`, and note it in `docs/adr/` if the card decision goes against ADR-0006's direction — a reader who finds a hand-built card after that ADR will otherwise assume it was missed.

- [ ] The card's fate is decided and written down, with the reason
- [ ] The hairline's fate is decided and written down, with the reason
- [ ] Ticket 10's scope is restated to match what actually survived
