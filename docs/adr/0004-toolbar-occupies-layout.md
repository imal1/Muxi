# The key toolbar takes layout space instead of floating over the terminal

The design's first non-negotiable rule is that nothing floats over terminal text: the toolbar, the AI drawer and the suggestion bar all take layout space, and the terminal shrinks to fit. The current screen violates this — `TerminalHostView` is placed in a `ZStack` under `.ignoresSafeArea()` with a Disconnect capsule pinned over the first row of output.

iOS offers two routes. `inputAccessoryView` on `TerminalView` gets keyboard-following and safe-area handling for free, but it is a separate view riding above the keyboard: the terminal keeps its full height and the bottom rows stay covered, which is the thing we are trying to remove. We chose instead to observe the keyboard frame in SwiftUI and lay the terminal and toolbar out in a `VStack`, so the terminal genuinely loses the height.

## Consequences

Every keyboard show and hide now changes the visible row count, which runs through `reportResizeIfNeeded` into `resizeSink` and out to `transport.resize` as a `window-change` request — and remote full-screen applications redraw the whole screen on each one. `ARCHITECTURE.md` already calls for debouncing the transport resize while resizing the buffer immediately, but `TerminalSession.resize` currently forwards to the Transport synchronously. The debounce goes there, in one place, which also covers the other path that changes cell metrics: terminal font and size changes from the settings screen.
