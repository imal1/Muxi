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

The active toolchain is Xcode 27.0 beta (build 27A5228h), Swift 6.4, iPhoneOS 27.0 SDK. If `xcodebuild -version` reports that it requires Xcode, the active developer directory is still pointing at Command Line Tools — repoint it:

```sh
sudo xcode-select -s /Applications/Xcode-beta.app/Contents/Developer
```

Then:

```sh
cd /Users/imali/Projects/Muxi
xcodegen generate
open Muxi.xcodeproj
```

Select a development team in Xcode before running on device or simulator.

Both targets pin `SWIFT_VERSION: "5.0"` in `project.yml`, so the Swift 6 compiler builds them in Swift 5 language mode and strict concurrency checking is off. This is deliberate: `TerminalEngine` is `@unchecked Sendable`, `SSHTransport` yields into an `AsyncStream` continuation from NIO event loop threads, and `TerminalSession` is `@MainActor` while the engine and transport it owns are not. Migrating to Swift 6 language mode is its own piece of work and should not be mixed into feature changes.

Building against a beta SDK is fine for development. App Store submission requires a released Xcode.

## Verification

The pure terminal core compiles standalone and its behaviour harness passes:

```sh
swiftc Muxi/TerminalCore/*.swift /tmp/MuxiCoreHarness/main.swift -o /tmp/MuxiCoreHarness/corecheck-repo
/tmp/MuxiCoreHarness/corecheck-repo
```

Note that when compiling several files together, Swift only allows top-level statements in a file named `main.swift`.

Project generation and asset sanity:

```sh
xcodegen generate
jq empty Muxi/Resources/AppIcon.icon/icon.json
```

With the toolchain above these should now also work, and the unit tests can run under XCTest:

```sh
xcodebuild -list -project Muxi.xcodeproj
xcrun --sdk iphoneos --show-sdk-path
```

### End to end

Real editors and a real OpenSSH host, driven through Muxi's own parser, engine,
input encoder and SSH transport, checked cell by cell against tmux — see
[docs/E2E-TESTING.md](docs/E2E-TESTING.md):

```sh
Scripts/e2e.sh                 # in Docker: the toolchain, sshd, vim, nano, less, tmux
Scripts/e2e.sh --local         # on this machine (needs tmux)
```

Throughput of the terminal core against any earlier commit — see
[docs/PERFORMANCE.md](docs/PERFORMANCE.md):

```sh
docker run --rm -v "$PWD:/muxi" -w /muxi muxi-e2e:latest Scripts/bench-compare.sh <ref> 9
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
