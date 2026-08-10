# 11 — Give the failure screen the design's structure

**What to build:** `FailureView` is an SF Symbol, a headline, a collapsed `DisclosureGroup` and two plain text buttons. The design is a structured screen, and one of the differences is behavioural: the log is meant to be visible, not hidden behind a disclosure.

Design lines 290-301.

**The mark** is a 34×34 tile at `border-radius:11px` on `--sunken` holding a `!` in `--danger`, not an SF Symbol.

**The text.** Title at `600 19px/1.35`, body at `400 13px/1.65` in `--ink2`.

**The log block is permanently visible**: a sunken code block at `border-radius:11px` and `11.5px/1.7` monospaced, with the failing line in `--danger`. The app collapses it. A user who has just failed to connect needs the reason without a second tap.

**The buttons** are two full-width controls at `min-height:48px; border-radius:12px` — primary on `--accentGrad` with its label in `--paper`, secondary on `--keyGrad` with its label in `--ink`. The app uses untinted text buttons with no fill, height or radius.

The host-key-changed case must keep reading as a security event rather than a wrong password, and must still offer no way to continue — both were decisions taken in the previous effort's ticket 03.

**Blocked by:** 02 — the buttons and the sunken block come from there.

**Status:** done

- [x] The mark is a 34×34 `--sunken` tile at 11pt radius with a `--danger` exclamation
- [x] The title is `600 19pt/1.35` and the body `400 13pt/1.65` in `--ink2`
- [x] The log is visible without interaction — no disclosure group
- [x] The log is a sunken code block at 11pt radius, `11.5pt/1.7` monospaced, with the failing line in `--danger`
- [x] Both actions are full-width 48pt controls at 12pt radius, primary filled `--accent` with a `--paper` label, secondary filled `--keyGrad` with an `--ink` label
- [x] A changed host key still reads as a security event and still offers no way to continue
- [x] The existing test suite still passes

## Comments

Built in `Muxi/App/FailureView.swift`. The `DisclosureGroup` and its `showingLog` state are
gone: the log is a `SunkenBlock` at 11pt radius, `11.5pt/1.7` monospaced, with its last line
in `--danger`, visible without a tap. The mark is a 34×34 `--sunken` tile carrying a
`--danger` `!`. Both actions are full-width 48pt `DesignButtonStyle` controls.

The host-key-changed case keeps its own copy — the fingerprint that was expected, the one
that was offered, and the instruction to remove the host from Keys and credentials before
connecting again — and still offers no way to continue past it.
