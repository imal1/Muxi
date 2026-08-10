# 07 — Bring the AI drawer to the design

**What to build:** The drawer has the right parts in stock clothing. Design lines 347-356.

**The handle and label.** A 26×3px grab handle at `border-radius:2px` in `--rule2`, beside a label at `600 11px/1` monospaced with `.08em` tracking reading "CLAUDE · 输出仍在终端", with `padding-bottom:9px`. The app has no handle and a plain `Text("Ask")`.

**The chips.** `border:1px solid var(--rule); border-radius:8px; padding:8px 10px; font:400 11.5px/1 ui-monospace` in `--ink2`, 7pt apart, with short labels. The app uses filled `Capsule()`s in the system font at 6pt spacing carrying full-sentence labels.

**The input.** `min-height:42px; background:var(--sunken); border:1px solid var(--rule); border-radius:12px; padding:0 12px; font:12.5px/1.4`. The app uses `.textFieldStyle(.roundedBorder)`, a ~30pt system bezel at roughly 5pt radius.

**Send.** A 42×42 rounded square at `border-radius:13px` filled `--accent` with a white `↑` at 16px. The app uses `arrow.up.circle.fill` at `.title2` in the system tint — a ~22pt circle.

**The rest.** Padding `9px 12px 12px`. The top border is `--rule2` at .18, heavier than the `--rule` used elsewhere. The drawer enters on `mxRise .22s ease-out` — opacity 0 and `translateY(5px)` to rest.

Keep the field's existing autocapitalisation and smart-quote suppression; a shell needs both off, and that was a live-use repair.

**Blocked by:** 02 — the chip and sunken shapes come from there.

**Status:** done

- [x] A 26×3pt `--rule2` handle at 2pt radius sits above the content
- [x] The label is `600 11pt` monospaced with `.08em` tracking, 9pt above the chips
- [x] Chips are bordered not filled: 1pt `--rule`, 8pt radius, `8/10` padding, `400 11.5pt` monospaced in `--ink2`, 7pt apart
- [x] Chip labels are short, matching the design's rather than full sentences
- [x] The input is 42pt minimum height on `--sunken` with a 1pt `--rule` border, 12pt radius, 12pt horizontal padding and a 12.5pt font
- [x] Send is a 42×42 rounded square at 13pt radius filled `--accent` with a white 16pt arrow
- [x] Drawer padding is `9/12/12` and its top border is `--rule2`
- [x] The drawer enters over 0.22s ease-out from opacity 0 and 5pt below rest
- [x] The field still suppresses autocapitalisation and smart quotes
- [x] The existing test suite still passes

## Comments

Landed in `Muxi/App/AIDrawer.swift`. Handle, tracked monospace label, bordered chips,
sunken 42pt input at 12pt radius and the 42×42 accent send square are all in place,
and the drawer rises 5pt over 0.22s ease-out on appear.

The label is the design's line in English: "CLAUDE · OUTPUT STAYS IN THE TERMINAL".
The chips are the design's short labels rather than the app's former sentences —
"explain error", "write a test", "/resume".

`.textInputAutocapitalization(.never)` and `.autocorrectionDisabled()` survive the
rewrite: both were live-use repairs, and a shell needs them.

Verified on the simulator against the real host.
