# Graph Report - Muxi  (2026-08-10)

## Corpus Check
- 106 files · ~85,635 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1173 nodes · 2320 edges · 98 communities (58 shown, 40 thin omitted)
- Extraction: 93% EXTRACTED · 7% INFERRED · 0% AMBIGUOUS · INFERRED: 173 edges (avg confidence: 0.79)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `9dfd165f`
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
- TerminalSession
- FakeTransport
- CellPosition
- TextAttributesKey
- .sendMouse
- .put
- SessionStore
- .init
- SessionPreview
- TerminalFontFace
- TerminalHostView
- Task
- Bool
- FontSettingsView
- .appendScrollbackRow
- AIDrawer

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 91 edges
2. `TerminalBuffer` - 77 edges
3. `String` - 74 edges
4. `TerminalSession` - 55 edges
5. `VTParser` - 46 edges
6. `TerminalTheme` - 45 edges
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

## Communities (98 total, 40 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.14
Nodes (11): TerminalSnapshot, TimeInterval, UInt8, Void, TerminalView, Timer, UIKeyboardAppearance, UIKeyInput (+3 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.28
Nodes (19): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+11 more)

### Community 3 - "Key"
Cohesion: 0.12
Nodes (17): Key, control, deleteForward, down, end, enter, escape, function (+9 more)

### Community 4 - "VTParser"
Cohesion: 0.05
Nodes (41): AnyObject, Binding, ConnectionProfile, TerminalScreen, SessionStore, ConnectionProfile, ConnectionProfile, Date (+33 more)

### Community 5 - "VTParserTests"
Cohesion: 0.19
Nodes (7): TerminalColor, CGFloat, StaticString, UIColor, UInt, UInt32, TerminalThemeTests

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.20
Nodes (13): Codable, Decoder, ConnectionProfile, CredentialKind, agent, password, privateKey, Bool (+5 more)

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
Cohesion: 0.11
Nodes (26): BlinkingCaret, DesignButtonStyle, DesignChip, DesignHairline, DesignRow, DesignSegmentedControl, Kind, primary (+18 more)

### Community 13 - "SSHTransport"
Cohesion: 0.14
Nodes (14): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, lastAttemptFailed (+6 more)

### Community 14 - "TerminalSession"
Cohesion: 0.09
Nodes (13): App, ConnectingView, Void, KnownHostsView, MuxiApp, ProfileRow, ConnectionProfile, RootView (+5 more)

### Community 15 - "TerminalTheme"
Cohesion: 0.26
Nodes (6): KnownHostStore, NIOSSHPublicKey, UserDefaults, KnownHostStoreTests, NIOSSHPublicKey, UserDefaults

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
Cohesion: 0.33
Nodes (5): Observing, Bool, Content, Void, TerminalTopBar

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.33
Nodes (5): Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.33
Nodes (5): Comments, Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.26
Nodes (5): Bool, Int, UInt8, UIPress, TerminalInputEncoder

### Community 46 - "Muxi"
Cohesion: 0.11
Nodes (16): Input, Latency Budget, Muxi Architecture, Non-Goals, Parser And Buffer, Performance Model, Rendering, Scrollback (+8 more)

### Community 47 - "MuxiApp"
Cohesion: 0.33
Nodes (5): EventLoopPromise, KnownHostsAuthenticationDelegate, Int, Void, NIOSSHClientServerAuthenticationDelegate

### Community 48 - "TerminalCell"
Cohesion: 0.20
Nodes (10): ButtonStyle, KeyButtonStyle, KeyToolbar, Binding, Bool, CGFloat, Configuration, UIColor (+2 more)

### Community 49 - "TerminalColor"
Cohesion: 0.13
Nodes (14): Commit Plan, Current State, Implementation Slices, Muxi Performance Baseline Implementation Plan, Objective, Out Of Scope For This Plan, Slice 1: Repository And Ignore Baseline, Slice 2: Quick Check Script (+6 more)

### Community 50 - "TerminalSnapshot"
Cohesion: 0.14
Nodes (13): Baseline Results, Benchmark Scenarios, Device Profiling Checklist, Goals, Input Latency, Known Bottlenecks To Measure, Minimum Deployable Performance MVP, Muxi Performance (+5 more)

### Community 51 - "Muxi"
Cohesion: 0.29
Nodes (6): Acceptance criteria are numeric, Implementation Decisions, Landing the visual design the interface was built from, Problem Statement, Solution, Source of truth

### Community 52 - "TerminalFontFace"
Cohesion: 0.24
Nodes (6): StaticString, TerminalSignposts, UInt8, UIPress, OSSignpostID, UIPressesEvent

### Community 53 - "AsyncStream"
Cohesion: 0.18
Nodes (10): Bool, Character, TerminalColor, UInt32, UInt8, UnicodeScalar, OptionSet, TerminalCellFlags (+2 more)

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.10
Nodes (10): Bool, Int, TerminalBuffer, UInt32, UInt8, VTParser, TerminalCellTests, Int (+2 more)

### Community 55 - "AppTheme"
Cohesion: 0.20
Nodes (11): CaseIterable, ColorScheme, Identifiable, Page, modifiers, navigation, tmux, AppTheme (+3 more)

### Community 56 - "FailureView"
Cohesion: 0.07
Nodes (23): MouseTrackingMode, CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full, ArraySlice (+15 more)

### Community 57 - "KnownHostStore.swift"
Cohesion: 0.27
Nodes (8): Equatable, Int, PreviewLine, PreviewRun, TerminalColor, ansi, defaultBackground, defaultForeground

### Community 58 - "SessionFailure"
Cohesion: 0.14
Nodes (14): Kind, authentication, hostKeyChanged, other, terminalRefused, SessionFailure, SessionState, connected (+6 more)

### Community 59 - "HomeView"
Cohesion: 0.16
Nodes (14): NewSessionPicker, SessionGridView, SessionTile, Bool, ConnectionProfile, Void, ScreenHeader, Void (+6 more)

### Community 60 - "ProfileEditorView"
Cohesion: 0.10
Nodes (19): Action, dismiss, editProfile, retry, FailureView, ConnectionProfile, Void, EnvironmentPair (+11 more)

### Community 61 - "TerminalScreen.swift"
Cohesion: 0.16
Nodes (13): EdgeInsets, Font, FontSample, Void, Binding, SettingsView, Binding, Bool (+5 more)

### Community 62 - "SessionState"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "MouseTrackingMode"
Cohesion: 0.26
Nodes (8): Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString, TerminalBuffer, TerminalEngine, Sendable

### Community 64 - "AIDrawer"
Cohesion: 0.10
Nodes (17): Channel, ChannelHandlerContext, ChannelInboundHandler, EventLoopGroup, SSHInboundHandler, SSHTransport, Any, AsyncStream (+9 more)

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 66 - "SessionStore"
Cohesion: 0.19
Nodes (7): CGContext, CGRect, ClosedRange, ArraySlice, CGFloat, Int, TerminalCell

### Community 82 - "TerminalSession"
Cohesion: 0.33
Nodes (3): Muxi, ConnectionProfile, XCTest

### Community 84 - "CellPosition"
Cohesion: 0.27
Nodes (6): Comparable, CellPosition, CellRange, Any, Bool, Selector

### Community 85 - "TextAttributesKey"
Cohesion: 0.21
Nodes (6): Hashable, BackgroundFillKey, TerminalColor, UIColor, TextAttributesKey, NSAttributedString

### Community 86 - ".sendMouse"
Cohesion: 0.28
Nodes (4): CGPoint, Set, UIEvent, UITouch

### Community 87 - ".put"
Cohesion: 0.25
Nodes (6): MouseAction, drag, move, press, release, UIKit

### Community 89 - ".init"
Cohesion: 0.27
Nodes (4): IndexSet, NSCoder, UILongPressGestureRecognizer, UIPanGestureRecognizer

### Community 90 - "SessionPreview"
Cohesion: 0.25
Nodes (7): DevelopmentPassword, SessionCard, SessionPreview, AttributedString, CGFloat, PreviewLine, UIColor

### Community 91 - "TerminalFontFace"
Cohesion: 0.25
Nodes (8): Bool, CGFloat, TerminalFontFace, ibmPlexMono, jetBrainsMono, spaceMono, system, UIFont

### Community 92 - "TerminalHostView"
Cohesion: 0.31
Nodes (4): Bool, Context, TerminalHostView, UIViewRepresentable

### Community 94 - "Bool"
Cohesion: 0.33
Nodes (5): MouseTrackingMode, any, drag, normal, off

### Community 95 - "FontSettingsView"
Cohesion: 0.60
Nodes (3): FontSettingsView, AttributedString, UIColor

### Community 96 - ".appendScrollbackRow"
Cohesion: 0.33
Nodes (3): ConnectionProfileMatchTests, ConnectionProfile, XCTestCase

### Community 97 - "AIDrawer"
Cohesion: 0.40
Nodes (4): AIDrawer, Bool, UInt8, Void

## Knowledge Gaps
- **244 isolated node(s):** `PackageDescription`, `full`, `delta`, `full`, `delta` (+239 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **40 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `FakeTransport` to `TerminalView`, `.begin`, `VTParser`, `String`, `SSHTransport.swift`, `State`, `SSHTransport`, `TerminalSession`, `TerminalTheme`, `String`, `.connect`, `MuxiApp`, `TerminalCell`, `TerminalFontFace`, `NIOSSHPublicKey`, `AppTheme`, `FailureView`, `KnownHostStore.swift`, `SessionFailure`, `HomeView`, `ProfileEditorView`, `TerminalScreen.swift`, `AIDrawer`, `SessionStore`, `CellPosition`, `SessionPreview`, `TerminalFontFace`, `FontSettingsView`?**
  _High betweenness centrality (0.267) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `SessionStore`, `VTParser`, `FakeTransport`, `CellPosition`, `TextAttributesKey`, `.sendMouse`, `TerminalFontFace`, `.init`, `TerminalFontFace`, `TerminalHostView`?**
  _High betweenness centrality (0.107) - this node is a cross-community bridge._
- **Why does `TerminalSession` connect `VTParser` to `TerminalView`, `SessionFailure`, `String`, `SSHTransport.swift`, `HomeView`, `TerminalSession`, `FakeTransport`, `AppTheme`, `SessionPreview`, `State`, `TerminalHostView`, `MouseTrackingMode`?**
  _High betweenness centrality (0.088) - this node is a cross-community bridge._
- **Are the 30 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 30 INFERRED edges - model-reasoned connections that need verification._
- **Are the 3 inferred relationships involving `String` (e.g. with `.handle()` and `.drawRow()`) actually correct?**
  _`String` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `TerminalSession` (e.g. with `TerminalWindowSize` and `UUID`) actually correct?**
  _`TerminalSession` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 25 inferred relationships involving `VTParser` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`VTParser` has 25 INFERRED edges - model-reasoned connections that need verification._