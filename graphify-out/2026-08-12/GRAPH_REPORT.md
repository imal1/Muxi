# Graph Report - Muxi  (2026-08-12)

## Corpus Check
- 142 files · ~281,974 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1782 nodes · 3552 edges · 194 communities (72 shown, 122 thin omitted)
- Extraction: 92% EXTRACTED · 8% INFERRED · 0% AMBIGUOUS · INFERRED: 271 edges (avg confidence: 0.79)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `cdfb1529`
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

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 88 edges
2. `TerminalBuffer` - 77 edges
3. `String` - 57 edges
4. `TerminalSession` - 49 edges
5. `VTParser` - 46 edges
6. `String` - 36 edges
7. `SSHKeyStore` - 35 edges
8. `SFTPClient` - 35 edges
9. `FileTransfer` - 27 edges
10. `SwiftUI` - 24 edges

## Surprising Connections (you probably didn't know these)
- `swiftVersionSummary()` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift
- `makeTUIRepaintBytes()` --calls--> `Character`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/DesignIcon.swift
- `parseWorkload()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalCore/TerminalBuffer.swift
- `scrollbackCOWAfterSnapshot()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalCore/TerminalBuffer.swift
- `scrollbackPressure()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalCore/TerminalBuffer.swift

## Import Cycles
- None detected.

## Communities (194 total, 122 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.12
Nodes (12): UIColor, UInt8, TerminalView, NSAttributedString, TimeInterval, Timer, UIKeyboardAppearance, UIKeyInput (+4 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.08
Nodes (31): AsyncStream, ChannelHandlerContext, ChannelInboundHandler, Int, CollectedOutput, SSHInboundHandler, SSHTransport, SSHTransportError (+23 more)

### Community 3 - "Key"
Cohesion: 0.07
Nodes (27): Key, control, deleteForward, down, end, enter, escape, function (+19 more)

### Community 4 - "VTParser"
Cohesion: 0.06
Nodes (37): Date, Error, FakeTransport, Kind, authentication, hostKeyChanged, other, terminalRefused (+29 more)

### Community 5 - "VTParserTests"
Cohesion: 0.05
Nodes (26): CryptoKit, Foundation, Muxi, SessionStore, ConnectionProfile, TerminalSession, State, csi (+18 more)

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.17
Nodes (15): Codable, Decoder, ConnectionProfile, CredentialKind, agent, password, privateKey, Bool (+7 more)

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
Cohesion: 0.12
Nodes (11): LocalAuthentication, LockScreenView, TerminalTheme, Void, ConnectingView, TerminalSession, TerminalTheme, Void (+3 more)

### Community 13 - "SSHTransport"
Cohesion: 0.08
Nodes (26): Color, CGPoint, Character, DesignIcon, Element, circle, path, roundedRect (+18 more)

### Community 15 - "TerminalTheme"
Cohesion: 0.15
Nodes (6): EnvironmentKey, LanguageMetricsKey, LanguageMetricsTests, ConnectionProfileMatchTests, ConnectionProfile, XCTestCase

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
Nodes (14): Font, SessionCard, LocalizedStringKey, ProfileRow, TerminalTheme, SettingsView, Binding, Bool (+6 more)

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.33
Nodes (5): Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.33
Nodes (5): Comments, Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.17
Nodes (11): CaseIterable, ColorScheme, AppLanguage, english, SettingsDefault, SettingsKey, Locale, AppTheme (+3 more)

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
Cohesion: 0.24
Nodes (7): PreviewLine, PreviewRun, TerminalColor, ansi, defaultBackground, defaultForeground, TextAttributesKey

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.28
Nodes (6): Bool, Int, TerminalBuffer, UInt32, UInt8, VTParser

### Community 55 - "ProfileStore"
Cohesion: 0.05
Nodes (37): CFDictionary, CFTypeRef, Curve25519, Data, EventLoopPromise, LocalizedError, OpenSSHPrivateKey, PrivateKeyAuthenticationDelegate (+29 more)

### Community 56 - "FailureView"
Cohesion: 0.12
Nodes (7): ArraySlice, Bool, Int, PreviewLine, TerminalCell, UnicodeScalar, TerminalBuffer

### Community 59 - "HomeView"
Cohesion: 0.11
Nodes (30): Double, BlinkingCaret, DesignButtonStyle, DesignCard, DesignChip, DesignHairline, DesignRow, DesignSegmentedControl (+22 more)

### Community 60 - "ProfileEditorView"
Cohesion: 0.22
Nodes (8): Bool, CGFloat, TerminalFontFace, ibmPlexMono, jetBrainsMono, spaceMono, system, UIFont

### Community 61 - "TerminalScreen.swift"
Cohesion: 0.31
Nodes (9): NewSessionPicker, SessionGridView, SessionTile, Bool, ProfileStore, SessionStore, TerminalSession, TerminalTheme (+1 more)

### Community 62 - "SessionState"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "MouseTrackingMode"
Cohesion: 0.26
Nodes (8): Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString, TerminalBuffer, TerminalEngine, Sendable

### Community 64 - "AIDrawer"
Cohesion: 0.15
Nodes (17): DesignIcon, Hashable, AppTab, files, sessions, settings, snippets, DesignTabBar (+9 more)

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 66 - "SessionStore"
Cohesion: 0.29
Nodes (5): StaticString, TerminalSignposts, UInt8, os, OSSignpostID

### Community 82 - "TerminalSession"
Cohesion: 0.21
Nodes (9): KnownHost, KnownHostsView, ProfileStore, TerminalTheme, ScreenHeader, String, Locale, Void (+1 more)

### Community 83 - "PrivateKeyAuthenticationDelegate"
Cohesion: 0.17
Nodes (9): ArraySlice, CGContext, CGFloat, CGRect, Character, ClosedRange, TerminalCell, Int (+1 more)

### Community 84 - "CellPosition"
Cohesion: 0.19
Nodes (8): Any, Comparable, IndexSet, BackgroundFillKey, CellPosition, CellRange, Bool, Selector

### Community 86 - ".sendMouse"
Cohesion: 0.14
Nodes (10): CGPoint, NSCoder, Set, TerminalInputEncoder, UIEvent, UILongPressGestureRecognizer, UIPanGestureRecognizer, UIPress (+2 more)

### Community 87 - "CodingKeys"
Cohesion: 0.50
Nodes (3): Icon Composer 用图层（SVG，1024×1024）, 建议图层顺序（自下而上）, 注意

### Community 89 - ".init"
Cohesion: 0.28
Nodes (7): Int, PreviewLine, PreviewRun, TerminalColor, ansi, defaultBackground, defaultForeground

### Community 92 - "TerminalHostView"
Cohesion: 0.31
Nodes (4): Bool, Context, TerminalHostView, UIViewRepresentable

### Community 101 - "SSHKey"
Cohesion: 0.29
Nodes (3): chinese, StringCatalogueTests, Any

### Community 102 - "CodingKeys"
Cohesion: 0.13
Nodes (15): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, keyID (+7 more)

### Community 103 - "TerminalSnapshot"
Cohesion: 0.29
Nodes (6): Bool, TerminalColor, UInt32, UnicodeScalar, TerminalCellFlags, TerminalCell

### Community 106 - "Runbook"
Cohesion: 0.19
Nodes (8): Runbook, RunbookStore, Bool, String, RunbookStoreTests, String, UserDefaults, UserDefaults

### Community 107 - "TerminalFontFace"
Cohesion: 0.33
Nodes (5): MouseTrackingMode, any, drag, normal, off

### Community 108 - "main.swift"
Cohesion: 0.28
Nodes (19): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+11 more)

### Community 109 - "VTParserTests"
Cohesion: 0.13
Nodes (3): Int, TerminalSnapshot, VTParserTests

### Community 112 - "HomeView"
Cohesion: 0.22
Nodes (8): HomeView, Binding, Bool, ProfileStore, SessionStore, TerminalSession, Void, SettingsRoute

### Community 113 - "SwiftUI"
Cohesion: 0.16
Nodes (8): App, AIDrawer, Bool, TerminalTheme, UInt8, Void, MuxiApp, Scene

### Community 114 - "AppTheme"
Cohesion: 0.53
Nodes (4): UInt8, TerminalCellFlags, OptionSet, TerminalCellFlags

### Community 115 - "SessionPreview"
Cohesion: 0.18
Nodes (10): ButtonStyle, AppButtonStyle, DevelopmentPassword, SessionPreview, AttributedString, CGFloat, Configuration, TerminalTheme (+2 more)

### Community 116 - "TerminalCellTests"
Cohesion: 0.50
Nodes (3): RootView, TerminalTheme, RunbookStore

### Community 119 - "ConnectingView"
Cohesion: 0.46
Nodes (5): CGFloat, UIColor, TerminalTheme, ThemeShadow, UInt32

### Community 126 - ".run"
Cohesion: 0.23
Nodes (10): EdgeInsets, RunbookEditorView, SnippetsView, ProfileStore, Runbook, RunbookStore, SessionStore, TerminalSession (+2 more)

### Community 127 - ".keyRow"
Cohesion: 0.31
Nodes (6): FontSample, FontSettingsView, AttributedString, TerminalTheme, UIColor, TerminalFontFace

### Community 137 - "AppLock"
Cohesion: 0.06
Nodes (54): CheckedContinuation, Equatable, SFTPAttributes, SFTPClient, SFTPEntry, SFTPError, disconnected, malformedPacket (+46 more)

### Community 138 - "UnconfirmedRenderingTests"
Cohesion: 0.22
Nodes (8): Bool, Int, TerminalSnapshot, UIColor, UInt8, UnconfirmedRenderingTests, StaticString, UInt

### Community 139 - "Equatable"
Cohesion: 0.19
Nodes (7): CGFloat, StaticString, UIColor, UInt, UInt32, TerminalThemeTests, TerminalColor

### Community 143 - ".begin"
Cohesion: 0.26
Nodes (6): ProfileStore, Bool, ConnectionProfile, IndexSet, UserDefaults, UUID

### Community 144 - "ScreenHeader"
Cohesion: 0.15
Nodes (12): MouseTrackingMode, CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full, CellSnapshotMode (+4 more)

### Community 145 - "ProfileEditorView"
Cohesion: 0.16
Nodes (13): Identifiable, Page, modifiers, navigation, snippets, tmux, EnvironmentPair, ProfileEditorView (+5 more)

### Community 151 - "UInt8"
Cohesion: 0.18
Nodes (12): KeyButtonStyle, KeyToolbar, Binding, Bool, CGFloat, Configuration, Runbook, RunbookStore (+4 more)

### Community 152 - "Content"
Cohesion: 0.19
Nodes (14): Observing, RunbookBar, Binding, Bool, Content, Int, ProfileStore, Runbook (+6 more)

### Community 154 - "KnownHostStore"
Cohesion: 0.08
Nodes (25): FileHandle, KnownHostStore, LAPolicy, AppLock, Bool, FilesStore, FileTransfer, State (+17 more)

### Community 157 - "FailureView"
Cohesion: 0.20
Nodes (8): Action, dismiss, editProfile, retry, FailureView, TerminalTheme, Void, SessionFailure

## Knowledge Gaps
- **311 isolated node(s):** `Comments`, `retry`, `editProfile`, `modifiers`, `navigation` (+306 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **122 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TerminalView` connect `TerminalView` to `Identifiable`, `UnconfirmedRenderingTests`, `TerminalCell`, `PrivateKeyAuthenticationDelegate`, `CellPosition`, `SSHKey`, `.sendMouse`, `TerminalHostView`?**
  _High betweenness centrality (0.068) - this node is a cross-community bridge._
- **Why does `TerminalSession` connect `VTParser` to `Runbook`, `ProfileEditorView`, `SessionPreview`, `KnownHostStore`, `HomeView`, `TerminalHostView`?**
  _High betweenness centrality (0.068) - this node is a cross-community bridge._
- **Why does `String` connect `TerminalCell` to `TerminalView`, `Key`, `main.swift`, `SSHTransport`, `VTParserTests`, `.begin`, `ScreenHeader`, `PrivateKeyAuthenticationDelegate`, `CellPosition`, `SSHKey`, `FailureView`, `.init`, `ProfileEditorView`?**
  _High betweenness centrality (0.063) - this node is a cross-community bridge._
- **Are the 30 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 30 INFERRED edges - model-reasoned connections that need verification._
- **What connects `Comments`, `retry`, `editProfile` to the rest of the system?**
  _311 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `TerminalView` be split into smaller, more focused modules?**
  _Cohesion score 0.11666666666666667 - nodes in this community are weakly interconnected._
- **Should `TerminalBuffer` be split into smaller, more focused modules?**
  _Cohesion score 0.06060606060606061 - nodes in this community are weakly interconnected._