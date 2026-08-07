# Graph Report - Muxi  (2026-08-08)

## Corpus Check
- 89 files · ~65,009 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1039 nodes · 2106 edges · 69 communities (46 shown, 23 thin omitted)
- Extraction: 94% EXTRACTED · 6% INFERRED · 0% AMBIGUOUS · INFERRED: 117 edges (avg confidence: 0.78)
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

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 81 edges
2. `String` - 61 edges
3. `TerminalSession` - 53 edges
4. `TerminalBuffer` - 45 edges
5. `TerminalBuffer` - 39 edges
6. `TerminalTheme` - 29 edges
7. `VTParser` - 26 edges
8. `FakeTransport` - 25 edges
9. `ProfileStore` - 22 edges
10. `VTParser` - 21 edges

## Surprising Connections (you probably didn't know these)
- `TerminalBuffer` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/TerminalBuffer.swift → Muxi/TerminalUI/TerminalView.swift
- `TerminalSnapshot` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/TerminalBuffer.swift → Muxi/TerminalUI/TerminalView.swift
- `BenchResult` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift
- `measure()` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift
- `swiftVersionSummary()` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift

## Import Cycles
- None detected.

## Communities (69 total, 23 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.05
Nodes (42): CGContext, CGPoint, CGRect, ClosedRange, Comparable, Bool, CGFloat, Bool (+34 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.15
Nodes (11): Date, SessionStore, ConnectionProfile, ConnectionProfile, Double, Duration, TimeInterval, Void (+3 more)

### Community 3 - "Key"
Cohesion: 0.07
Nodes (28): Key, control, deleteForward, down, end, enter, escape, function (+20 more)

### Community 4 - "VTParser"
Cohesion: 0.27
Nodes (8): NewSessionPicker, SessionGridView, SessionTile, ConnectionProfile, Void, TerminalColor, UIColor, TerminalTheme

### Community 5 - "VTParserTests"
Cohesion: 0.06
Nodes (21): Hashable, Bool, Character, Int, TerminalColor, UInt32, UInt8, UnicodeScalar (+13 more)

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
Cohesion: 0.14
Nodes (11): HomeView, Binding, Bool, ConnectionProfile, ProfileStore, Bool, ConnectionProfile, IndexSet (+3 more)

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "State"
Cohesion: 0.18
Nodes (7): Bool, Int, TerminalBuffer, UInt32, UInt8, VTParser, VTParser

### Community 13 - "SSHTransport"
Cohesion: 0.06
Nodes (29): Channel, ChannelHandlerContext, ChannelInboundHandler, CryptoKit, EventLoopGroup, Foundation, Muxi, SSHInboundHandler (+21 more)

### Community 14 - "TerminalSession"
Cohesion: 0.13
Nodes (10): App, ConnectingView, Void, KnownHostsView, MuxiApp, RootView, SettingsDefault, SettingsKey (+2 more)

### Community 15 - "Foundation"
Cohesion: 0.20
Nodes (11): CaseIterable, ColorScheme, Identifiable, Page, modifiers, navigation, tmux, AppTheme (+3 more)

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
Cohesion: 0.05
Nodes (27): MouseTrackingMode, CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full, ArraySlice (+19 more)

### Community 27 - "State"
Cohesion: 0.29
Nodes (6): State, csi, escape, ground, osc, oscEscape

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.40
Nodes (4): Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.40
Nodes (4): Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.23
Nodes (7): KnownHost, KnownHostStore, NIOSSHPublicKey, UserDefaults, KnownHostStoreTests, NIOSSHPublicKey, UserDefaults

### Community 46 - "Muxi"
Cohesion: 0.11
Nodes (16): Input, Latency Budget, Muxi Architecture, Non-Goals, Parser And Buffer, Performance Model, Rendering, Scrollback (+8 more)

### Community 47 - "MuxiApp"
Cohesion: 0.19
Nodes (10): FakeTransport, AsyncStream, Error, UInt8, Bool, Duration, StaticString, TimeInterval (+2 more)

### Community 48 - "TerminalCell"
Cohesion: 0.15
Nodes (8): swiftVersionSummary(), KeyToolbar, Binding, Bool, CGFloat, UInt8, Void, String

### Community 49 - "TerminalColor"
Cohesion: 0.13
Nodes (14): Commit Plan, Current State, Implementation Slices, Muxi Performance Baseline Implementation Plan, Objective, Out Of Scope For This Plan, Slice 1: Repository And Ignore Baseline, Slice 2: Quick Check Script (+6 more)

### Community 50 - "TerminalSnapshot"
Cohesion: 0.14
Nodes (13): Baseline Results, Benchmark Scenarios, Device Profiling Checklist, Goals, Input Latency, Known Bottlenecks To Measure, Minimum Deployable Performance MVP, Muxi Performance (+5 more)

### Community 51 - "UIPress"
Cohesion: 0.16
Nodes (15): Codable, CredentialKind, Decoder, ConnectionProfile, CredentialKind, agent, password, privateKey (+7 more)

### Community 52 - "CodingKeys"
Cohesion: 0.15
Nodes (13): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, lastAttemptFailed (+5 more)

### Community 53 - "AsyncStream"
Cohesion: 0.20
Nodes (9): FontSample, FontSettingsView, SizePreview, Double, TerminalFontFace, courier, menlo, system (+1 more)

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.36
Nodes (3): Int, TerminalSnapshot, TerminalBufferTests

### Community 55 - "TerminalCell"
Cohesion: 0.20
Nodes (9): AnyObject, Error, UInt8, TerminalTransport, TransportEvent, connected, data, disconnected (+1 more)

### Community 56 - "FailureView"
Cohesion: 0.16
Nodes (10): Action, dismiss, editProfile, retry, FailureView, ConnectionProfile, Void, Binding (+2 more)

### Community 57 - "TerminalColor"
Cohesion: 0.24
Nodes (3): Int, UInt8, Task

### Community 58 - "SessionFailure"
Cohesion: 0.14
Nodes (15): Equatable, Kind, authentication, hostKeyChanged, other, terminalRefused, SessionFailure, SessionState (+7 more)

### Community 59 - "HomeView"
Cohesion: 0.33
Nodes (5): EventLoopPromise, KnownHostsAuthenticationDelegate, Int, Void, NIOSSHClientServerAuthenticationDelegate

### Community 60 - "ProfileEditorView"
Cohesion: 0.29
Nodes (9): CredentialKind, EnvironmentPair, OptionRow, ProfileEditorView, SelectableOption, ConnectionProfile, Void, TransportKind (+1 more)

### Community 61 - "TerminalScreen.swift"
Cohesion: 0.16
Nodes (10): SessionCard, SessionPreview, ProfileRow, ConnectionProfile, SettingsView, LatencySparkline, Double, Void (+2 more)

### Community 62 - "SessionState"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "MouseTrackingMode"
Cohesion: 0.10
Nodes (20): StaticString, TerminalSignposts, Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString, TerminalBuffer (+12 more)

### Community 64 - "AIDrawer"
Cohesion: 0.33
Nodes (4): AIDrawer, Bool, UInt8, Void

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 66 - "ArraySlice"
Cohesion: 0.40
Nodes (5): LocalizedError, SSHTransportError, hostKeyChanged, pseudoTerminalRefused, shellRefused

### Community 67 - "Bool"
Cohesion: 0.40
Nodes (3): Int, TerminalWindowSize, ConnectionProfile

## Knowledge Gaps
- **224 isolated node(s):** `PackageDescription`, `full`, `delta`, `full`, `delta` (+219 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **23 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `TerminalCell` to `TerminalView`, `.begin`, `Key`, `VTParserTests`, `String`, `SSHTransport.swift`, `Foundation`, `Foundation`, `.connect`, `UIPress`, `CodingKeys`, `AsyncStream`, `NIOSSHPublicKey`, `TerminalCell`, `FailureView`, `TerminalColor`, `SessionFailure`, `HomeView`, `ProfileEditorView`, `TerminalScreen.swift`, `MouseTrackingMode`, `ArraySlice`?**
  _High betweenness centrality (0.255) - this node is a cross-community bridge._
- **Why does `TerminalSession` connect `.begin` to `TerminalView`, `Bool`, `VTParser`, `SSHTransport.swift`, `TerminalSession`, `Foundation`, `MuxiApp`, `TerminalCell`, `UIPress`, `TerminalCell`, `FailureView`, `TerminalColor`, `SessionFailure`, `TerminalScreen.swift`, `MouseTrackingMode`?**
  _High betweenness centrality (0.134) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `.begin`, `Bool`, `TerminalCell`, `TerminalColor`, `MouseTrackingMode`?**
  _High betweenness centrality (0.101) - this node is a cross-community bridge._
- **Are the 3 inferred relationships involving `String` (e.g. with `.handle()` and `.drawRow()`) actually correct?**
  _`String` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `TerminalSession` (e.g. with `TerminalWindowSize` and `UUID`) actually correct?**
  _`TerminalSession` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 6 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 6 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `full`, `delta` to the rest of the system?**
  _224 weakly-connected nodes found - possible documentation gaps or missing edges._