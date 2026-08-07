# Graph Report - Muxi  (2026-08-08)

## Corpus Check
- 88 files · ~64,019 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 961 nodes · 1992 edges · 87 communities (38 shown, 49 thin omitted)
- Extraction: 93% EXTRACTED · 7% INFERRED · 0% AMBIGUOUS · INFERRED: 144 edges (avg confidence: 0.78)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `897a3d36`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- TerminalView
- TerminalBuffer
- .begin
- Key
- VTParser
- VTParserTests
- check.sh
- String
- support.js
- SSHTransport.swift
- .resize
- .validateHostKey
- State
- SSHTransport
- TerminalSession
- Foundation
- TransportEvent
- Package.swift
- Memory Maintenance
- CODING AGENTS: READ THIS FIRST
- AGENTS.md
- CLAUDE.md
- Mosh wraps the SSH Transport rather than sitting beside it, and is deferred
- Stages are reported as they complete, not declared up front
- The key toolbar takes layout space instead of floating over the terminal
- Foundation
- State
- Session reports "connected" even when the Host refuses a PTY or shell
- Every Host key is accepted without verification
- 01-shrink-terminal-cell.md
- 02-inject-transport.md
- 03-verify-host-keys.md
- 04-paper-theme-and-256-colours.md
- 05-persist-profiles-and-host-list.md
- 06-multiple-sessions-and-grid.md
- 07-background-grace-and-reconnect.md
- 08-terminal-chrome-and-key-toolbar.md
- 09-toolbar-navigation-and-tmux-pages.md
- 10-connection-stages.md
- 11-failure-screen.md
- 12-settings-screen.md
- 13-font-and-size-picker.md
- 14-keys-and-known-hosts-screen.md
- 15-ai-drawer.md
- .connect
- Muxi
- MuxiApp
- TerminalCell
- TerminalColor
- TerminalSnapshot
- UIPress
- CodingKeys
- AsyncStream
- NIOSSHPublicKey
- TerminalCell
- FailureView
- TerminalColor
- SessionFailure
- HomeView
- ProfileEditorView
- TerminalScreen.swift
- SessionState
- MouseTrackingMode
- AIDrawer
- TerminalCellTests
- ArraySlice
- Bool
- CGFloat
- ConnectionProfile
- Duration
- IndexSet
- Int
- Void
- CellSnapshotMode
- ScrollbackSnapshotMode
- String
- UnicodeScalar
- UInt32
- StaticString
- TerminalCell
- TerminalInputEncoder
- TerminalSession
- TerminalSnapshot
- TerminalView
- UInt8
- UIPress

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 80 edges
2. `TerminalBuffer` - 56 edges
3. `String` - 50 edges
4. `TerminalSession` - 48 edges
5. `TerminalBuffer` - 42 edges
6. `TerminalTheme` - 27 edges
7. `VTParser` - 26 edges
8. `VTParser` - 24 edges
9. `ProfileStore` - 22 edges
10. `KnownHostStore` - 20 edges

## Surprising Connections (you probably didn't know these)
- `BenchResult` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift
- `measure()` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift
- `parseWorkload()` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift
- `swiftVersionSummary()` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift
- `ProfileStoreTests` --references--> `String`  [EXTRACTED]
  MuxiTests/ProfileStoreTests.swift → Muxi/TerminalUI/TerminalView.swift

## Import Cycles
- None detected.

## Communities (87 total, 49 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.06
Nodes (40): Any, CGContext, CGPoint, CGRect, ClosedRange, Comparable, Hashable, Bool (+32 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.29
Nodes (7): Equatable, CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full

### Community 2 - ".begin"
Cohesion: 0.07
Nodes (28): Date, FakeTransport, SessionStore, ConnectionProfile, Bool, Int, StaticString, UInt8 (+20 more)

### Community 3 - "Key"
Cohesion: 0.06
Nodes (29): Key, control, deleteForward, down, end, enter, escape, function (+21 more)

### Community 4 - "VTParser"
Cohesion: 0.16
Nodes (17): FontSample, FontSettingsView, SizePreview, Double, ProfileRow, SessionCard, SessionPreview, TimeInterval (+9 more)

### Community 5 - "VTParserTests"
Cohesion: 0.09
Nodes (8): Muxi, Int, TerminalSnapshot, TerminalBufferTests, Int, TerminalSnapshot, VTParserTests, XCTest

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.30
Nodes (18): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+10 more)

### Community 8 - "support.js"
Cohesion: 0.07
Nodes (52): boot(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory(), createExternalModules() (+44 more)

### Community 9 - "SSHTransport.swift"
Cohesion: 0.20
Nodes (7): ProfileStore, Bool, ConnectionProfile, IndexSet, UserDefaults, ProfileStoreTests, UserDefaults

### Community 10 - ".resize"
Cohesion: 0.24
Nodes (6): Context, Language, Muxi, Bool, TerminalHostView, UIViewRepresentable

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "State"
Cohesion: 0.31
Nodes (5): Bool, Int, UInt8, TerminalBuffer, VTParser

### Community 13 - "SSHTransport"
Cohesion: 0.05
Nodes (37): AnyObject, Channel, ChannelHandlerContext, ChannelInboundHandler, EventLoopGroup, LocalizedError, SSHInboundHandler, SSHTransport (+29 more)

### Community 14 - "TerminalSession"
Cohesion: 0.11
Nodes (12): App, KnownHost, ConnectingView, Void, KnownHostsView, MuxiApp, RootView, SettingsDefault (+4 more)

### Community 15 - "Foundation"
Cohesion: 0.14
Nodes (15): CaseIterable, ColorScheme, Identifiable, Page, modifiers, navigation, tmux, TerminalFontFace (+7 more)

### Community 19 - "Memory Maintenance"
Cohesion: 0.33
Nodes (5): Add/update threshold, Discovery Model, Maintenance Actions, Memory Maintenance, Style

### Community 20 - "CODING AGENTS: READ THIS FIRST"
Cohesion: 0.40
Nodes (4): About the design files, Bundle contents, CODING AGENTS: READ THIS FIRST, What you should do — IMPORTANT

### Community 26 - "Foundation"
Cohesion: 0.05
Nodes (23): MouseTrackingMode, CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full, ArraySlice (+15 more)

### Community 27 - "State"
Cohesion: 0.09
Nodes (17): Foundation, StaticString, TerminalSignposts, State, csi, escape, ground, osc (+9 more)

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.40
Nodes (4): Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.40
Nodes (4): Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.14
Nodes (16): CryptoKit, EventLoopPromise, KnownHost, KnownHostsAuthenticationDelegate, KnownHostStore, Int, NIOSSHPublicKey, String (+8 more)

### Community 46 - "Muxi"
Cohesion: 0.33
Nodes (5): Architecture, Current scope, Environment, Muxi, Verification

### Community 48 - "TerminalCell"
Cohesion: 0.18
Nodes (8): swiftVersionSummary(), KeyToolbar, Binding, Bool, CGFloat, UInt8, Void, String

### Community 51 - "UIPress"
Cohesion: 0.22
Nodes (12): Codable, Decoder, ConnectionProfile, CredentialKind, agent, password, privateKey, Bool (+4 more)

### Community 52 - "CodingKeys"
Cohesion: 0.15
Nodes (13): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, lastAttemptFailed (+5 more)

### Community 55 - "TerminalCell"
Cohesion: 0.21
Nodes (11): Bool, UInt32, UInt8, UnicodeScalar, TerminalCell, TerminalCellFlags, TerminalColor, ansi (+3 more)

### Community 56 - "FailureView"
Cohesion: 0.21
Nodes (8): Action, dismiss, editProfile, retry, FailureView, ConnectionProfile, Void, TerminalScreen

### Community 57 - "TerminalColor"
Cohesion: 0.22
Nodes (8): Character, Int, TerminalColor, TerminalCell, TerminalColor, ansi, defaultBackground, defaultForeground

### Community 58 - "SessionFailure"
Cohesion: 0.25
Nodes (7): Error, Kind, authentication, hostKeyChanged, other, terminalRefused, SessionFailure

### Community 59 - "HomeView"
Cohesion: 0.43
Nodes (4): HomeView, Binding, Bool, ConnectionProfile

### Community 60 - "ProfileEditorView"
Cohesion: 0.48
Nodes (5): EnvironmentPair, ProfileEditorView, ConnectionProfile, Void, UUID

### Community 61 - "TerminalScreen.swift"
Cohesion: 0.29
Nodes (6): LatencySparkline, SessionState, Bool, Double, Void, TerminalTopBar

### Community 62 - "SessionState"
Cohesion: 0.29
Nodes (7): SessionState, connected, connecting, disconnected, failed, idle, Bool

### Community 63 - "MouseTrackingMode"
Cohesion: 0.33
Nodes (5): MouseTrackingMode, any, drag, normal, off

### Community 64 - "AIDrawer"
Cohesion: 0.40
Nodes (4): AIDrawer, Bool, UInt8, Void

## Knowledge Gaps
- **155 isolated node(s):** `retry`, `editProfile`, `modifiers`, `navigation`, `tmux` (+150 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **49 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `TerminalCell` to `TerminalView`, `.begin`, `Foundation`, `VTParser`, `Key`, `VTParserTests`, `String`, `SSHTransport.swift`, `SSHTransport`, `Foundation`, `UIPress`, `CodingKeys`, `FailureView`, `SessionFailure`, `ProfileEditorView`, `SessionState`?**
  _High betweenness centrality (0.246) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `Foundation`, `TerminalCell`, `.begin`, `.resize`?**
  _High betweenness centrality (0.127) - this node is a cross-community bridge._
- **Why does `TerminalSession` connect `.begin` to `TerminalView`, `VTParser`, `.resize`, `TerminalSession`, `Foundation`, `TerminalCell`, `FailureView`, `SessionFailure`, `HomeView`, `ProfileEditorView`, `TerminalScreen.swift`, `SessionState`?**
  _High betweenness centrality (0.094) - this node is a cross-community bridge._
- **Are the 3 inferred relationships involving `TerminalBuffer` (e.g. with `.testBrightColoursMapToTheUpperEight()` and `.testExtendedColoursSurviveTheBuffer()`) actually correct?**
  _`TerminalBuffer` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Are the 3 inferred relationships involving `String` (e.g. with `.handle()` and `.drawRow()`) actually correct?**
  _`String` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Are the 6 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 6 INFERRED edges - model-reasoned connections that need verification._
- **What connects `retry`, `editProfile`, `modifiers` to the rest of the system?**
  _155 weakly-connected nodes found - possible documentation gaps or missing edges._