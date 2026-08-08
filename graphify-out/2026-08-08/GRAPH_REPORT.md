# Graph Report - Muxi  (2026-08-08)

## Corpus Check
- 89 files · ~65,009 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1071 nodes · 2106 edges · 86 communities (50 shown, 36 thin omitted)
- Extraction: 94% EXTRACTED · 6% INFERRED · 0% AMBIGUOUS · INFERRED: 121 edges (avg confidence: 0.78)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `95640b4d`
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
- ConnectionProfile
- ConnectionProfile
- CGFloat
- ConnectionProfile
- ConnectionProfile
- ConnectionProfile
- ConnectionProfile
- ConnectionProfile
- Error
- TerminalSnapshot
- TerminalColor
- UIColor
- StaticString

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 78 edges
2. `TerminalSession` - 51 edges
3. `TerminalBuffer` - 51 edges
4. `TerminalBuffer` - 45 edges
5. `String` - 39 edges
6. `TerminalTheme` - 29 edges
7. `VTParser` - 26 edges
8. `VTParser` - 21 edges
9. `KnownHostStore` - 20 edges
10. `Key` - 19 edges

## Surprising Connections (you probably didn't know these)
- `FailureView` --references--> `ConnectionProfile`  [EXTRACTED]
  Muxi/App/FailureView.swift → MuxiTests/TerminalSessionTests.swift
- `ProfileEditorView` --references--> `ConnectionProfile`  [EXTRACTED]
  Muxi/App/ProfileEditorView.swift → MuxiTests/TerminalSessionTests.swift
- `NewSessionPicker` --references--> `ConnectionProfile`  [EXTRACTED]
  Muxi/App/SessionGridView.swift → MuxiTests/TerminalSessionTests.swift
- `TerminalScreen` --references--> `ConnectionProfile`  [EXTRACTED]
  Muxi/App/TerminalScreen.swift → MuxiTests/TerminalSessionTests.swift
- `TerminalSession` --references--> `ConnectionProfile`  [EXTRACTED]
  Muxi/Session/TerminalSession.swift → MuxiTests/TerminalSessionTests.swift

## Import Cycles
- None detected.

## Communities (86 total, 36 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.06
Nodes (38): CGContext, CGPoint, CGRect, ClosedRange, Comparable, Bool, CGFloat, BackgroundFillKey (+30 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.31
Nodes (3): SessionStore, ConnectionProfile, ObservableObject

### Community 3 - "Key"
Cohesion: 0.06
Nodes (28): Key, control, deleteForward, down, end, enter, escape, function (+20 more)

### Community 4 - "VTParser"
Cohesion: 0.38
Nodes (6): NewSessionPicker, SessionGridView, SessionTile, ProfileStore, SessionStore, Void

### Community 5 - "VTParserTests"
Cohesion: 0.14
Nodes (9): Bool, Character, TerminalColor, UInt32, UnicodeScalar, TerminalCell, TerminalCellTests, TerminalCellFlags (+1 more)

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.13
Nodes (26): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+18 more)

### Community 8 - "support.js"
Cohesion: 0.07
Nodes (52): boot(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory(), createExternalModules() (+44 more)

### Community 9 - "SSHTransport.swift"
Cohesion: 0.19
Nodes (8): ProfileStore, Bool, ConnectionProfile, IndexSet, UserDefaults, ProfileStoreTests, UserDefaults, UUID

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "State"
Cohesion: 0.08
Nodes (14): ArraySlice, Character, String, TerminalBuffer, Bool, Int, TerminalBuffer, UInt32 (+6 more)

### Community 13 - "SSHTransport"
Cohesion: 0.05
Nodes (37): AnyObject, Channel, ChannelHandlerContext, ChannelInboundHandler, EventLoopGroup, LocalizedError, SSHInboundHandler, SSHTransport (+29 more)

### Community 14 - "TerminalSession"
Cohesion: 0.11
Nodes (12): App, AIDrawer, Bool, UInt8, Void, MuxiApp, RootView, SettingsDefault (+4 more)

### Community 15 - "Foundation"
Cohesion: 0.40
Nodes (5): ColorScheme, AppTheme, day, night, system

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
Cohesion: 0.10
Nodes (13): MouseTrackingMode, ArraySlice, Bool, CellSnapshotMode, Character, IndexSet, Int, ScrollbackSnapshotMode (+5 more)

### Community 27 - "State"
Cohesion: 0.22
Nodes (7): Binding, State, csi, escape, ground, osc, oscEscape

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.40
Nodes (4): Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.40
Nodes (4): Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.08
Nodes (21): swiftVersionSummary(), CryptoKit, EventLoopPromise, Muxi, String, KnownHost, KnownHostsAuthenticationDelegate, KnownHostStore (+13 more)

### Community 46 - "Muxi"
Cohesion: 0.11
Nodes (16): Input, Latency Budget, Muxi Architecture, Non-Goals, Parser And Buffer, Performance Model, Rendering, Scrollback (+8 more)

### Community 47 - "MuxiApp"
Cohesion: 0.23
Nodes (8): FakeTransport, Bool, Duration, String, TimeInterval, TerminalSessionTests, StaticString, UInt

### Community 48 - "TerminalCell"
Cohesion: 0.30
Nodes (6): KeyToolbar, Binding, Bool, UInt8, Void, String

### Community 49 - "TerminalColor"
Cohesion: 0.13
Nodes (14): Commit Plan, Current State, Implementation Slices, Muxi Performance Baseline Implementation Plan, Objective, Out Of Scope For This Plan, Slice 1: Repository And Ignore Baseline, Slice 2: Quick Check Script (+6 more)

### Community 50 - "TerminalSnapshot"
Cohesion: 0.14
Nodes (13): Baseline Results, Benchmark Scenarios, Device Profiling Checklist, Goals, Input Latency, Known Bottlenecks To Measure, Minimum Deployable Performance MVP, Muxi Performance (+5 more)

### Community 51 - "UIPress"
Cohesion: 0.17
Nodes (15): Codable, CredentialKind, Decoder, Identifiable, ConnectionProfile, CredentialKind, agent, password (+7 more)

### Community 52 - "CodingKeys"
Cohesion: 0.15
Nodes (13): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, lastAttemptFailed (+5 more)

### Community 53 - "AsyncStream"
Cohesion: 0.38
Nodes (6): FontSample, FontSettingsView, SizePreview, Double, String, TerminalFontFace

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.16
Nodes (3): Int, TerminalSnapshot, VTParserTests

### Community 55 - "TerminalCell"
Cohesion: 0.15
Nodes (12): Equatable, CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full, MouseTrackingMode (+4 more)

### Community 56 - "FailureView"
Cohesion: 0.16
Nodes (10): Action, dismiss, editProfile, retry, FailureView, String, Void, ProfileStore (+2 more)

### Community 57 - "TerminalColor"
Cohesion: 0.15
Nodes (14): Date, Double, Duration, Int, TimeInterval, UInt8, Void, TerminalSession (+6 more)

### Community 58 - "SessionFailure"
Cohesion: 0.13
Nodes (15): Error, Kind, authentication, hostKeyChanged, other, terminalRefused, SessionFailure, SessionState (+7 more)

### Community 59 - "HomeView"
Cohesion: 0.19
Nodes (9): CGFloat, ConnectingView, Void, SessionCard, SessionPreview, String, TerminalTheme, TerminalColor (+1 more)

### Community 60 - "ProfileEditorView"
Cohesion: 0.39
Nodes (7): CredentialKind, EnvironmentPair, ProfileEditorView, SelectableOption, String, Void, TransportKind

### Community 61 - "TerminalScreen.swift"
Cohesion: 0.17
Nodes (10): KnownHost, KnownHostsView, OptionRow, SettingsView, LatencySparkline, Double, Void, TerminalTopBar (+2 more)

### Community 62 - "SessionState"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "MouseTrackingMode"
Cohesion: 0.26
Nodes (8): Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString, TerminalBuffer, TerminalEngine, Sendable

### Community 64 - "AIDrawer"
Cohesion: 0.24
Nodes (6): StaticString, TerminalSignposts, UInt8, UIPress, OSSignpostID, UIPressesEvent

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 66 - "ArraySlice"
Cohesion: 0.23
Nodes (8): IndexSet, CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full, TerminalSnapshot

### Community 67 - "Bool"
Cohesion: 0.22
Nodes (9): Hashable, Int, UInt8, TerminalCellFlags, TerminalColor, ansi, defaultBackground, defaultForeground (+1 more)

### Community 69 - "ConnectionProfile"
Cohesion: 0.24
Nodes (7): HomeView, Binding, Bool, ProfileStore, SessionStore, ProfileRow, ConnectionProfile

### Community 70 - "TerminalFontFace"
Cohesion: 0.20
Nodes (9): CaseIterable, Page, modifiers, navigation, tmux, TerminalFontFace, courier, menlo (+1 more)

### Community 71 - "TerminalHostView"
Cohesion: 0.31
Nodes (4): Bool, Context, TerminalHostView, UIViewRepresentable

## Knowledge Gaps
- **224 isolated node(s):** `retry`, `editProfile`, `modifiers`, `navigation`, `tmux` (+219 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **36 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `.connect` to `TerminalView`, `AIDrawer`, `Key`, `TerminalFontFace`, `String`, `SSHTransport.swift`, `SSHTransport`, `UIPress`, `CodingKeys`, `NIOSSHPublicKey`, `Foundation`?**
  _High betweenness centrality (0.215) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `AIDrawer`, `SSHTransport`, `.connect`, `TerminalHostView`?**
  _High betweenness centrality (0.098) - this node is a cross-community bridge._
- **Why does `TerminalSession` connect `TerminalColor` to `.begin`, `VTParser`, `ConnectionProfile`, `TerminalHostView`, `.disconnect`, `HomeView`, `MuxiApp`, `UIPress`, `FailureView`, `SessionFailure`, `State`, `TerminalScreen.swift`?**
  _High betweenness centrality (0.082) - this node is a cross-community bridge._
- **Are the 6 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 6 INFERRED edges - model-reasoned connections that need verification._
- **What connects `retry`, `editProfile`, `modifiers` to the rest of the system?**
  _224 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `TerminalView` be split into smaller, more focused modules?**
  _Cohesion score 0.059006211180124224 - nodes in this community are weakly interconnected._
- **Should `TerminalBuffer` be split into smaller, more focused modules?**
  _Cohesion score 0.06060606060606061 - nodes in this community are weakly interconnected._