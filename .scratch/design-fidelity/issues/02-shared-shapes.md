# 02 — Build the six shapes the design repeats on every screen

**What to build:** The design draws the same six shapes across nine screens. The app builds none of them, reaching for a stock SwiftUI equivalent each time, which is why every screen diverges the same way. Build them once.

**Card.** `background:var(--surface); border:1px solid var(--rule); border-radius:15px; box-shadow:var(--card)`. Session cards use padding `13px 14px 11px` and `margin-bottom:10px` (line 134). A tighter variant at `border-radius:13px` carries the settings and editor groups.

**Row.** Inside a card: `min-height:56px; padding:12px 14px; gap:11px` on home; `min-height:50px; padding:0 14px` in settings; `min-height:48px; padding:0 14px` in the editor, whose label column is a fixed `width:64px` at `400 13px` in `--ink2` with the value at `500 14px` monospaced. Rows are separated by a hairline `--rule`, and the card clips them with `overflow:hidden`.

**Chip.** `font:500 10.5px/1 ui-monospace; padding:4px 6px; border-radius:5px`. Two variants: filled, on `--accentSoft` in `--accent` (the transport badge); and bordered, `1px solid var(--rule)` in `--ink2` at `500 10px` with padding `4px 5px` (the profile row badge). A `--warn` variant exists for the legacy key.

**Button.** Primary: `min-height:48px; border-radius:12px; background:var(--accentGrad)`, label in `--paper`. Secondary: same metrics on `var(--keyGrad)` with the label in `--ink`. Both stretch to the width they are given. A 46px variant appears on the keys screen.

**Segmented control.** Track `background:var(--sunken); padding:3px; gap:3px; border-radius:10px`. Selected chip `background:var(--paper); border-radius:8px; font:600 12.5px` in `--accent`; unselected label in `--ink2`. This replaces `.pickerStyle(.segmented)` everywhere it appears.

**Sunken code block.** `background:var(--sunken); border-radius:11px; padding:11px 13px; font:400 12px/1.75 ui-monospace`. Used for the environment editor, the failure log and the known-hosts list. Line height varies by screen (1.7–1.8); take it as a parameter.

Also needed by several screens and belonging here: a **section header** — `font:600 10.5px/1 ui-monospace; letter-spacing:.14em; text-transform:uppercase; color:var(--ink3)` — and a **screen header row**: 44pt tall, a leading `‹` back control at `400 14px` in `--accent`, a centred title at `600 15px`, balanced with `padding-right:44px`.

These are presentation only. No screen changes in this ticket; the screens adopt them in 03-14.

**Blocked by:** 01 — every shape names a token, and half of them do not exist yet.

**Status:** done

- [x] A card shape exists with `--surface` fill, a 1pt `--rule` border, 15pt radius and the two-layer `--card` shadow, and a 13pt-radius variant
- [x] A row shape exists taking its own min-height and padding, with a fixed-width label column option and a `--rule` hairline divider between siblings
- [x] A chip exists in filled, bordered and warn variants at the sizes above
- [x] Primary and secondary buttons exist at 48pt min-height and 12pt radius with the specified fills
- [x] A segmented control exists with the `--sunken` track, 3pt inset, 10pt outer and 8pt inner radius, and an accent-coloured selected label
- [x] A sunken code block exists at 11pt radius with `11px 13px` padding and a caller-supplied line height
- [x] A section header exists at `600 10.5pt` monospaced with `.14em` tracking, uppercased, in `--ink3`
- [x] A screen header row exists at 44pt with the accent back control and centred 15pt semibold title
- [x] Every shape reads its colours from the theme, so switching to night changes all of them
- [x] The existing test suite still passes

## Comments

Landed in `Muxi/TerminalUI/DesignSystem.swift`, one file: `DesignCard`, `DesignRow`,
`DesignChip`, `DesignButtonStyle`, `DesignSegmentedControl`, `SunkenBlock`,
`SectionHeader`, `ScreenHeader`, plus `DesignHairline` and the `Design` font helpers.

Three notes on the translation:

- The row divider is a `DesignHairline` the caller places between rows, not something
  a container inserts. SwiftUI has no way to walk an arbitrary `ViewBuilder`'s
  children without `_VariadicView`, and a private runtime API is not worth hiding one
  `Rectangle` behind. `DesignCard` clips its content, which is the design's
  `overflow:hidden`, so a full-bleed hairline stops at the corner radius.
- CSS `line-height` is a multiple of the font size and SwiftUI's `lineSpacing` is the
  gap between lines, so `Design.lineSpacing(size:lineHeight:)` converts.
- `--accentGrad` resolves to `var(--accent)` in both themes (design line 27), so the
  primary button is a flat accent fill, not a gradient.

Nothing consumes these yet — tickets 03-14 adopt them screen by screen.
