# Graph Report - Muxi  (2026-08-09)

## Corpus Check
- 89 files · ~68,180 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1033 nodes · 2059 edges · 68 communities (44 shown, 24 thin omitted)
- Extraction: 93% EXTRACTED · 7% INFERRED · 0% AMBIGUOUS · INFERRED: 140 edges (avg confidence: 0.78)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `2953f80c`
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
- CGFloat
- ConnectionProfile

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 81 edges
2. `TerminalBuffer` - 76 edges
3. `String` - 57 edges
4. `TerminalSession` - 54 edges
5. `TerminalTheme` - 29 edges
6. `VTParser` - 27 edges
7. `FakeTransport` - 25 edges
8. `ProfileStore` - 22 edges
9. `VTParser` - 22 edges
10. `KnownHostStore` - 20 edges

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

## Communities (68 total, 24 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.05
Nodes (43): CGContext, CGPoint, CGRect, ClosedRange, Comparable, Hashable, StaticString, TerminalSignposts (+35 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.17
Nodes (7): Bool, Int, TerminalBuffer, UInt32, UInt8, VTParser, VTParser

### Community 3 - "Key"
Cohesion: 0.06
Nodes (29): Key, control, deleteForward, down, end, enter, escape, function (+21 more)

### Community 4 - "VTParser"
Cohesion: 0.05
Nodes (38): AnyObject, Date, Binding, ConnectionProfile, TerminalScreen, SessionStore, ConnectionProfile, ConnectionProfile (+30 more)

### Community 5 - "VTParserTests"
Cohesion: 0.15
Nodes (8): Bool, Character, TerminalColor, UInt32, UnicodeScalar, TerminalCell, TerminalCellTests, TerminalCellFlags

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.11
Nodes (22): CaseIterable, Codable, CredentialKind, Decoder, Identifiable, Page, modifiers, navigation (+14 more)

### Community 8 - "support.js"
Cohesion: 0.07
Nodes (52): boot(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory(), createExternalModules() (+44 more)

### Community 9 - "SSHTransport.swift"
Cohesion: 0.14
Nodes (12): HomeView, Binding, Bool, ConnectionProfile, ProfileStore, Bool, ConnectionProfile, IndexSet (+4 more)

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "State"
Cohesion: 0.15
Nodes (12): Equatable, CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full, MouseTrackingMode (+4 more)

### Community 13 - "SSHTransport"
Cohesion: 0.15
Nodes (13): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, lastAttemptFailed (+5 more)

### Community 14 - "TerminalSession"
Cohesion: 0.11
Nodes (12): App, ConnectingView, Void, KnownHostsView, MuxiApp, ProfileRow, ConnectionProfile, RootView (+4 more)

### Community 15 - "TerminalTheme"
Cohesion: 0.24
Nodes (7): DevelopmentPassword, SessionCard, SessionPreview, SettingsView, TerminalColor, UIColor, TerminalTheme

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
Cohesion: 0.24
Nodes (6): EventLoopPromise, String, KnownHostsAuthenticationDelegate, Int, Void, NIOSSHClientServerAuthenticationDelegate

### Community 27 - "State"
Cohesion: 0.09
Nodes (34): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+26 more)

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
Cohesion: 0.22
Nodes (8): Int, UInt8, TerminalCellFlags, TerminalColor, ansi, defaultBackground, defaultForeground, OptionSet

### Community 48 - "TerminalCell"
Cohesion: 0.23
Nodes (6): KeyToolbar, Binding, Bool, CGFloat, UInt8, Void

### Community 49 - "TerminalColor"
Cohesion: 0.13
Nodes (14): Commit Plan, Current State, Implementation Slices, Muxi Performance Baseline Implementation Plan, Objective, Out Of Scope For This Plan, Slice 1: Repository And Ignore Baseline, Slice 2: Quick Check Script (+6 more)

### Community 50 - "TerminalSnapshot"
Cohesion: 0.14
Nodes (13): Baseline Results, Benchmark Scenarios, Device Profiling Checklist, Goals, Input Latency, Known Bottlenecks To Measure, Minimum Deployable Performance MVP, Muxi Performance (+5 more)

### Community 51 - "Muxi"
Cohesion: 0.36
Nodes (3): Muxi, ConnectionProfile, XCTest

### Community 52 - "TerminalFontFace"
Cohesion: 0.22
Nodes (7): Bool, CGFloat, TerminalFontFace, courier, menlo, system, UIFont

### Community 53 - "AsyncStream"
Cohesion: 0.31
Nodes (4): Bool, Context, TerminalHostView, UIViewRepresentable

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.05
Nodes (19): MouseTrackingMode, ArraySlice, Bool, CellSnapshotMode, Character, IndexSet, Int, ScrollbackSnapshotMode (+11 more)

### Community 55 - "AppTheme"
Cohesion: 0.40
Nodes (5): ColorScheme, AppTheme, day, night, system

### Community 56 - "FailureView"
Cohesion: 0.25
Nodes (7): Action, dismiss, editProfile, retry, FailureView, ConnectionProfile, Void

### Community 58 - "SessionFailure"
Cohesion: 0.14
Nodes (14): Kind, authentication, hostKeyChanged, other, terminalRefused, SessionFailure, SessionState, connected (+6 more)

### Community 59 - "HomeView"
Cohesion: 0.40
Nodes (5): NewSessionPicker, SessionGridView, SessionTile, ConnectionProfile, Void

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
Cohesion: 0.24
Nodes (8): Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString, TerminalBuffer, TerminalEngine, Sendable

### Community 64 - "AIDrawer"
Cohesion: 0.09
Nodes (23): Channel, ChannelHandlerContext, ChannelInboundHandler, EventLoopGroup, LocalizedError, SSHInboundHandler, SSHTransport, SSHTransportError (+15 more)

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 73 - "ConnectionProfile"
Cohesion: 0.40
Nodes (4): AIDrawer, Bool, UInt8, Void

## Knowledge Gaps
- **224 isolated node(s):** `PackageDescription`, `full`, `delta`, `full`, `delta` (+219 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **24 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `TerminalView`, `AIDrawer`, `Key`, `VTParser`, `String`, `SSHTransport.swift`, `SSHTransport`, `.connect`, `TerminalTheme`, `TerminalCell`, `TerminalFontFace`, `NIOSSHPublicKey`, `AppTheme`, `FailureView`, `SessionFailure`, `State`, `ProfileEditorView`, `TerminalScreen.swift`?**
  _High betweenness centrality (0.245) - this node is a cross-community bridge._
- **Why does `TerminalSession` connect `VTParser` to `TerminalView`, `AIDrawer`, `String`, `String`, `SSHTransport.swift`, `TerminalSession`, `TerminalTheme`, `AsyncStream`, `SessionFailure`, `HomeView`, `TerminalScreen.swift`, `MouseTrackingMode`?**
  _High betweenness centrality (0.130) - this node is a cross-community bridge._
- **Why does `TerminalBuffer` connect `NIOSSHPublicKey` to `String`, `State`, `State`, `VTParserTests`?**
  _High betweenness centrality (0.098) - this node is a cross-community bridge._
- **Are the 29 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 29 INFERRED edges - model-reasoned connections that need verification._
- **Are the 3 inferred relationships involving `String` (e.g. with `.handle()` and `.drawRow()`) actually correct?**
  _`String` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `TerminalSession` (e.g. with `TerminalWindowSize` and `UUID`) actually correct?**
  _`TerminalSession` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `full`, `delta` to the rest of the system?**
  _224 weakly-connected nodes found - possible documentation gaps or missing edges._