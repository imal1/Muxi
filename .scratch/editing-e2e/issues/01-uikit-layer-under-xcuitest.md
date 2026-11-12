# Put TerminalView's drawing and gestures under XCUITest

Status: needs-triage

## Problem

The end-to-end bench checks the grid `TerminalView` draws from (`TerminalGridCache`), not the drawing itself. Reverse video, underline, dim and italic are now drawn (`TerminalView.drawnColors`, `textAttributes(for:)`), but only reviewed — nothing renders a frame and looks at it. Selection, the edit menu, history scrolling and touch-to-mouse reports are not exercised at all.

## Proposal

A UI test target on a simulator that connects to the bench's OpenSSH container (`E2E/docker`, port 2222), opens vim, and snapshots the terminal view at fixed points — status line reversed, a visual selection, a search hit, a hidden cursor — comparing against reference images rendered once and checked by eye. Then the gestures: long-press selection and copy, a pan through the history after quitting vim (the scrollback the view used to lose), and a tap in vim with `mouse=a`.

## Comments
