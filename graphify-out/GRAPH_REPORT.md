# Graph Report - Muxi  (2026-08-09)

## Corpus Check
- 89 files · ~68,180 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1045 nodes · 2087 edges · 74 communities (46 shown, 28 thin omitted)
- Extraction: 92% EXTRACTED · 8% INFERRED · 0% AMBIGUOUS · INFERRED: 168 edges (avg confidence: 0.79)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `628fae6f`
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

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 81 edges
2. `TerminalBuffer` - 61 edges
3. `String` - 54 edges
4. `TerminalSession` - 51 edges
5. `VTParser` - 37 edges
6. `VTParser` - 27 edges
7. `TerminalTheme` - 26 edges
8. `FakeTransport` - 25 edges
9. `ProfileStore` - 20 edges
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

## Communities (74 total, 28 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.05
Nodes (43): CGContext, CGPoint, CGRect, ClosedRange, Comparable, Hashable, Bool, CGFloat (+35 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.15
Nodes (24): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+16 more)

### Community 3 - "Key"
Cohesion: 0.07
Nodes (28): Key, control, deleteForward, down, end, enter, escape, function (+20 more)

### Community 4 - "VTParser"
Cohesion: 0.19
Nodes (10): FakeTransport, AsyncStream, Error, UInt8, Bool, Duration, StaticString, TimeInterval (+2 more)

### Community 5 - "VTParserTests"
Cohesion: 0.15
Nodes (8): Bool, Character, TerminalColor, UInt32, UnicodeScalar, TerminalCell, TerminalCellTests, TerminalCellFlags

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.24
Nodes (9): Codable, CredentialKind, agent, password, privateKey, Bool, TransportKind, mosh (+1 more)

### Community 8 - "support.js"
Cohesion: 0.07
Nodes (52): boot(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory(), createExternalModules() (+44 more)

### Community 9 - "SSHTransport.swift"
Cohesion: 0.19
Nodes (8): ProfileStore, Bool, ConnectionProfile, IndexSet, UserDefaults, ProfileStoreTests, UserDefaults, XCTestCase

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
Cohesion: 0.12
Nodes (11): App, KnownHostsView, MuxiApp, ProfileRow, ConnectionProfile, RootView, SettingsDefault, SettingsKey (+3 more)

### Community 15 - "TerminalTheme"
Cohesion: 0.19
Nodes (12): Binding, ConnectionProfile, DevelopmentPassword, HomeView, SessionCard, SessionPreview, Bool, String (+4 more)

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
Cohesion: 0.19
Nodes (8): swiftVersionSummary(), CredentialKind, Decoder, ConnectionProfile, Int, String, TransportKind, UUID

### Community 27 - "State"
Cohesion: 0.10
Nodes (15): Foundation, State, csi, escape, escapeIntermediate, ground, osc, oscEscape (+7 more)

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.33
Nodes (5): Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.33
Nodes (5): Comments, Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.16
Nodes (8): VTParser, Int, String, VTParserTests, TerminalBuffer, TerminalSnapshot, UInt32, UInt8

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
Cohesion: 0.13
Nodes (12): Date, ConnectionProfile, Double, Duration, Int, TimeInterval, UInt8, Void (+4 more)

### Community 52 - "TerminalFontFace"
Cohesion: 0.22
Nodes (10): CaseIterable, Identifiable, Page, modifiers, navigation, tmux, TerminalFontFace, courier (+2 more)

### Community 53 - "AsyncStream"
Cohesion: 0.22
Nodes (6): StaticString, TerminalSignposts, UIPress, os, OSSignpostID, UIPressesEvent

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.07
Nodes (22): MouseTrackingMode, CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full, ArraySlice (+14 more)

### Community 55 - "AppTheme"
Cohesion: 0.25
Nodes (6): ColorScheme, AppTheme, day, night, system, UIKit

### Community 56 - "FailureView"
Cohesion: 0.16
Nodes (10): Action, dismiss, editProfile, retry, FailureView, ConnectionProfile, Void, Binding (+2 more)

### Community 57 - "KnownHostStore.swift"
Cohesion: 0.20
Nodes (9): AnyObject, Error, UInt8, TerminalTransport, TransportEvent, connected, data, disconnected (+1 more)

### Community 58 - "SessionFailure"
Cohesion: 0.14
Nodes (15): Equatable, Kind, authentication, hostKeyChanged, other, terminalRefused, SessionFailure, SessionState (+7 more)

### Community 59 - "HomeView"
Cohesion: 0.27
Nodes (8): NewSessionPicker, SessionGridView, SessionTile, ConnectionProfile, Void, TerminalColor, UIColor, TerminalTheme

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
Cohesion: 0.20
Nodes (10): Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString, TerminalBuffer, UInt8, TerminalEngine (+2 more)

### Community 64 - "AIDrawer"
Cohesion: 0.05
Nodes (38): Channel, ChannelHandlerContext, ChannelInboundHandler, CryptoKit, EventLoopGroup, EventLoopPromise, LocalizedError, Muxi (+30 more)

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 67 - "TerminalWindowSize"
Cohesion: 0.40
Nodes (3): Int, TerminalWindowSize, ConnectionProfile

### Community 73 - "ConnectionProfile"
Cohesion: 0.33
Nodes (4): AIDrawer, Bool, UInt8, Void

## Knowledge Gaps
- **224 isolated node(s):** `Comments`, `Comments`, `Comments`, `ground`, `escape` (+219 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **28 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `TerminalView`, `.begin`, `Key`, `String`, `SSHTransport.swift`, `SSHTransport`, `TerminalCell`, `Muxi`, `TerminalFontFace`, `AsyncStream`, `NIOSSHPublicKey`, `AppTheme`, `FailureView`, `KnownHostStore.swift`, `SessionFailure`, `ProfileEditorView`, `TerminalScreen.swift`, `AIDrawer`, `SessionStore`?**
  _High betweenness centrality (0.247) - this node is a cross-community bridge._
- **Why does `TerminalSession` connect `Muxi` to `TerminalView`, `SessionStore`, `String`, `VTParser`, `ConnectingView`, `TerminalWindowSize`, `TerminalFontFace`, `FailureView`, `KnownHostStore.swift`, `SessionFailure`, `HomeView`, `TerminalScreen.swift`, `MouseTrackingMode`?**
  _High betweenness centrality (0.120) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `TerminalWindowSize`, `String`, `Muxi`, `AsyncStream`?**
  _High betweenness centrality (0.093) - this node is a cross-community bridge._
- **Are the 14 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 14 INFERRED edges - model-reasoned connections that need verification._
- **Are the 3 inferred relationships involving `String` (e.g. with `.handle()` and `.drawRow()`) actually correct?**
  _`String` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `TerminalSession` (e.g. with `TerminalWindowSize` and `UUID`) actually correct?**
  _`TerminalSession` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 16 inferred relationships involving `VTParser` (e.g. with `TerminalEngine` and `.testAlternateScreenRestoresMainScreen()`) actually correct?**
  _`VTParser` has 16 INFERRED edges - model-reasoned connections that need verification._