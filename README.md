# Muxi

Muxi is an iOS remote terminal prototype focused on low-latency input and TUI behavior.

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the performance model and iOS-first design constraints.

## Architecture

- `TerminalCore`: terminal buffer, dirty-row tracking, and a small VT parser.
- `TerminalUI`: a UIKit terminal view with direct `UIKeyInput` forwarding and row-based drawing.
- `Transport`: pluggable network transports. The first implementation is SSH over `swift-nio-ssh`.
- `Session`: connects transport events to parser/buffer/renderer without coupling SSH to UI.
- `App`: SwiftUI shell for connection setup only.

The input path is intentionally short:

```text
UIKeyInput -> TerminalView.inputSink -> TerminalTransport.write
```

The output path is:

```text
SSHTransport -> VTParser -> TerminalBuffer dirty rows -> TerminalView redraw
```

## Environment

This machine currently has Command Line Tools but not full Xcode selected. Install Xcode from the App Store or Apple Developer, then run:

```sh
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
cd /Users/imali/Projects/Muxi
xcodegen generate
open Muxi.xcodeproj
```

Select a development team in Xcode before running on device or simulator.

## Verification

Verified in the current environment:

```sh
xcodegen generate
jq empty Muxi/Resources/Assets.xcassets/Contents.json Muxi/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json
swiftc Muxi/TerminalCore/*.swift /tmp/MuxiCoreHarness/main.swift -o /tmp/MuxiCoreHarness/corecheck-repo
/tmp/MuxiCoreHarness/corecheck-repo
```

The pure terminal core compiles and the temporary behavior harness passes.

Not yet runnable on this machine because full Xcode and the iPhoneOS SDK are missing:

```sh
xcodebuild -list -project Muxi.xcodeproj
xcrun --sdk iphoneos --show-sdk-path
```

## Current scope

Implemented:

- Native Swift iOS app shell.
- Custom terminal view with direct keyboard input.
- Dirty-row terminal buffer.
- Bounded scrollback for main-screen output; alternate screen output is excluded.
- Basic low-allocation VT parser for incremental UTF-8 scalar decoding, numeric CSI params, cursor movement, erase, ANSI SGR colors, alternate screen, scroll regions, cursor save/restore, bracketed paste mode, and SGR mouse mode.
- Native paste handling with bracketed paste wrapping when enabled.
- Basic touch-to-SGR-mouse reporting for TUI apps.
- Long-press cell selection and copy when mouse reporting is off.
- External keyboard encoding for F1-F12, Option-as-Meta, and common Ctrl-symbol chords.
- Focus in/out reporting for remote TUI apps.
- OSC 52 remote clipboard writes to local pasteboard.
- SSH transport using `swift-nio-ssh`.

Next:

- Full Unicode width table with combining mark and emoji sequence handling.
- Richer selection handles.
- OSC 8 hyperlinks.
- Metal/CoreText renderer benchmarks.
- Keychain-backed credentials and private key auth.
- Mosh transport and tmux/rmux session helpers.
