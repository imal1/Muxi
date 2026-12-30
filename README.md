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

Select a development team in Xcode before running on a physical device.

All targets pin `SWIFT_VERSION: "5.0"` in `project.yml`, so the Swift 6 compiler builds them in Swift 5 language mode and strict concurrency checking is off. This is deliberate: `TerminalEngine` is `@unchecked Sendable`, `SSHTransport` yields into an `AsyncStream` continuation from NIO event loop threads, and `TerminalSession` is `@MainActor` while the engine and transport it owns are not. Migrating to Swift 6 language mode is its own piece of work and should not be mixed into feature changes.

Building against a beta SDK is fine for development. App Store submission requires a released Xcode.

## Verification

From the repository root, run the full iOS test gate with Xcode, XcodeGen, jq, Python 3 and an installed iOS 26 or newer Simulator runtime.

```sh
Scripts/test.sh
```

The script generates the shared Muxi scheme and creates a disposable iPhone simulator. It removes that simulator on exit. If the runtime is missing, install it with `xcodebuild -downloadPlatform iOS`. For individual tests, open the generated project in Xcode and use the Test navigator on a separate test simulator. The UI tests create profiles, manage test keys and write to the simulator clipboard.

- `MuxiTests` exercises the terminal, session lifecycle, stores, protocol handling and rendering. `MuxiUITests` launches the app and drives user flows through XCUITest. SSH and SFTP tests use an ephemeral server on loopback with test credentials and an in-memory filesystem.
- Both bundles must run and every case must pass. The gate checks `coveredLines × 100 >= executableLines × 98` on the entire `Muxi.app` target reported by Xcode. It uses integer line counts before rounding and excludes test bundles and package targets.
- Each run writes the Xcode result bundle, build log, test and coverage JSON, and gate summary to `build/test-results/run.*/`. Open `Muxi.xcresult` in Xcode to inspect failures and missed lines.

For a quick local check of the existing build and terminal harnesses and the gate parser, run the following commands.

```sh
Scripts/check.sh
python3 -B Scripts/test_verify_tests.py
```

The GitHub Actions `Tests` workflow runs on pull requests, pushes to `main` and manual dispatch. It also runs `Scripts/check.sh --bench` to exercise the standalone terminal harnesses and the benchmark executable. It checks that the benchmarks complete successfully without imposing a timing threshold on shared runners.

Actions publishes the Xcode results as an artifact for seven days. To block merges, require both `Test gate and resources` and `iOS unit, integration, UI and 98% coverage` in the repository's branch ruleset.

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

## License

Muxi’s original code is licensed under [MITNC-1.0 (MIT + NO CLAUDE)](LICENSE). Third-party components retain their respective licenses.
