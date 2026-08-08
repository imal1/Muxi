# Graph Report - Muxi  (2026-08-09)

## Corpus Check
- 89 files · ~67,526 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1107 nodes · 2245 edges · 78 communities (44 shown, 34 thin omitted)
- Extraction: 91% EXTRACTED · 9% INFERRED · 0% AMBIGUOUS · INFERRED: 203 edges (avg confidence: 0.79)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `8ae1cf8b`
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
- TerminalFontFace
- TerminalHostView
- .disconnect
- ConnectionProfile
- TerminalSnapshot
- TerminalSnapshot
- State
- MouseTrackingMode

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 80 edges
2. `TerminalBuffer` - 73 edges
3. `String` - 61 edges
4. `TerminalSession` - 53 edges
5. `TerminalBuffer` - 53 edges
6. `VTParser` - 35 edges
7. `VTParser` - 26 edges
8. `FakeTransport` - 25 edges
9. `TerminalTheme` - 20 edges
10. `TerminalSnapshot` - 19 edges

## Surprising Connections (you probably didn't know these)
- `swiftVersionSummary()` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift
- `BenchResult` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift
- `measure()` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift
- `parseWorkload()` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift
- `KnownHostStoreTests` --references--> `String`  [EXTRACTED]
  MuxiTests/KnownHostStoreTests.swift → Muxi/TerminalUI/TerminalView.swift

## Import Cycles
- None detected.

## Communities (78 total, 34 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.05
Nodes (42): CGContext, CGFloat, CGPoint, CGRect, ClosedRange, Comparable, Context, Hashable (+34 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.22
Nodes (9): HomeView, SessionCard, SessionPreview, Binding, Bool, ConnectionProfile, ProfileStore, SessionStore (+1 more)

### Community 3 - "Key"
Cohesion: 0.07
Nodes (28): Key, control, deleteForward, down, end, enter, escape, function (+20 more)

### Community 5 - "VTParserTests"
Cohesion: 0.06
Nodes (23): Muxi, Bool, Character, Int, TerminalColor, UInt32, UInt8, UnicodeScalar (+15 more)

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.14
Nodes (24): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+16 more)

### Community 8 - "support.js"
Cohesion: 0.07
Nodes (52): boot(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory(), createExternalModules() (+44 more)

### Community 9 - "SSHTransport.swift"
Cohesion: 0.20
Nodes (7): ProfileStore, Bool, ConnectionProfile, IndexSet, UserDefaults, ProfileStoreTests, UserDefaults

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "State"
Cohesion: 0.08
Nodes (16): MouseTrackingMode, Bool, CellSnapshotMode, Character, IndexSet, Int, ScrollbackSnapshotMode, TerminalCell (+8 more)

### Community 14 - "TerminalSession"
Cohesion: 0.12
Nodes (12): App, ConnectingView, Void, KnownHostsView, MuxiApp, ProfileRow, ConnectionProfile, TerminalTheme (+4 more)

### Community 15 - "Foundation"
Cohesion: 0.10
Nodes (19): CaseIterable, ColorScheme, Identifiable, Page, modifiers, navigation, tmux, Bool (+11 more)

### Community 19 - "Memory Maintenance"
Cohesion: 0.33
Nodes (5): Add/update threshold, Discovery Model, Maintenance Actions, Memory Maintenance, Style

### Community 20 - "CODING AGENTS: READ THIS FIRST"
Cohesion: 0.40
Nodes (4): About the design files, Bundle contents, CODING AGENTS: READ THIS FIRST, What you should do — IMPORTANT

### Community 22 - "CLAUDE.md"
Cohesion: 0.33
Nodes (5): Agent skills, Domain docs, graphify, Issue tracker, Triage labels

### Community 26 - "Foundation"
Cohesion: 0.22
Nodes (7): CryptoKit, EventLoopPromise, KnownHostsAuthenticationDelegate, Int, Void, NIOSSH, NIOSSHClientServerAuthenticationDelegate

### Community 27 - "State"
Cohesion: 0.29
Nodes (6): State, csi, escape, ground, osc, oscEscape

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.33
Nodes (5): Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.33
Nodes (5): Comments, Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.26
Nodes (6): KnownHost, KnownHostStore, NIOSSHPublicKey, UserDefaults, KnownHostStoreTests, NIOSSHPublicKey

### Community 46 - "Muxi"
Cohesion: 0.11
Nodes (16): Input, Latency Budget, Muxi Architecture, Non-Goals, Parser And Buffer, Performance Model, Rendering, Scrollback (+8 more)

### Community 47 - "MuxiApp"
Cohesion: 0.06
Nodes (40): AnyObject, Date, Duration, SessionGridView, SessionStore, ConnectionProfile, ConnectionProfile, Double (+32 more)

### Community 48 - "TerminalCell"
Cohesion: 0.16
Nodes (7): KeyToolbar, Binding, Bool, CGFloat, UInt8, Void, String

### Community 49 - "TerminalColor"
Cohesion: 0.13
Nodes (14): Commit Plan, Current State, Implementation Slices, Muxi Performance Baseline Implementation Plan, Objective, Out Of Scope For This Plan, Slice 1: Repository And Ignore Baseline, Slice 2: Quick Check Script (+6 more)

### Community 50 - "TerminalSnapshot"
Cohesion: 0.14
Nodes (13): Baseline Results, Benchmark Scenarios, Device Profiling Checklist, Goals, Input Latency, Known Bottlenecks To Measure, Minimum Deployable Performance MVP, Muxi Performance (+5 more)

### Community 51 - "UIPress"
Cohesion: 0.14
Nodes (16): Codable, CredentialKind, Decoder, ConnectionProfile, CredentialKind, agent, password, privateKey (+8 more)

### Community 52 - "CodingKeys"
Cohesion: 0.15
Nodes (13): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, lastAttemptFailed (+5 more)

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.09
Nodes (9): Character, ArraySlice, TerminalBuffer, UInt8, VTParser, Int, VTParserTests, UInt32 (+1 more)

### Community 56 - "FailureView"
Cohesion: 0.25
Nodes (7): Action, dismiss, editProfile, retry, FailureView, ConnectionProfile, Void

### Community 58 - "SessionFailure"
Cohesion: 0.14
Nodes (14): Kind, authentication, hostKeyChanged, other, terminalRefused, SessionFailure, SessionState, connected (+6 more)

### Community 59 - "HomeView"
Cohesion: 0.16
Nodes (14): FontSample, FontSettingsView, SizePreview, Double, RootView, NewSessionPicker, SessionTile, ConnectionProfile (+6 more)

### Community 60 - "ProfileEditorView"
Cohesion: 0.29
Nodes (9): CredentialKind, EnvironmentPair, OptionRow, ProfileEditorView, SelectableOption, ConnectionProfile, Void, TransportKind (+1 more)

### Community 61 - "TerminalScreen.swift"
Cohesion: 0.14
Nodes (13): Content, FailureView, LatencySparkline, Observing, Binding, ConnectionProfile, Double, ProfileStore (+5 more)

### Community 62 - "SessionState"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "MouseTrackingMode"
Cohesion: 0.26
Nodes (8): Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString, TerminalBuffer, TerminalEngine, Sendable

### Community 64 - "AIDrawer"
Cohesion: 0.09
Nodes (25): AsyncStream, Channel, ChannelHandlerContext, ChannelInboundHandler, EventLoopGroup, KnownHostStore, LocalizedError, SSHInboundHandler (+17 more)

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 66 - "ArraySlice"
Cohesion: 0.20
Nodes (10): Equatable, CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full, CellSnapshotMode (+2 more)

### Community 71 - "TerminalHostView"
Cohesion: 0.29
Nodes (5): StaticString, TerminalSignposts, UInt8, os, OSSignpostID

### Community 73 - "ConnectionProfile"
Cohesion: 0.29
Nodes (5): AIDrawer, Bool, TerminalTheme, UInt8, Void

### Community 87 - "State"
Cohesion: 0.18
Nodes (7): Foundation, State, csi, escape, ground, osc, oscEscape

### Community 88 - "MouseTrackingMode"
Cohesion: 0.33
Nodes (5): MouseTrackingMode, any, drag, normal, off

## Knowledge Gaps
- **226 isolated node(s):** `idle`, `connecting`, `connected`, `disconnected`, `failed` (+221 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **34 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `TerminalCell` to `TerminalView`, `.begin`, `Key`, `VTParserTests`, `String`, `SSHTransport.swift`, `State`, `Foundation`, `Foundation`, `.connect`, `MuxiApp`, `UIPress`, `CodingKeys`, `NIOSSHPublicKey`, `FailureView`, `SessionFailure`, `HomeView`, `ProfileEditorView`, `AIDrawer`?**
  _High betweenness centrality (0.291) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `TerminalCell`, `AIDrawer`, `State`, `MuxiApp`?**
  _High betweenness centrality (0.110) - this node is a cross-community bridge._
- **Why does `TerminalSession` connect `MuxiApp` to `TerminalView`, `AIDrawer`, `.begin`, `TerminalSession`, `Foundation`, `TerminalCell`, `SessionFailure`, `HomeView`, `TerminalScreen.swift`?**
  _High betweenness centrality (0.106) - this node is a cross-community bridge._
- **Are the 14 inferred relationships involving `TerminalBuffer` (e.g. with `.testAlternateScreenRestoresMainScreen()` and `.testCSIPositionAndEraseLine()`) actually correct?**
  _`TerminalBuffer` has 14 INFERRED edges - model-reasoned connections that need verification._
- **Are the 3 inferred relationships involving `String` (e.g. with `.handle()` and `.drawRow()`) actually correct?**
  _`String` has 3 INFERRED edges - model-reasoned connections that need verification._
- **What connects `idle`, `connecting`, `connected` to the rest of the system?**
  _226 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `TerminalView` be split into smaller, more focused modules?**
  _Cohesion score 0.05089108910891089 - nodes in this community are weakly interconnected._