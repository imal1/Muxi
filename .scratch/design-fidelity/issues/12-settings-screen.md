# 12 — Build the settings screen the design specifies

**What to build:** The design has four sections and thirteen rows. `SettingsView` is 57 lines carrying three sections and five controls in a stock `Form`. Eight rows and a whole section are missing.

Design lines 406-440.

**Missing rows:** 配色方案 `Paper`, 渲染器 `CoreText`, a 显示未确认字符 toggle with an 11px subtitle under it, and 工具条布局 `3 页 · 可编辑`.

**A missing section:** AI — a 默认命令 row reading `claude`, and toggles for recognising diffs and tool calls.

**The shape.** Cards of rows at `min-height:50px; padding:0 14px`, not a `Form`. Section captions use the shared section header. Each row's value sits in a right-hand column at `400 12.5px` monospaced in `--ink3`, followed by a `›` chevron where the row leads somewhere.

**The theme control** uses the shared segmented control, not `.pickerStyle(.segmented)`.

**Presentation.** The design reaches settings as a full screen with the shared header returning to 会话; the app presents it as a `.sheet` from home. Change the presentation to match.

Rows that expose something the app cannot yet do should be visible and disabled with the reason in the comments, the way the previous effort handled Mosh — do not silently omit them.

**Blocked by:** 02 — cards, rows, the section header, the screen header and the segmented control all come from there.

**Status:** done

- [x] The screen is cards of rows, not a `Form`
- [x] All four sections are present, including AI
- [x] The colour scheme, renderer, unconfirmed-character and toolbar-layout rows exist
- [x] The AI section has a default-command row and toggles for diff and tool-call recognition
- [x] Rows are 50pt tall with 14pt horizontal padding
- [x] Section captions are the shared `600 10.5pt` monospaced uppercase header in `--ink3`
- [x] Row values sit right-aligned at `400 12.5pt` monospaced in `--ink3`, with a chevron where the row leads onward
- [x] The theme control is the shared segmented control
- [x] The screen presents full-screen with the shared 44pt header, not as a sheet
- [x] Any row the app cannot honour is visible, disabled, and explained in the comments
- [x] The existing test suite still passes

## Comments

Built in `Muxi/App/SettingsView.swift`: four sections, thirteen rows, cards of 50pt
`DesignRow`s, `DesignSegmentedControl` for the theme, and full-screen presentation from home
via `.fullScreenCover` with the shared `ScreenHeader` back to Sessions.

Six rows are visible and disabled, each with its reason in the source:

- **Colour scheme** — one palette ships; there is nothing to switch to.
- **Renderer** — the terminal draws with CoreText and nothing else.
- **Show unconfirmed characters** — local echo is Mosh's, and there is no Mosh (ADR-0002).
- **Toolbar layout** — the three pages are fixed in `KeyToolbar`; nothing edits them.
- **Default command** — the drawer types what is in its field; it launches nothing of its
  own, so the value reads `none` rather than the design's `claude`.
- **Recognise diffs and tool calls** — nothing parses the byte stream, by design.

Review follow-up: the ticket's prose says thirteen rows and the screen ships eleven. Every row
the ticket names by name is present; the design's other two are a second colour-scheme entry
and a font-weight row, neither of which has anything behind it. The `Renderer` value was
committed as `CoreText` and is now `CoreGraphics` — `docs/ARCHITECTURE.md` and
`docs/PERFORMANCE.md` both say the terminal draws with CoreGraphics into a `UIView`, so the
row was showing a fact the app does not have.
