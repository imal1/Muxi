# Graph Report - Muxi  (2026-08-11)

## Corpus Check
- 109 files · ~166,417 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1265 nodes · 2611 edges · 106 communities (66 shown, 40 thin omitted)
- Extraction: 91% EXTRACTED · 9% INFERRED · 0% AMBIGUOUS · INFERRED: 224 edges (avg confidence: 0.79)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `d0dc21fa`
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
- SSHKey
- NIOSSHPublicKey
- ProfileStore
- FailureView
- HomeView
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
- PrivateKeyAuthenticationDelegate
- CellPosition
- TextAttributesKey
- .sendMouse
- CodingKeys
- .begin
- .init
- Equatable
- TerminalFontFace
- TerminalHostView
- .put
- TerminalCell
- FontSettingsView
- LatencyBars
- AIDrawer
- AppTheme
- XCTestCase
- TerminalCellTests
- TerminalCellFlags
- .run
- .takeDirtySnapshot
- CellSnapshotMode
- ScrollbackSnapshotMode

## God Nodes (most connected - your core abstractions)
1. `String` - 95 edges
2. `TerminalView` - 91 edges
3. `TerminalBuffer` - 77 edges
4. `TerminalSession` - 62 edges
5. `VTParser` - 46 edges
6. `TerminalTheme` - 46 edges
7. `FakeTransport` - 32 edges
8. `ProfileStore` - 25 edges
9. `SSHKeyStore` - 22 edges
10. `SwiftUI` - 20 edges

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

## Communities (106 total, 40 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.12
Nodes (11): TerminalSnapshot, TimeInterval, UInt8, Void, TerminalView, Timer, UIKeyboardAppearance, UIKeyInput (+3 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.23
Nodes (8): Channel, EventLoopGroup, SSHTransport, credentialUnsupported, Any, AsyncStream, ConnectionProfile, NIOSSHClientUserAuthenticationDelegate

### Community 3 - "Key"
Cohesion: 0.07
Nodes (27): Key, control, deleteForward, down, end, enter, escape, function (+19 more)

### Community 4 - "VTParser"
Cohesion: 0.05
Nodes (46): AnyObject, Observing, Binding, Bool, ConnectionProfile, Content, Void, TerminalScreen (+38 more)

### Community 5 - "VTParserTests"
Cohesion: 0.13
Nodes (12): SessionPreview, AttributedString, CGFloat, PreviewLine, UIColor, TerminalColor, CGFloat, StaticString (+4 more)

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.15
Nodes (19): CaseIterable, Codable, Decoder, Identifiable, Page, modifiers, navigation, tmux (+11 more)

### Community 8 - "support.js"
Cohesion: 0.07
Nodes (52): boot(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory(), createExternalModules() (+44 more)

### Community 9 - "SSHTransport.swift"
Cohesion: 0.18
Nodes (4): SSHKeyStore, ProfileStoreTests, SSHKeyStoreTests, UserDefaults

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "State"
Cohesion: 0.14
Nodes (11): ButtonStyle, AppButtonStyle, DevelopmentPassword, SessionCard, Configuration, DesignButtonStyle, Kind, primary (+3 more)

### Community 13 - "SSHTransport"
Cohesion: 0.09
Nodes (21): CGPoint, Character, DesignIcon, Element, circle, path, Glyph, keys (+13 more)

### Community 14 - "TerminalSession"
Cohesion: 0.08
Nodes (16): App, AIDrawer, Bool, UInt8, Void, ConnectingView, Void, MuxiApp (+8 more)

### Community 15 - "TerminalTheme"
Cohesion: 0.16
Nodes (12): KnownHost, KnownHostsAuthenticationDelegate, KnownHostStore, EventLoopPromise, Int, NIOSSHPublicKey, UserDefaults, Void (+4 more)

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
Cohesion: 0.21
Nodes (6): CryptoKit, Foundation, NIOCore, NIOPosix, NIOSSH, Security

### Community 27 - "State"
Cohesion: 0.33
Nodes (6): NewSessionPicker, SessionGridView, SessionTile, Bool, ConnectionProfile, Void

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.33
Nodes (5): Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.33
Nodes (5): Comments, Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.18
Nodes (11): LocalizedError, SSHKeyStoreError, keychain, SSHTransportError, execRefused, hostKeyChanged, keyMissing, notConnected (+3 more)

### Community 46 - "Muxi"
Cohesion: 0.11
Nodes (16): Input, Latency Budget, Muxi Architecture, Non-Goals, Parser And Buffer, Performance Model, Rendering, Scrollback (+8 more)

### Community 47 - "MuxiApp"
Cohesion: 0.33
Nodes (3): Int, SSHTransportResolutionTests, SocketAddress

### Community 48 - "TerminalCell"
Cohesion: 0.25
Nodes (8): KeyButtonStyle, KeyToolbar, Binding, Bool, CGFloat, UIColor, UInt8, Void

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
Cohesion: 0.28
Nodes (19): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+11 more)

### Community 53 - "SSHKey"
Cohesion: 0.18
Nodes (7): Curve25519, Data, KnownHostsView, String, SSHKey, Date, UUID

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.28
Nodes (6): Bool, Int, TerminalBuffer, UInt32, UInt8, VTParser

### Community 55 - "ProfileStore"
Cohesion: 0.17
Nodes (10): HomeView, Binding, Bool, ConnectionProfile, ProfileStore, Bool, ConnectionProfile, IndexSet (+2 more)

### Community 56 - "FailureView"
Cohesion: 0.14
Nodes (5): IndexSet, Int, PreviewLine, TerminalCell, TerminalSnapshot

### Community 57 - "HomeView"
Cohesion: 0.11
Nodes (6): MouseTrackingMode, Bool, TerminalBuffer, Int, TerminalSnapshot, VTParserTests

### Community 58 - "SessionFailure"
Cohesion: 0.14
Nodes (14): Kind, authentication, hostKeyChanged, other, terminalRefused, SessionFailure, SessionState, connected (+6 more)

### Community 59 - "HomeView"
Cohesion: 0.14
Nodes (22): BlinkingCaret, DesignChip, DesignHairline, DesignSegmentedControl, ScreenHeader, SectionHeader, Style, bordered (+14 more)

### Community 60 - "ProfileEditorView"
Cohesion: 0.10
Nodes (19): Action, dismiss, editProfile, retry, FailureView, ConnectionProfile, Void, EnvironmentPair (+11 more)

### Community 61 - "TerminalScreen.swift"
Cohesion: 0.19
Nodes (10): Color, Font, Void, Binding, Binding, Bool, Design, DesignRow (+2 more)

### Community 62 - "SessionState"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "MouseTrackingMode"
Cohesion: 0.23
Nodes (9): Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString, TerminalBuffer, UInt8, TerminalEngine (+1 more)

### Community 64 - "AIDrawer"
Cohesion: 0.27
Nodes (7): ChannelHandlerContext, ChannelInboundHandler, SSHInboundHandler, Error, Void, TransportErrorHandler, NIOAny

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 66 - "SessionStore"
Cohesion: 0.18
Nodes (7): CGContext, ClosedRange, ArraySlice, CGFloat, CGRect, Int, TerminalCell

### Community 82 - "TerminalSession"
Cohesion: 0.33
Nodes (3): Muxi, ConnectionProfile, XCTest

### Community 83 - "PrivateKeyAuthenticationDelegate"
Cohesion: 0.29
Nodes (6): PrivateKeyAuthenticationDelegate, EventLoopPromise, NIOSSHAvailableUserAuthenticationMethods, NIOSSHClientUserAuthenticationDelegate, NIOSSHPrivateKey, NIOSSHUserAuthenticationOffer

### Community 84 - "CellPosition"
Cohesion: 0.20
Nodes (7): Comparable, CellPosition, CellRange, Any, Bool, IndexSet, Selector

### Community 85 - "TextAttributesKey"
Cohesion: 0.22
Nodes (5): BackgroundFillKey, TerminalColor, UIColor, TextAttributesKey, NSAttributedString

### Community 86 - ".sendMouse"
Cohesion: 0.54
Nodes (3): Set, UIEvent, UITouch

### Community 87 - "CodingKeys"
Cohesion: 0.13
Nodes (15): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, keyID (+7 more)

### Community 88 - ".begin"
Cohesion: 0.23
Nodes (6): StaticString, TerminalSignposts, UIPress, os, OSSignpostID, UIPressesEvent

### Community 89 - ".init"
Cohesion: 0.38
Nodes (3): NSCoder, UILongPressGestureRecognizer, UIPanGestureRecognizer

### Community 90 - "Equatable"
Cohesion: 0.27
Nodes (8): Equatable, Int, PreviewLine, PreviewRun, TerminalColor, ansi, defaultBackground, defaultForeground

### Community 91 - "TerminalFontFace"
Cohesion: 0.22
Nodes (8): Bool, CGFloat, TerminalFontFace, ibmPlexMono, jetBrainsMono, spaceMono, system, UIFont

### Community 92 - "TerminalHostView"
Cohesion: 0.31
Nodes (4): Bool, Context, TerminalHostView, UIViewRepresentable

### Community 94 - "TerminalCell"
Cohesion: 0.29
Nodes (6): Bool, TerminalColor, UInt32, UnicodeScalar, TerminalCellFlags, TerminalCell

### Community 95 - "FontSettingsView"
Cohesion: 0.16
Nodes (12): EdgeInsets, FontSample, FontSettingsView, AttributedString, UIColor, Configuration, SettingsView, Content (+4 more)

### Community 96 - "LatencyBars"
Cohesion: 0.48
Nodes (3): LatencyBars, Date, Double

### Community 97 - "AIDrawer"
Cohesion: 0.33
Nodes (5): MouseTrackingMode, any, drag, normal, off

### Community 98 - "AppTheme"
Cohesion: 0.40
Nodes (5): ColorScheme, AppTheme, day, night, system

### Community 99 - "XCTestCase"
Cohesion: 0.33
Nodes (3): ConnectionProfileMatchTests, ConnectionProfile, XCTestCase

### Community 101 - "TerminalCellFlags"
Cohesion: 0.50
Nodes (4): Hashable, UInt8, OptionSet, TerminalCellFlags

### Community 103 - ".takeDirtySnapshot"
Cohesion: 0.50
Nodes (3): CellSnapshotMode, ScrollbackSnapshotMode, TerminalSnapshot

### Community 104 - "CellSnapshotMode"
Cohesion: 0.67
Nodes (3): CellSnapshotMode, delta, full

### Community 105 - "ScrollbackSnapshotMode"
Cohesion: 0.67
Nodes (3): ScrollbackSnapshotMode, delta, full

## Knowledge Gaps
- **253 isolated node(s):** `PackageDescription`, `full`, `delta`, `full`, `delta` (+248 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **40 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `SSHKey` to `TerminalView`, `Key`, `VTParser`, `String`, `SSHTransport.swift`, `State`, `SSHTransport`, `TerminalSession`, `TerminalTheme`, `.connect`, `MuxiApp`, `TerminalCell`, `TerminalFontFace`, `ProfileStore`, `FailureView`, `HomeView`, `SessionFailure`, `HomeView`, `ProfileEditorView`, `TerminalScreen.swift`, `SessionStore`, `PrivateKeyAuthenticationDelegate`, `CellPosition`, `CodingKeys`, `.begin`, `Equatable`, `TerminalFontFace`, `FontSettingsView`, `AppTheme`, `.run`?**
  _High betweenness centrality (0.290) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `SessionStore`, `VTParser`, `CellPosition`, `SSHKey`, `TextAttributesKey`, `.sendMouse`, `.begin`, `.init`, `TerminalFontFace`, `TerminalHostView`?**
  _High betweenness centrality (0.080) - this node is a cross-community bridge._
- **Why does `TerminalTheme` connect `HomeView` to `LatencyBars`, `AppTheme`, `SessionStore`, `VTParser`, `VTParserTests`, `State`, `TerminalSession`, `TerminalCell`, `SSHKey`, `ProfileStore`, `Equatable`, `State`, `ProfileEditorView`, `TerminalScreen.swift`, `FontSettingsView`?**
  _High betweenness centrality (0.076) - this node is a cross-community bridge._
- **Are the 4 inferred relationships involving `String` (e.g. with `.handle()` and `.number()`) actually correct?**
  _`String` has 4 INFERRED edges - model-reasoned connections that need verification._
- **Are the 30 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 30 INFERRED edges - model-reasoned connections that need verification._
- **Are the 25 inferred relationships involving `VTParser` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`VTParser` has 25 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `full`, `delta` to the rest of the system?**
  _253 weakly-connected nodes found - possible documentation gaps or missing edges._