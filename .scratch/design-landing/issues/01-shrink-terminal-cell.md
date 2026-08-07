# 01 — Shrink the terminal cell to eight bytes

**What to build:** Nothing changes for the user in this ticket. It exists so that several Sessions can stay resident at once, which every later ticket assumes. The terminal cell currently occupies a measured 48 bytes — a `Character`, two colour enums carrying `Int` payloads, and a `Bool` — which is about 29 MB per Session for a 5000-row, 120-column scrollback, doubled for the Session on screen because the view keeps its own copy. Replace it with a Unicode scalar and three single-byte fields for foreground, background and flags.

Most of this is deletion. The parser already decodes scalars incrementally and then converts them to `Character`, which is a heap allocation on combining sequences happening on the engine queue; that conversion goes away. Widening the colour fields to a byte each removes the clamp that silently collapses any colour above the original eight, which ticket 04 needs.

**Blocked by:** None — can start immediately.

**Status:** ready-for-agent

- [ ] The cell's memory stride measures 8 bytes, asserted by a test so a later field addition fails loudly rather than quietly tripling per-Session memory
- [ ] The existing core test files pass unchanged in behaviour — they are the regression net for what must be a behaviour-preserving change
- [ ] The flags byte carries bold, and reserves bits for dim and for Unconfirmed text
- [ ] Colour values above the original eight survive a round trip through the buffer without being clamped
- [ ] No `Character` conversion remains on the parser's path
