# Graph Report - Muxi  (2026-08-24)

## Corpus Check
- 146 files · ~206,534 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1790 nodes · 3599 edges · 229 communities (69 shown, 160 thin omitted)
- Extraction: 91% EXTRACTED · 9% INFERRED · 0% AMBIGUOUS · INFERRED: 330 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `b017592a`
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
- ios-frame.jsx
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
- SSHKey
- CodingKeys
- TerminalSnapshot
- ProfileStore
- Identifiable
- Runbook
- TerminalFontFace
- main.swift
- VTParserTests
- .put
- DesignButtonStyle
- HomeView
- SwiftUI
- AppTheme
- SessionPreview
- TerminalCellTests
- AIDrawer
- FontSettingsView
- ConnectingView
- TerminalSnapshot
- .resolve
- LatencyBars
- Date
- Double
- TimeInterval
- .run
- .keyRow
- Any
- ArraySlice
- CGFloat
- CGRect
- IndexSet
- TerminalCell
- TimeInterval
- UIPress
- Void
- AppLock
- UnconfirmedRenderingTests
- Equatable
- TerminalCell
- PreviewRun
- FailureView
- .begin
- ScreenHeader
- ProfileEditorView
- AIDrawer
- TerminalCellFlags
- CGFloat
- Configuration
- UIColor
- UInt8
- Content
- EventLoopGroup
- KnownHostStore
- Any
- NIOSSHClientUserAuthenticationDelegate
- FailureView
- .put
- CellSnapshotMode
- SessionStoreTests
- ProfileStoreTests.swift
- MuxiApp
- Duration
- PreviewLine
- TerminalSnapshot
- String
- UInt32
- UInt64
- UInt8
- Never
- Task
- Task
- StaticString
- UInt
- TerminalSession
- UInt8
- ProfileStore
- Any
- Bool
- SSHKey
- String
- String
- ConnectionProfile
- ConnectionProfile
- ConnectionProfile
- String
- String
- String
- String
- ProfileStore
- Runbook
- SessionStore
- TerminalSession
- ProfileStoreTests.swift
- TerminalSession
- ProfileStore
- Runbook
- RunbookStore
- SessionStore
- TerminalSession
- TerminalTheme
- Void
- SSHKeyStore
- Never
- PreviewLine
- Runbook
- RunbookStore
- SessionFailure
- SessionStore
- SFTPConnection
- SFTPEntry
- SSHKeyStore
- StaticString
- Task
- TerminalSession
- TerminalSnapshot
- TerminalTheme
- TerminalView
- Text
- TimeInterval
- TransportEvent
- UIColor
- UInt
- UInt32
- URL
- UserDefaults
- UUID
- Void

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 92 edges
2. `TerminalBuffer` - 77 edges
3. `TerminalSession` - 70 edges
4. `TerminalTheme` - 57 edges
5. `VTParser` - 46 edges
6. `SSHKeyStore` - 43 edges
7. `SFTPClient` - 35 edges
8. `String` - 30 edges
9. `Runbook` - 29 edges
10. `FileTransfer` - 28 edges

## Surprising Connections (you probably didn't know these)
- `makeTUIRepaintBytes()` --calls--> `Character`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/DesignIcon.swift
- `swiftVersionSummary()` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift
- `parseWorkload()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalCore/TerminalBuffer.swift
- `scrollbackCOWAfterSnapshot()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalCore/TerminalBuffer.swift
- `scrollbackPressure()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalCore/TerminalBuffer.swift

## Import Cycles
- None detected.

## Communities (229 total, 160 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.11
Nodes (13): String, TimeInterval, UIColor, UInt8, Void, TerminalView, NSAttributedString, Timer (+5 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.19
Nodes (11): AsyncStream, SSHTransport, credentialUnsupported, Any, Channel, ConnectionProfile, EventLoopGroup, KnownHostStore (+3 more)

### Community 3 - "Key"
Cohesion: 0.07
Nodes (27): Key, control, deleteForward, down, end, enter, escape, function (+19 more)

### Community 4 - "VTParser"
Cohesion: 0.22
Nodes (8): FakeTransport, Bool, Duration, StaticString, String, TimeInterval, UInt, TerminalSessionTests

### Community 5 - "VTParserTests"
Cohesion: 0.11
Nodes (14): LAPolicy, LocalAuthentication, AppLock, LockScreenView, Bool, String, Void, ProfileStore (+6 more)

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.21
Nodes (14): CaseIterable, Decoder, ConnectionProfile, CredentialKind, agent, password, privateKey, Bool (+6 more)

### Community 8 - "support.js"
Cohesion: 0.07
Nodes (52): boot(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory(), createExternalModules() (+44 more)

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "State"
Cohesion: 0.09
Nodes (16): App, ConnectingView, String, Void, FontSample, FontSettingsView, AttributedString, String (+8 more)

### Community 13 - "SSHTransport"
Cohesion: 0.08
Nodes (25): CGPoint, Character, Element, circle, path, roundedRect, Glyph, files (+17 more)

### Community 15 - "TerminalTheme"
Cohesion: 0.19
Nodes (10): Hashable, UInt8, TerminalCellFlags, TerminalColor, ansi, defaultBackground, defaultForeground, TextAttributesKey (+2 more)

### Community 19 - "Memory Maintenance"
Cohesion: 0.33
Nodes (5): Add/update threshold, Discovery Model, Maintenance Actions, Memory Maintenance, Style

### Community 20 - "CODING AGENTS: READ THIS FIRST"
Cohesion: 0.40
Nodes (4): About the design files, Bundle contents, CODING AGENTS: READ THIS FIRST, What you should do — IMPORTANT

### Community 22 - "CLAUDE.md"
Cohesion: 0.33
Nodes (5): Agent skills, Domain docs, graphify, Issue tracker, Triage labels

### Community 27 - "State"
Cohesion: 0.15
Nodes (18): Color, EdgeInsets, Font, Configuration, Binding, LocalizedStringKey, SettingsView, Binding (+10 more)

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.33
Nodes (5): Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.33
Nodes (5): Comments, Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.36
Nodes (6): CollectedOutput, SSHInboundHandler, Bool, String, UInt8, Void

### Community 46 - "Muxi"
Cohesion: 0.11
Nodes (16): Input, Latency Budget, Muxi Architecture, Non-Goals, Parser And Buffer, Performance Model, Rendering, Scrollback (+8 more)

### Community 48 - "TerminalCell"
Cohesion: 0.07
Nodes (29): AnyObject, String, KnownHost, KnownHostsAuthenticationDelegate, KnownHostStore, EventLoopPromise, Int, NIOSSHPublicKey (+21 more)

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
Cohesion: 0.25
Nodes (7): M1 — Foundations, M2 — The three capabilities, M3 — What depends on the rest, Out of scope, Problem Statement, Solution, The second interface pass: language, navigation, and the three things a terminal cannot do

### Community 53 - "SSHKey"
Cohesion: 0.05
Nodes (20): CryptoKit, EnvironmentKey, Muxi, chinese, LanguageMetricsKey, LanguageMetricsTests, ConnectionProfileMatchTests, ConnectionProfile (+12 more)

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.28
Nodes (6): Bool, Int, TerminalBuffer, UInt32, UInt8, VTParser

### Community 55 - "ProfileStore"
Cohesion: 0.05
Nodes (42): CFDictionary, CFTypeRef, Codable, Data, EventLoopPromise, LocalizedError, OpenSSHPrivateKey, PrivateKeyAuthenticationDelegate (+34 more)

### Community 56 - "FailureView"
Cohesion: 0.11
Nodes (7): ArraySlice, IndexSet, Int, PreviewLine, TerminalCell, UnicodeScalar, TerminalSnapshot

### Community 57 - "HomeView"
Cohesion: 0.31
Nodes (5): ChannelHandlerContext, ChannelInboundHandler, Error, TransportErrorHandler, NIOAny

### Community 58 - "SessionFailure"
Cohesion: 0.13
Nodes (15): Kind, authentication, hostKeyChanged, other, terminalRefused, SessionFailure, SessionState, connected (+7 more)

### Community 59 - "HomeView"
Cohesion: 0.11
Nodes (30): BlinkingCaret, DesignButtonStyle, DesignChip, DesignHairline, DesignRow, DesignSegmentedControl, EnvironmentValues, Kind (+22 more)

### Community 60 - "ProfileEditorView"
Cohesion: 0.22
Nodes (8): Bool, CGFloat, TerminalFontFace, ibmPlexMono, jetBrainsMono, spaceMono, system, UIFont

### Community 62 - "SessionState"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "MouseTrackingMode"
Cohesion: 0.06
Nodes (36): Equatable, StaticString, TerminalSignposts, Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString (+28 more)

### Community 64 - "AIDrawer"
Cohesion: 0.19
Nodes (12): AppTab, files, sessions, settings, snippets, DesignTabBar, RootTabView, SettingsRoute (+4 more)

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 66 - "SessionStore"
Cohesion: 0.27
Nodes (4): Foundation, NIOCore, NIOPosix, NIOSSH

### Community 82 - "TerminalSession"
Cohesion: 0.29
Nodes (5): ScreenHeader, Locale, String, Void, Trailing

### Community 83 - "PrivateKeyAuthenticationDelegate"
Cohesion: 0.16
Nodes (11): ArraySlice, CGContext, ClosedRange, Comparable, BackgroundFillKey, CellPosition, CellRange, Bool (+3 more)

### Community 86 - ".sendMouse"
Cohesion: 0.29
Nodes (6): Set, TerminalInputEncoder, UIEvent, UIPress, UIPressesEvent, UITouch

### Community 87 - "CodingKeys"
Cohesion: 0.50
Nodes (3): Icon Composer 用图层（SVG，1024×1024）, 建议图层顺序（自下而上）, 注意

### Community 89 - ".init"
Cohesion: 0.29
Nodes (6): CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full

### Community 92 - "TerminalHostView"
Cohesion: 0.31
Nodes (4): Bool, Context, TerminalHostView, UIViewRepresentable

### Community 101 - "SSHKey"
Cohesion: 0.29
Nodes (6): Identifiable, AppLanguage, english, SettingsDefault, SettingsKey, Locale

### Community 102 - "CodingKeys"
Cohesion: 0.13
Nodes (15): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, keyID (+7 more)

### Community 103 - "TerminalSnapshot"
Cohesion: 0.18
Nodes (6): IndexSet, Any, NSCoder, Selector, UILongPressGestureRecognizer, UIPanGestureRecognizer

### Community 105 - "Identifiable"
Cohesion: 0.26
Nodes (3): TerminalCell, TerminalSnapshot, UnicodeScalar

### Community 106 - "Runbook"
Cohesion: 0.13
Nodes (13): RunbookEditorView, SnippetsView, ProfileStore, String, Void, Runbook, RunbookStore, Bool (+5 more)

### Community 107 - "TerminalFontFace"
Cohesion: 0.29
Nodes (7): SSHTransportError, execRefused, hostKeyChanged, keyMissing, notConnected, pseudoTerminalRefused, shellRefused

### Community 108 - "main.swift"
Cohesion: 0.28
Nodes (19): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+11 more)

### Community 109 - "VTParserTests"
Cohesion: 0.11
Nodes (6): MouseTrackingMode, Bool, TerminalBuffer, Int, TerminalSnapshot, VTParserTests

### Community 113 - "SwiftUI"
Cohesion: 0.33
Nodes (4): AIDrawer, Bool, UInt8, Void

### Community 115 - "SessionPreview"
Cohesion: 0.33
Nodes (5): HomeView, Binding, Bool, ConnectionProfile, ProfileStore

### Community 119 - "ConnectingView"
Cohesion: 0.11
Nodes (19): ColorScheme, ProfileRow, ConnectionProfile, NewSessionPicker, SessionGridView, SessionTile, Bool, ConnectionProfile (+11 more)

### Community 121 - ".resolve"
Cohesion: 0.22
Nodes (6): Error, URL, Int, SSHTransportResolutionTests, Result, SocketAddress

### Community 122 - "LatencyBars"
Cohesion: 0.22
Nodes (7): DevelopmentPassword, SessionCard, SessionPreview, AttributedString, CGFloat, String, UIColor

### Community 137 - "AppLock"
Cohesion: 0.06
Nodes (50): CheckedContinuation, SFTPAttributes, SFTPClient, SFTPError, disconnected, malformedPacket, status, subsystemRefused (+42 more)

### Community 138 - "UnconfirmedRenderingTests"
Cohesion: 0.22
Nodes (8): Bool, Int, StaticString, TerminalSnapshot, UIColor, UInt, UInt8, UnconfirmedRenderingTests

### Community 143 - ".begin"
Cohesion: 0.29
Nodes (7): State, csi, escape, escapeIntermediate, ground, osc, oscEscape

### Community 144 - "ScreenHeader"
Cohesion: 0.50
Nodes (3): CellSnapshotMode, ScrollbackSnapshotMode, TerminalSnapshot

### Community 151 - "UInt8"
Cohesion: 0.17
Nodes (15): ButtonStyle, KeyButtonStyle, KeyToolbar, Page, modifiers, navigation, snippets, tmux (+7 more)

### Community 152 - "Content"
Cohesion: 0.15
Nodes (12): dismiss, Observing, RunbookBar, Binding, Bool, ConnectionProfile, Content, Int (+4 more)

### Community 154 - "KnownHostStore"
Cohesion: 0.06
Nodes (39): FileHandle, FileListView, FileLocation, FileRow, FilesView, Bool, ConnectionProfile, ProfileStore (+31 more)

### Community 159 - "CellSnapshotMode"
Cohesion: 0.33
Nodes (6): Action, editProfile, retry, FailureView, ConnectionProfile, Void

### Community 162 - "MuxiApp"
Cohesion: 0.11
Nodes (15): ConnectionProfile, Date, Double, Duration, Int, Never, Task, TerminalTransport (+7 more)

### Community 182 - "String"
Cohesion: 0.47
Nodes (4): KnownHost, KnownHostsView, ProfileStore, String

### Community 183 - "ConnectionProfile"
Cohesion: 0.43
Nodes (6): EnvironmentPair, ProfileEditorView, Bool, ConnectionProfile, String, Void

## Knowledge Gaps
- **311 isolated node(s):** `Comments`, `Comments`, `Comments`, `Comments`, `Comments` (+306 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **160 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TerminalView` connect `TerminalView` to `MuxiApp`, `TerminalSnapshot`, `Identifiable`, `UnconfirmedRenderingTests`, `TerminalTheme`, `PrivateKeyAuthenticationDelegate`, `.sendMouse`, `TerminalHostView`?**
  _High betweenness centrality (0.077) - this node is a cross-community bridge._
- **Why does `TerminalTheme` connect `ConnectingView` to `VTParserTests`, `State`, `UInt8`, `Content`, `KnownHostStore`, `State`, `CellSnapshotMode`, `SSHKey`, `String`, `ConnectionProfile`, `HomeView`, `MouseTrackingMode`, `AIDrawer`, `TerminalSession`, `PrivateKeyAuthenticationDelegate`, `Runbook`, `SwiftUI`, `SessionPreview`, `LatencyBars`?**
  _High betweenness centrality (0.076) - this node is a cross-community bridge._
- **Why does `TerminalSession` connect `MuxiApp` to `TerminalView`, `SessionFailure`, `SSHKey`, `VTParser`, `VTParserTests`, `Runbook`, `UnconfirmedRenderingTests`, `State`, `HomeView`, `ios-frame.jsx`, `SessionPreview`, `ConnectingView`, `Content`, `LatencyBars`, `TerminalHostView`, `MouseTrackingMode`?**
  _High betweenness centrality (0.070) - this node is a cross-community bridge._
- **Are the 30 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 30 INFERRED edges - model-reasoned connections that need verification._
- **Are the 3 inferred relationships involving `TerminalSession` (e.g. with `TerminalWindowSize` and `.makeStore()`) actually correct?**
  _`TerminalSession` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `TerminalTheme` (e.g. with `.draw()` and `.drawCursor()`) actually correct?**
  _`TerminalTheme` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `Comments`, `Comments`, `Comments` to the rest of the system?**
  _311 weakly-connected nodes found - possible documentation gaps or missing edges._