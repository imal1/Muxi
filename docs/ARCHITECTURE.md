# Muxi Architecture

Muxi is iOS-first. It does not optimize for shared desktop code, web portability, or fast UI scaffolding. The terminal is treated as a latency-sensitive rendering engine with remote transports attached.

## Performance Model

The input path is not allowed to wait for rendering:

```text
UIPress / UIKeyInput
  -> TerminalInputEncoder
  -> TerminalTransport.write
  -> NIO event loop
```

The output path is allowed to batch:

```text
Transport read
  -> engine queue
  -> VTParser
  -> TerminalBuffer
  -> dirty-row snapshot
  -> TerminalView.draw
```

This is the main architectural choice. Remote echo, shells, vim, tmux, and htop all feel bad if output work can delay input writes.

## Threading

- Main thread: UIKit events and drawing only.
- NIO event loop: network I/O only.
- Engine queue: parser, terminal state, buffer mutation, dirty-row tracking.

The buffer is not mutated from the main thread. Resize requests are converted into engine-queue mutations and transport resize messages.

## Rendering

The first renderer is UIKit/CoreGraphics because it gives a small native surface quickly. It is deliberately isolated behind `TerminalView.apply(_:)`.

The intended renderer progression is:

1. Dirty-row CoreGraphics renderer.
2. CoreText glyph-run renderer with cached attributes.
3. Optional Metal renderer with glyph atlas if profiling proves drawing is the bottleneck.

No SwiftUI text layout should be used for terminal cells.

## Scrollback

The main screen keeps a bounded scrollback history in terminal-core cell rows. Full-screen scrolls on the main screen append the removed row to history. Alternate screen output does not enter scrollback, which keeps vim, less, tmux, and similar TUI sessions from polluting shell history.

The first UI implementation maps a pan gesture to a viewport row offset when mouse reporting is off. When mouse reporting is enabled, touch input is reserved for the remote TUI.

## Selection

Long press enters cell-based selection when mouse reporting is off. Drag updates the selection, selected cells are highlighted during rendering, and copy writes selected terminal text to the pasteboard. When mouse reporting is enabled, touch input is reserved for the remote TUI instead of local selection.

## Input

`TerminalInputEncoder` owns TUI-oriented key encoding:

- Arrow keys
- Home/End/Page Up/Page Down
- Delete
- Escape/Tab/Return
- Control-letter combinations
- Control-symbol combinations such as Ctrl-[, Ctrl-\, Ctrl-], Ctrl-_, and Ctrl-?.
- Function keys F1-F12.
- Option-as-Meta for printable characters.
- Bracketed paste wrapping when the remote app enables mode 2004.
- Basic SGR mouse reporting for touch press, release, drag, and move.
- Long-press selection and copy when mouse reporting is off.
- Focus in/out reporting when the remote app enables mode 1004.

Next input work:

- Hardware keyboard command disambiguation.
- Touch selection without blocking keyboard input.
- Richer selection handles and copy affordances.

## Parser And Buffer

The parser is an incremental byte state machine. The current implementation is intentionally small and covers:

- Printable UTF-8.
- Incremental UTF-8 scalar decoding without per-sequence `String` allocation.
- Low-allocation numeric CSI parameter parsing.
- Cursor movement.
- Erase display/line.
- Basic SGR colors.
- Alternate screen switching through common DEC private modes.
- Scroll regions.
- Cursor save/restore.
- Bounded main-screen scrollback.
- Bracketed paste mode.
- Focus reporting mode.
- Basic SGR mouse mode flags.
- OSC 52 clipboard writes as one-shot snapshot events.

Next parser work:

- Unicode width table with combining mark and emoji sequence handling.
- More DEC private modes.
- OSC 8 hyperlinks.
- X10/normal mouse protocol encoding beyond SGR.
- DCS passthrough handling.

## Transport

`TerminalTransport` is byte-stream oriented. SSH is the first implementation via `swift-nio-ssh`.

Mosh should be implemented as a separate transport, not as a special terminal mode. tmux/rmux should sit above transport as session helpers and profile actions, not inside the renderer or parser.

## Latency Budget

Targets for real-device profiling:

- Key event to `TerminalTransport.write`: less than 1 ms on device.
- Input path allocations: zero after warmup for special keys; minimal for text input.
- Output parser: sustain large shell output without blocking input.
- Render: coalesce large output to frame-sized batches; draw dirty rows only.
- Resize: debounce transport resize messages, but resize buffer immediately.

## Non-Goals

- No web view terminal.
- No SwiftUI terminal text rendering.
- No terminal UI coupled directly to SSH.
- No macOS cross-platform abstraction unless it improves the iOS implementation.
