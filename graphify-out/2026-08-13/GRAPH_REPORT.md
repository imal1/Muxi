# Graph Report - Muxi  (2026-08-12)

## Corpus Check
- 142 files · ~282,017 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1784 nodes · 3541 edges · 203 communities (74 shown, 129 thin omitted)
- Extraction: 93% EXTRACTED · 7% INFERRED · 0% AMBIGUOUS · INFERRED: 263 edges (avg confidence: 0.79)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `3a0406cc`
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
- TerminalTheme
- Text
- UIColor
- ProfileStoreTests.swift
- MuxiApp
- ProfileStore
- Runbook
- RunbookStore
- SessionStore
- TerminalSession
- TerminalTheme
- Void

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 88 edges
2. `TerminalBuffer` - 77 edges
3. `String` - 56 edges
4. `TerminalSession` - 49 edges
5. `VTParser` - 46 edges
6. `String` - 36 edges
7. `SSHKeyStore` - 35 edges
8. `SFTPClient` - 35 edges
9. `FileTransfer` - 27 edges
10. `SwiftUI` - 24 edges

## Surprising Connections (you probably didn't know these)
- `makeTUIRepaintBytes()` --calls--> `Character`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/DesignIcon.swift
- `parseWorkload()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalCore/TerminalBuffer.swift
- `scrollbackCOWAfterSnapshot()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalCore/TerminalBuffer.swift
- `scrollbackPressure()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalCore/TerminalBuffer.swift
- `snapshotLargeUpdate()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalCore/TerminalBuffer.swift

## Import Cycles
- None detected.

## Communities (203 total, 129 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.13
Nodes (11): UIColor, UInt8, TerminalView, TextAttributesKey, NSAttributedString, Timer, UIKeyboardAppearance, UIKeyInput (+3 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.19
Nodes (10): AsyncStream, SSHTransport, credentialUnsupported, Channel, ConnectionProfile, EventLoopGroup, KnownHostStore, SSHKeyStore (+2 more)

### Community 3 - "Key"
Cohesion: 0.07
Nodes (27): Key, control, deleteForward, down, end, enter, escape, function (+19 more)

### Community 4 - "VTParser"
Cohesion: 0.06
Nodes (37): Date, Error, FakeTransport, Kind, authentication, hostKeyChanged, other, terminalRefused (+29 more)

### Community 5 - "VTParserTests"
Cohesion: 0.08
Nodes (16): LAPolicy, LocalAuthentication, AppLock, Bool, ProfileStore, Bool, ConnectionProfile, IndexSet (+8 more)

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.14
Nodes (20): CaseIterable, Codable, Decoder, Identifiable, AppLanguage, english, Locale, ConnectionProfile (+12 more)

### Community 8 - "support.js"
Cohesion: 0.07
Nodes (52): boot(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory(), createExternalModules() (+44 more)

### Community 9 - "SSHTransport.swift"
Cohesion: 0.19
Nodes (14): FilesStore, FileTransfer, FileListView, FileLocation, FileRow, FilesView, Bool, ProfileStore (+6 more)

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "State"
Cohesion: 0.40
Nodes (4): ConnectingView, TerminalSession, TerminalTheme, Void

### Community 13 - "SSHTransport"
Cohesion: 0.10
Nodes (22): Color, CGPoint, DesignIcon, Element, circle, path, roundedRect, Glyph (+14 more)

### Community 15 - "TerminalTheme"
Cohesion: 0.25
Nodes (3): EnvironmentKey, LanguageMetricsKey, LanguageMetricsTests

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
Cohesion: 0.11
Nodes (21): EdgeInsets, Font, FontSample, FontSettingsView, AttributedString, TerminalTheme, UIColor, SessionCard (+13 more)

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.33
Nodes (5): Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.33
Nodes (5): Comments, Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.33
Nodes (6): ColorScheme, AppTheme, day, night, system, String

### Community 46 - "Muxi"
Cohesion: 0.11
Nodes (16): Input, Latency Budget, Muxi Architecture, Non-Goals, Parser And Buffer, Performance Model, Rendering, Scrollback (+8 more)

### Community 48 - "TerminalCell"
Cohesion: 0.06
Nodes (30): AnyObject, swiftVersionSummary(), String, KnownHost, KnownHostsAuthenticationDelegate, KnownHostStore, EventLoopPromise, Int (+22 more)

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
Cohesion: 0.26
Nodes (3): CryptoKit, Muxi, XCTest

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.22
Nodes (5): Bool, Int, TerminalBuffer, UInt32, UInt8

### Community 55 - "ProfileStore"
Cohesion: 0.07
Nodes (26): CFDictionary, CFTypeRef, Curve25519, Data, EventLoopPromise, PrivateKeyAuthenticationDelegate, SSHKey, SSHKeyStore (+18 more)

### Community 56 - "FailureView"
Cohesion: 0.11
Nodes (7): ArraySlice, IndexSet, Int, PreviewLine, TerminalCell, UnicodeScalar, TerminalSnapshot

### Community 59 - "HomeView"
Cohesion: 0.11
Nodes (31): Double, BlinkingCaret, DesignButtonStyle, DesignCard, DesignChip, DesignHairline, DesignRow, DesignSegmentedControl (+23 more)

### Community 60 - "ProfileEditorView"
Cohesion: 0.25
Nodes (8): Bool, CGFloat, TerminalFontFace, ibmPlexMono, jetBrainsMono, spaceMono, system, UIFont

### Community 61 - "TerminalScreen.swift"
Cohesion: 0.31
Nodes (9): NewSessionPicker, SessionGridView, SessionTile, Bool, ProfileStore, SessionStore, TerminalSession, TerminalTheme (+1 more)

### Community 62 - "SessionState"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "MouseTrackingMode"
Cohesion: 0.05
Nodes (49): Equatable, Hashable, StaticString, TerminalSignposts, Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode (+41 more)

### Community 64 - "AIDrawer"
Cohesion: 0.17
Nodes (15): DesignIcon, AppTab, files, sessions, settings, snippets, DesignTabBar, RootTabView (+7 more)

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 66 - "SessionStore"
Cohesion: 0.22
Nodes (6): Foundation, OpenSSHPrivateKey, NIOCore, NIOPosix, NIOSSH, Security

### Community 82 - "TerminalSession"
Cohesion: 0.16
Nodes (12): KnownHost, LockScreenView, TerminalTheme, Void, KnownHostsView, ProfileStore, TerminalTheme, ScreenHeader (+4 more)

### Community 83 - "PrivateKeyAuthenticationDelegate"
Cohesion: 0.17
Nodes (11): CGContext, CGFloat, CGRect, ClosedRange, Comparable, IndexSet, BackgroundFillKey, CellPosition (+3 more)

### Community 86 - ".sendMouse"
Cohesion: 0.29
Nodes (6): Set, TerminalInputEncoder, UIEvent, UIPress, UIPressesEvent, UITouch

### Community 87 - "CodingKeys"
Cohesion: 0.50
Nodes (3): Icon Composer 用图层（SVG，1024×1024）, 建议图层顺序（自下而上）, 注意

### Community 89 - ".init"
Cohesion: 0.36
Nodes (4): Character, Int, TerminalSnapshot, TerminalBufferTests

### Community 92 - "TerminalHostView"
Cohesion: 0.31
Nodes (4): Bool, Context, TerminalHostView, UIViewRepresentable

### Community 101 - "SSHKey"
Cohesion: 0.25
Nodes (3): chinese, StringCatalogueTests, Any

### Community 102 - "CodingKeys"
Cohesion: 0.13
Nodes (15): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, keyID (+7 more)

### Community 103 - "TerminalSnapshot"
Cohesion: 0.24
Nodes (4): CGPoint, NSCoder, UILongPressGestureRecognizer, UIPanGestureRecognizer

### Community 105 - "Identifiable"
Cohesion: 0.20
Nodes (5): ArraySlice, Character, TerminalCell, TerminalSnapshot, UnicodeScalar

### Community 106 - "Runbook"
Cohesion: 0.20
Nodes (8): Runbook, RunbookStore, Bool, String, RunbookStoreTests, String, UserDefaults, UserDefaults

### Community 107 - "TerminalFontFace"
Cohesion: 0.29
Nodes (7): ChannelInboundHandler, CollectedOutput, SSHInboundHandler, Bool, String, UInt8, NIOAny

### Community 108 - "main.swift"
Cohesion: 0.30
Nodes (18): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+10 more)

### Community 109 - "VTParserTests"
Cohesion: 0.16
Nodes (7): MouseTrackingMode, TerminalBuffer, VTParser, TerminalCellTests, Int, TerminalSnapshot, VTParserTests

### Community 113 - "SwiftUI"
Cohesion: 0.13
Nodes (9): AIDrawer, Bool, TerminalTheme, UInt8, Void, SettingsDefault, SettingsKey, View (+1 more)

### Community 114 - "AppTheme"
Cohesion: 0.27
Nodes (7): SFTPConnection, Channel, ConnectionProfile, EventLoopGroup, KnownHostStore, SSHKeyStore, UInt8

### Community 115 - "SessionPreview"
Cohesion: 0.10
Nodes (18): ButtonStyle, AppButtonStyle, DevelopmentPassword, HomeView, SessionPreview, AttributedString, Binding, Bool (+10 more)

### Community 116 - "TerminalCellTests"
Cohesion: 0.50
Nodes (3): RootView, TerminalTheme, RunbookStore

### Community 119 - "ConnectingView"
Cohesion: 0.46
Nodes (5): CGFloat, UIColor, TerminalTheme, ThemeShadow, UInt32

### Community 126 - ".run"
Cohesion: 0.26
Nodes (8): RunbookEditorView, SnippetsView, ProfileStore, Runbook, SessionStore, TerminalSession, TerminalTheme, Void

### Community 127 - ".keyRow"
Cohesion: 0.46
Nodes (4): ChannelHandlerContext, Error, Void, TransportErrorHandler

### Community 137 - "AppLock"
Cohesion: 0.06
Nodes (54): CheckedContinuation, LocalizedError, SFTPAttributes, SFTPClient, SFTPEntry, SFTPError, disconnected, malformedPacket (+46 more)

### Community 138 - "UnconfirmedRenderingTests"
Cohesion: 0.22
Nodes (8): Bool, Int, TerminalSnapshot, UIColor, UInt8, UnconfirmedRenderingTests, StaticString, UInt

### Community 139 - "Equatable"
Cohesion: 0.19
Nodes (7): CGFloat, StaticString, UIColor, UInt, UInt32, TerminalThemeTests, TerminalColor

### Community 143 - ".begin"
Cohesion: 0.29
Nodes (7): State, csi, escape, escapeIntermediate, ground, osc, oscEscape

### Community 144 - "ScreenHeader"
Cohesion: 0.50
Nodes (3): CellSnapshotMode, ScrollbackSnapshotMode, TerminalSnapshot

### Community 145 - "ProfileEditorView"
Cohesion: 0.29
Nodes (7): EnvironmentPair, ProfileEditorView, Binding, Bool, TerminalTheme, Void, UIKeyboardType

### Community 151 - "UInt8"
Cohesion: 0.14
Nodes (17): KeyButtonStyle, KeyToolbar, Page, modifiers, navigation, snippets, tmux, Binding (+9 more)

### Community 152 - "Content"
Cohesion: 0.10
Nodes (22): Action, dismiss, editProfile, retry, FailureView, TerminalTheme, Void, Observing (+14 more)

### Community 154 - "KnownHostStore"
Cohesion: 0.10
Nodes (21): FileHandle, KnownHostStore, FilesStore, FileTransfer, State, finished, interrupted, running (+13 more)

### Community 157 - "FailureView"
Cohesion: 0.29
Nodes (7): SSHTransportError, execRefused, hostKeyChanged, keyMissing, notConnected, pseudoTerminalRefused, shellRefused

### Community 175 - "TerminalSession"
Cohesion: 0.40
Nodes (3): Int, SSHTransportResolutionTests, SocketAddress

### Community 191 - "TerminalTheme"
Cohesion: 0.33
Nodes (6): SSHKeyStoreError, encrypted, missing, presenceRefused, unreadable, unsupportedType

### Community 195 - "MuxiApp"
Cohesion: 0.50
Nodes (3): App, MuxiApp, Scene

## Knowledge Gaps
- **311 isolated node(s):** `Comments`, `retry`, `editProfile`, `modifiers`, `navigation` (+306 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **129 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `TerminalCell` to `TerminalView`, `Key`, `VTParserTests`, `main.swift`, `VTParserTests`, `PrivateKeyAuthenticationDelegate`, `CellPosition`, `FailureView`, `.init`, `ProfileEditorView`, `MouseTrackingMode`?**
  _High betweenness centrality (0.074) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `TerminalSnapshot`, `Identifiable`, `UnconfirmedRenderingTests`, `TerminalCell`, `PrivateKeyAuthenticationDelegate`, `CellPosition`, `.sendMouse`, `HomeView`, `TerminalHostView`, `.run`, `MouseTrackingMode`?**
  _High betweenness centrality (0.071) - this node is a cross-community bridge._
- **Why does `String` connect `TerminalSession` to `VTParserTests`, `CodingKeys`, `String`, `SSHKey`, `SSHTransport.swift`, `HomeView`, `State`, `ProfileEditorView`, `SessionPreview`, `TerminalCellFlags`, `ProfileStore`, `UInt8`, `State`, `TerminalTheme`?**
  _High betweenness centrality (0.063) - this node is a cross-community bridge._
- **Are the 30 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 30 INFERRED edges - model-reasoned connections that need verification._
- **What connects `Comments`, `retry`, `editProfile` to the rest of the system?**
  _311 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `TerminalView` be split into smaller, more focused modules?**
  _Cohesion score 0.12535612535612536 - nodes in this community are weakly interconnected._
- **Should `TerminalBuffer` be split into smaller, more focused modules?**
  _Cohesion score 0.06060606060606061 - nodes in this community are weakly interconnected._