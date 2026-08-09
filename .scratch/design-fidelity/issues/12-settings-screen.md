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

**Status:** ready-for-agent

- [ ] The screen is cards of rows, not a `Form`
- [ ] All four sections are present, including AI
- [ ] The colour scheme, renderer, unconfirmed-character and toolbar-layout rows exist
- [ ] The AI section has a default-command row and toggles for diff and tool-call recognition
- [ ] Rows are 50pt tall with 14pt horizontal padding
- [ ] Section captions are the shared `600 10.5pt` monospaced uppercase header in `--ink3`
- [ ] Row values sit right-aligned at `400 12.5pt` monospaced in `--ink3`, with a chevron where the row leads onward
- [ ] The theme control is the shared segmented control
- [ ] The screen presents full-screen with the shared 44pt header, not as a sheet
- [ ] Any row the app cannot honour is visible, disabled, and explained in the comments
- [ ] The existing test suite still passes
