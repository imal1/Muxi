# 08 — Rebuild the profile editor as cards with an action bar

**What to build:** `ProfileEditorView` is a stock `Form`. The design is a stack of cards with a fixed action bar, and two blocks are missing outright.

Design lines 225-261.

**The action bar is absent.** The design puts two controls at the foot of the screen: "保存并连接" at `flex:1; min-height:48px; border-radius:12px` on `--accentGrad`, and "测试" at `min-height:48px; padding:0 16px` on `--keyGrad`. The app has only a Save button in the navigation toolbar, and no test action at all. Whether Test is wired to a real connection attempt or left disabled is a judgement call — if it is left disabled, say so in the comments, as ticket 05 of the previous effort did for Mosh.

**The tmux card is one row where the design has three** (lines 246-249): an auto-attach toggle, a session name row with a `width:78px` label and the value at 48pt min-height, and a keep-alive-in-background toggle. The app has only `Toggle("Attach on connect")`.

**The key row is missing.** The design shows the selected key as a card row: `id_ed25519` with its fingerprint and protection state at `400 11px/1.4` monospaced, radius 13, padding `12/14`, and a chevron. The app substitutes a caption and a link to Known hosts.

**The field rows.** Card at 13pt radius, rows `min-height:48px; padding:0 14px`, a fixed `width:64px` label column at `400 13px` in `--ink2`, values at `500 14px` monospaced. The app uses `Form` rows with placeholders in the field at the system's 17pt proportional.

**The environment block.** A sunken code block at `border-radius:11px; padding:11px 13px; font-size:12px; line-height:1.75` with the variable name in `--t-blue` and "+ 添加变量" in `--ink3`. The app uses `Form` rows of `TextField`s and a plain button.

**The segmented controls** for credential type and transport use the shared control, not `HStack` with an `accentColor.opacity(0.18)` fill.

**Navigation** uses the shared screen header: a `‹` back at `400 14px` in `--accent`, centred title at `600 15px`. The app has a "Cancel" text button and an inline title.

Keep the disabling of Mosh, private key and agent credentials — those options still cannot be honoured.

Note: the app's `SecureField("Password")` has no counterpart in the design's four-row card. It is needed, since the app authenticates by password; keep it and style it as a row.

**Blocked by:** 02 — cards, rows, buttons, the segmented control and the sunken block all come from there.

**Status:** done

- [x] The screen is cards, not a `Form`; no system grouped-list styling remains
- [x] A fixed action bar carries a primary connect-and-save control and a secondary test control, both 48pt tall at 12pt radius
- [x] If Test is not wired to a real attempt, it is visibly disabled and the reason is in the comments
- [x] The tmux card has three rows: auto-attach, session name, keep-alive
- [x] A selected-key row shows the key name, fingerprint and protection state at `400 11pt/1.4` monospaced with a chevron
- [x] Field rows are 48pt with a 64pt `400 13pt` `--ink2` label column and `500 14pt` monospaced values
- [x] The environment block is a sunken code block at 12pt/1.75 with the variable name in `--t-blue`
- [x] Credential and transport pickers use the shared segmented control
- [x] The header is the shared 44pt row with an accent back control and a `600 15pt` centred title
- [x] Mosh, private key and agent credentials remain unselectable
- [x] The password field is present and styled as a row
- [x] The existing test suite still passes

## Comments

Landed in `Muxi/App/ProfileEditorView.swift`. The `Form` and the `NavigationStack`
are gone; the screen is the shared header, a scroll of cards, and a fixed action bar.
`OptionRow` is deleted — `DesignSegmentedControl` grew an `isEnabled` closure, which
is the thing a `Picker` cannot do and the reason `OptionRow` existed.

Three controls are visible and disabled, with their reasons:

- **Test.** A test would have to open a real connection, and the only code that can
  is the session the home screen starts. Wiring a second connection path for a
  button is more than this ticket, so the control is present at the design's metrics
  and disabled.
- **The key row.** The app has no key material at all — no generation, no import, no
  Keychain, no private key authentication. The row says "No key / Private key
  authentication is not implemented" rather than showing a fingerprint that does not
  exist.
- **Keep the connection in the background.** The grace window is app-wide by
  ADR-0001, not per profile. The row is shown at the design's shape with the reason
  under it.

`tmuxSession` is new on `ConnectionProfile`, decoded with `decodeIfPresent` so
profiles already on disk still load. It is a real editable value rather than a
decoration, though nothing consumes it yet — the transport does not attach tmux.

Mosh, private key and agent remain unselectable through `isAvailable`.

Review follow-up: the primary action was labelled "Save and connect" but only saves and
dismisses — the home screen is what starts a session. Renamed to "Save". The header title for
a blank profile now reads "New host" rather than "New connection", which `CONTEXT.md` lists
under _Avoid_.
