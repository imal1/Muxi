# Graph Report - Muxi  (2026-08-09)

## Corpus Check
- 104 files · ~75,175 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1042 nodes · 2018 edges · 82 communities (43 shown, 39 thin omitted)
- Extraction: 92% EXTRACTED · 8% INFERRED · 0% AMBIGUOUS · INFERRED: 158 edges (avg confidence: 0.78)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `6c5fdabd`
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
- TerminalTheme
- TransportEvent
- Package.swift
- Memory Maintenance
- CODING AGENTS: READ THIS FIRST
- AGENTS.md
- CLAUDE.md
- Mosh wraps the SSH Transport rather than sitting beside it, and is deferred
- Stages are reported as they complete, not declared up front
- The key toolbar takes layout space instead of floating over the terminal
- String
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
- Muxi
- TerminalFontFace
- AsyncStream
- NIOSSHPublicKey
- AppTheme
- FailureView
- KnownHostStore.swift
- SessionFailure
- HomeView
- ProfileEditorView
- TerminalScreen.swift
- SessionState
- MouseTrackingMode
- AIDrawer
- TerminalCellTests
- SessionStore
- TerminalWindowSize
- CGFloat
- ConnectingView
- Binding
- ConnectionProfile
- TerminalSnapshot
- ConnectionProfile
- 07-ai-drawer.md
- 08-profile-editor.md
- 09-session-grid.md
- 10-connecting-screen.md
- 11-failure-screen.md
- 12-settings-screen.md
- 13-font-picker.md
- 14-keys-screen.md

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 81 edges
2. `TerminalBuffer` - 76 edges
3. `String` - 57 edges
4. `TerminalSession` - 54 edges
5. `VTParser` - 46 edges
6. `TerminalTheme` - 29 edges
7. `FakeTransport` - 25 edges
8. `ProfileStore` - 22 edges
9. `KnownHostStore` - 20 edges
10. `Key` - 19 edges

## Surprising Connections (you probably didn't know these)
- `parseWorkload()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalCore/TerminalBuffer.swift
- `scrollbackCOWAfterSnapshot()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalCore/TerminalBuffer.swift
- `scrollbackPressure()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalCore/TerminalBuffer.swift
- `snapshotLargeUpdate()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalCore/TerminalBuffer.swift
- `snapshotSmallUpdate()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalCore/TerminalBuffer.swift

## Import Cycles
- None detected.

## Communities (82 total, 39 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.05
Nodes (42): CGContext, CGPoint, CGRect, ClosedRange, Comparable, Bool, CGFloat, Bool (+34 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.28
Nodes (19): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+11 more)

### Community 3 - "Key"
Cohesion: 0.06
Nodes (28): Key, control, deleteForward, down, end, enter, escape, function (+20 more)

### Community 4 - "VTParser"
Cohesion: 0.06
Nodes (38): AnyObject, Date, SessionGridView, SessionStore, ConnectionProfile, ConnectionProfile, Double, Duration (+30 more)

### Community 5 - "VTParserTests"
Cohesion: 0.07
Nodes (23): Hashable, Muxi, Bool, Character, Int, TerminalColor, UInt32, UInt8 (+15 more)

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.10
Nodes (26): CaseIterable, Codable, CredentialKind, Decoder, Identifiable, Page, modifiers, navigation (+18 more)

### Community 8 - "support.js"
Cohesion: 0.07
Nodes (52): boot(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory(), createExternalModules() (+44 more)

### Community 9 - "SSHTransport.swift"
Cohesion: 0.14
Nodes (11): HomeView, Binding, Bool, ConnectionProfile, ProfileStore, Bool, ConnectionProfile, IndexSet (+3 more)

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "State"
Cohesion: 0.33
Nodes (5): MouseTrackingMode, any, drag, normal, off

### Community 13 - "SSHTransport"
Cohesion: 0.15
Nodes (13): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, lastAttemptFailed (+5 more)

### Community 14 - "TerminalSession"
Cohesion: 0.11
Nodes (13): App, AIDrawer, Bool, UInt8, Void, ConnectingView, Void, KnownHostsView (+5 more)

### Community 15 - "TerminalTheme"
Cohesion: 0.26
Nodes (6): KnownHost, KnownHostStore, NIOSSHPublicKey, UserDefaults, KnownHostStoreTests, NIOSSHPublicKey

### Community 19 - "Memory Maintenance"
Cohesion: 0.33
Nodes (5): Add/update threshold, Discovery Model, Maintenance Actions, Memory Maintenance, Style

### Community 20 - "CODING AGENTS: READ THIS FIRST"
Cohesion: 0.40
Nodes (4): About the design files, Bundle contents, CODING AGENTS: READ THIS FIRST, What you should do — IMPORTANT

### Community 22 - "CLAUDE.md"
Cohesion: 0.33
Nodes (5): Agent skills, Domain docs, graphify, Issue tracker, Triage labels

### Community 26 - "String"
Cohesion: 0.20
Nodes (9): CryptoKit, LocalizedError, SSHTransportError, hostKeyChanged, pseudoTerminalRefused, shellRefused, NIOCore, NIOPosix (+1 more)

### Community 27 - "State"
Cohesion: 0.15
Nodes (10): Binding, ConnectionProfile, TerminalScreen, State, csi, escape, escapeIntermediate, ground (+2 more)

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.33
Nodes (5): Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.33
Nodes (5): Comments, Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.29
Nodes (7): Equatable, CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full

### Community 46 - "Muxi"
Cohesion: 0.11
Nodes (16): Input, Latency Budget, Muxi Architecture, Non-Goals, Parser And Buffer, Performance Model, Rendering, Scrollback (+8 more)

### Community 47 - "MuxiApp"
Cohesion: 0.33
Nodes (5): EventLoopPromise, KnownHostsAuthenticationDelegate, Int, Void, NIOSSHClientServerAuthenticationDelegate

### Community 48 - "TerminalCell"
Cohesion: 0.20
Nodes (7): KeyToolbar, Binding, Bool, CGFloat, UInt8, Void, String

### Community 49 - "TerminalColor"
Cohesion: 0.13
Nodes (14): Commit Plan, Current State, Implementation Slices, Muxi Performance Baseline Implementation Plan, Objective, Out Of Scope For This Plan, Slice 1: Repository And Ignore Baseline, Slice 2: Quick Check Script (+6 more)

### Community 50 - "TerminalSnapshot"
Cohesion: 0.14
Nodes (13): Baseline Results, Benchmark Scenarios, Device Profiling Checklist, Goals, Input Latency, Known Bottlenecks To Measure, Minimum Deployable Performance MVP, Muxi Performance (+5 more)

### Community 51 - "Muxi"
Cohesion: 0.29
Nodes (6): Acceptance criteria are numeric, Implementation Decisions, Landing the visual design the interface was built from, Problem Statement, Solution, Source of truth

### Community 53 - "AsyncStream"
Cohesion: 0.23
Nodes (6): StaticString, TerminalSignposts, UInt8, UIPress, OSSignpostID, UIPressesEvent

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.05
Nodes (22): MouseTrackingMode, ArraySlice, Bool, CellSnapshotMode, Character, IndexSet, Int, ScrollbackSnapshotMode (+14 more)

### Community 55 - "AppTheme"
Cohesion: 0.33
Nodes (5): ColorScheme, AppTheme, day, night, system

### Community 56 - "FailureView"
Cohesion: 0.25
Nodes (7): Action, dismiss, editProfile, retry, FailureView, ConnectionProfile, Void

### Community 57 - "KnownHostStore.swift"
Cohesion: 0.40
Nodes (4): NewSessionPicker, SessionTile, ConnectionProfile, Void

### Community 58 - "SessionFailure"
Cohesion: 0.12
Nodes (15): Kind, authentication, hostKeyChanged, other, terminalRefused, SessionFailure, SessionState, connected (+7 more)

### Community 59 - "HomeView"
Cohesion: 0.19
Nodes (8): DevelopmentPassword, SessionCard, SessionPreview, RootView, SettingsView, TerminalColor, UIColor, TerminalTheme

### Community 60 - "ProfileEditorView"
Cohesion: 0.29
Nodes (9): CredentialKind, EnvironmentPair, OptionRow, ProfileEditorView, SelectableOption, ConnectionProfile, Void, TransportKind (+1 more)

### Community 61 - "TerminalScreen.swift"
Cohesion: 0.22
Nodes (11): Content, FontSample, FontSettingsView, SizePreview, Double, LatencySparkline, Observing, Double (+3 more)

### Community 62 - "SessionState"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "MouseTrackingMode"
Cohesion: 0.23
Nodes (9): Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString, TerminalBuffer, UInt8, TerminalEngine (+1 more)

### Community 64 - "AIDrawer"
Cohesion: 0.14
Nodes (14): Channel, ChannelHandlerContext, ChannelInboundHandler, EventLoopGroup, SSHInboundHandler, SSHTransport, Any, AsyncStream (+6 more)

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

## Knowledge Gaps
- **237 isolated node(s):** `PackageDescription`, `full`, `delta`, `full`, `delta` (+232 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **39 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `TerminalCell` to `TerminalView`, `.begin`, `Key`, `VTParser`, `VTParserTests`, `String`, `SSHTransport.swift`, `SSHTransport`, `TerminalTheme`, `String`, `MuxiApp`, `AsyncStream`, `NIOSSHPublicKey`, `AppTheme`, `FailureView`, `SessionFailure`, `HomeView`, `ProfileEditorView`, `TerminalScreen.swift`?**
  _High betweenness centrality (0.224) - this node is a cross-community bridge._
- **Why does `TerminalSession` connect `VTParser` to `TerminalView`, `String`, `State`, `SSHTransport.swift`, `TerminalSession`, `TerminalCell`, `AsyncStream`, `KnownHostStore.swift`, `SessionFailure`, `HomeView`, `TerminalScreen.swift`, `MouseTrackingMode`?**
  _High betweenness centrality (0.115) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `TerminalCell`, `VTParser`, `AsyncStream`?**
  _High betweenness centrality (0.099) - this node is a cross-community bridge._
- **Are the 29 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 29 INFERRED edges - model-reasoned connections that need verification._
- **Are the 3 inferred relationships involving `String` (e.g. with `.handle()` and `.drawRow()`) actually correct?**
  _`String` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `TerminalSession` (e.g. with `TerminalWindowSize` and `UUID`) actually correct?**
  _`TerminalSession` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 25 inferred relationships involving `VTParser` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`VTParser` has 25 INFERRED edges - model-reasoned connections that need verification._