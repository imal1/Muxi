# Graph Report - Muxi  (2026-08-11)

## Corpus Check
- 136 files · ~273,073 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1610 nodes · 3248 edges · 157 communities (69 shown, 88 thin omitted)
- Extraction: 92% EXTRACTED · 8% INFERRED · 0% AMBIGUOUS · INFERRED: 262 edges (avg confidence: 0.79)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `9b037fe8`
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

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 91 edges
2. `TerminalBuffer` - 77 edges
3. `String` - 58 edges
4. `TerminalSession` - 49 edges
5. `VTParser` - 46 edges
6. `TerminalTheme` - 38 edges
7. `FakeTransport` - 32 edges
8. `SSHKeyStore` - 31 edges
9. `SFTPClient` - 25 edges
10. `SwiftUI` - 23 edges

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

## Communities (157 total, 88 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.13
Nodes (10): UInt8, TerminalView, TimeInterval, Timer, UIKeyboardAppearance, UIKeyInput, UITextAutocapitalizationType, UITextAutocorrectionType (+2 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.24
Nodes (10): AsyncStream, SSHTransport, Channel, ConnectionProfile, EventLoopGroup, KnownHostStore, SSHKeyStore, TerminalTransport (+2 more)

### Community 3 - "Key"
Cohesion: 0.06
Nodes (27): Key, control, deleteForward, down, end, enter, escape, function (+19 more)

### Community 4 - "VTParser"
Cohesion: 0.06
Nodes (37): AnyObject, SessionStore, ConnectionProfile, TerminalSession, ConnectionProfile, Date, Double, Duration (+29 more)

### Community 5 - "VTParserTests"
Cohesion: 0.07
Nodes (13): AppLanguage, EnvironmentKey, Muxi, LanguageMetricsKey, LanguageMetricsTests, ConnectionProfileMatchTests, ConnectionProfile, SessionStoreTests (+5 more)

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.20
Nodes (13): Codable, Decoder, ConnectionProfile, CredentialKind, agent, password, privateKey, Bool (+5 more)

### Community 8 - "support.js"
Cohesion: 0.07
Nodes (52): boot(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory(), createExternalModules() (+44 more)

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 13 - "SSHTransport"
Cohesion: 0.09
Nodes (25): CGPoint, Character, DesignIcon, Element, circle, path, roundedRect, Glyph (+17 more)

### Community 14 - "TerminalSession"
Cohesion: 0.10
Nodes (21): Binding, Content, FailureView, LocalizedStringKey, SettingsView, Bool, String, TerminalTheme (+13 more)

### Community 15 - "TerminalTheme"
Cohesion: 0.23
Nodes (7): KnownHost, KnownHostStore, NIOSSHPublicKey, UserDefaults, KnownHostStoreTests, NIOSSHPublicKey, UserDefaults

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
Cohesion: 0.08
Nodes (21): LAPolicy, LocalAuthentication, AppLock, LockScreenView, Bool, String, TerminalTheme, Void (+13 more)

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.33
Nodes (5): Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.33
Nodes (5): Comments, Every Host key is accepted without verification, Fix, Notes, Problem

### Community 46 - "Muxi"
Cohesion: 0.11
Nodes (16): Input, Latency Budget, Muxi Architecture, Non-Goals, Parser And Buffer, Performance Model, Rendering, Scrollback (+8 more)

### Community 48 - "TerminalCell"
Cohesion: 0.21
Nodes (12): CGFloat, Configuration, KeyButtonStyle, KeyToolbar, Binding, Bool, TerminalTheme, Void (+4 more)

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
Cohesion: 0.28
Nodes (6): String, KnownHostsAuthenticationDelegate, EventLoopPromise, Int, Void, NIOSSHClientServerAuthenticationDelegate

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.28
Nodes (6): Bool, Int, TerminalBuffer, UInt32, UInt8, VTParser

### Community 55 - "ProfileStore"
Cohesion: 0.08
Nodes (29): CFDictionary, CFTypeRef, Curve25519, Data, Date, EventLoopPromise, LocalizedError, PrivateKeyAuthenticationDelegate (+21 more)

### Community 56 - "FailureView"
Cohesion: 0.11
Nodes (7): ArraySlice, IndexSet, Int, PreviewLine, TerminalCell, UnicodeScalar, TerminalSnapshot

### Community 58 - "SessionFailure"
Cohesion: 0.09
Nodes (21): Action, dismiss, editProfile, retry, FailureView, ConnectionProfile, Void, Kind (+13 more)

### Community 59 - "HomeView"
Cohesion: 0.14
Nodes (22): DesignButtonStyle, DesignChip, DesignHairline, DesignSegmentedControl, EnvironmentValues, Kind, primary, secondary (+14 more)

### Community 60 - "ProfileEditorView"
Cohesion: 0.15
Nodes (13): CaseIterable, Locale, AppLanguage, chinese, english, Bool, CGFloat, TerminalFontFace (+5 more)

### Community 62 - "SessionState"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "MouseTrackingMode"
Cohesion: 0.05
Nodes (45): Equatable, Hashable, StaticString, TerminalSignposts, Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode (+37 more)

### Community 64 - "AIDrawer"
Cohesion: 0.26
Nodes (8): ChannelHandlerContext, ChannelInboundHandler, SSHInboundHandler, Bool, Error, Void, TransportErrorHandler, NIOAny

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 66 - "SessionStore"
Cohesion: 0.21
Nodes (6): CGContext, CGRect, ClosedRange, BackgroundFillKey, UIColor, NSAttributedString

### Community 82 - "TerminalSession"
Cohesion: 0.27
Nodes (5): TerminalColor, ansi, defaultBackground, defaultForeground, TextAttributesKey

### Community 83 - "PrivateKeyAuthenticationDelegate"
Cohesion: 0.19
Nodes (6): ArraySlice, Character, TerminalCell, Int, TerminalSnapshot, UnicodeScalar

### Community 84 - "CellPosition"
Cohesion: 0.25
Nodes (6): Any, Comparable, CellPosition, CellRange, Bool, Selector

### Community 86 - ".sendMouse"
Cohesion: 0.21
Nodes (7): CGPoint, Set, TerminalInputEncoder, UIEvent, UIPress, UIPressesEvent, UITouch

### Community 87 - "CodingKeys"
Cohesion: 0.50
Nodes (3): Icon Composer 用图层（SVG，1024×1024）, 建议图层顺序（自下而上）, 注意

### Community 89 - ".init"
Cohesion: 0.24
Nodes (4): IndexSet, NSCoder, UILongPressGestureRecognizer, UIPanGestureRecognizer

### Community 92 - "TerminalHostView"
Cohesion: 0.36
Nodes (4): Bool, Context, TerminalHostView, UIViewRepresentable

### Community 101 - "SSHKey"
Cohesion: 0.29
Nodes (7): State, csi, escape, escapeIntermediate, ground, osc, oscEscape

### Community 102 - "CodingKeys"
Cohesion: 0.13
Nodes (15): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, keyID (+7 more)

### Community 105 - "Identifiable"
Cohesion: 0.33
Nodes (5): Page, modifiers, navigation, snippets, tmux

### Community 106 - "Runbook"
Cohesion: 0.17
Nodes (10): SnippetsView, String, Runbook, RunbookStore, Bool, String, UserDefaults, RunbookStoreTests (+2 more)

### Community 107 - "TerminalFontFace"
Cohesion: 0.17
Nodes (11): EdgeInsets, FontSample, FontSettingsView, AttributedString, UIColor, Binding, DesignCard, DesignRow (+3 more)

### Community 108 - "main.swift"
Cohesion: 0.28
Nodes (19): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+11 more)

### Community 109 - "VTParserTests"
Cohesion: 0.10
Nodes (6): MouseTrackingMode, Bool, TerminalBuffer, Int, TerminalSnapshot, VTParserTests

### Community 111 - "DesignButtonStyle"
Cohesion: 0.83
Nodes (3): RunbookEditorView, TerminalTheme, Void

### Community 112 - "HomeView"
Cohesion: 0.14
Nodes (15): ButtonStyle, Color, AppButtonStyle, DevelopmentPassword, HomeView, SessionCard, Binding, Bool (+7 more)

### Community 113 - "SwiftUI"
Cohesion: 0.08
Nodes (16): App, AIDrawer, Bool, UInt8, Void, ConnectingView, Void, MuxiApp (+8 more)

### Community 114 - "AppTheme"
Cohesion: 0.17
Nodes (16): DesignIcon, AppTab, files, sessions, settings, snippets, DesignTabBar, EmptyTabView (+8 more)

### Community 115 - "SessionPreview"
Cohesion: 0.40
Nodes (5): AttributedString, SessionPreview, CGFloat, UIColor, PreviewLine

### Community 119 - "ConnectingView"
Cohesion: 0.23
Nodes (10): ColorScheme, AppTheme, day, night, system, CGFloat, UIColor, TerminalTheme (+2 more)

### Community 120 - "TerminalSnapshot"
Cohesion: 0.50
Nodes (3): CellSnapshotMode, ScrollbackSnapshotMode, TerminalSnapshot

### Community 122 - "LatencyBars"
Cohesion: 0.29
Nodes (6): Double, BlinkingCaret, LatencyBars, Bool, CGFloat, UIColor

### Community 126 - ".run"
Cohesion: 0.53
Nodes (3): CollectedOutput, String, UInt8

### Community 127 - ".keyRow"
Cohesion: 0.26
Nodes (7): Font, KnownHost, KnownHostsView, ProfileStore, String, Design, SSHKey

### Community 137 - "AppLock"
Cohesion: 0.07
Nodes (47): CheckedContinuation, Int, SFTPAttributes, SFTPClient, SFTPEntry, SFTPError, disconnected, malformedPacket (+39 more)

### Community 138 - "UnconfirmedRenderingTests"
Cohesion: 0.22
Nodes (8): Bool, Int, TerminalSnapshot, UIColor, UInt8, UnconfirmedRenderingTests, StaticString, UInt

### Community 139 - "Equatable"
Cohesion: 0.19
Nodes (7): CGFloat, StaticString, UIColor, UInt, UInt32, TerminalThemeTests, TerminalColor

### Community 141 - "PreviewRun"
Cohesion: 0.27
Nodes (7): SFTPConnection, Channel, ConnectionProfile, EventLoopGroup, KnownHostStore, SSHKeyStore, UInt8

### Community 142 - "FailureView"
Cohesion: 0.25
Nodes (8): SSHTransportError, credentialUnsupported, execRefused, hostKeyChanged, keyMissing, notConnected, pseudoTerminalRefused, shellRefused

### Community 143 - ".begin"
Cohesion: 0.20
Nodes (7): CryptoKit, Foundation, NIOCore, NIOPosix, NIOSSH, os, Security

### Community 145 - "ProfileEditorView"
Cohesion: 0.39
Nodes (6): Identifiable, EnvironmentPair, ProfileEditorView, Bool, ConnectionProfile, Void

## Knowledge Gaps
- **306 isolated node(s):** `Comments`, `status`, `malformedPacket`, `subsystemRefused`, `disconnected` (+301 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **88 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `SSHKey` to `TerminalView`, `Key`, `VTParser`, `String`, `SSHTransport`, `TerminalTheme`, `ProfileEditorView`, `State`, `FailureView`, `SessionFailure`, `ProfileEditorView`, `MouseTrackingMode`, `SessionStore`, `CellPosition`, `CodingKeys`, `TerminalFontFace`, `main.swift`, `VTParserTests`, `SwiftUI`, `.keyRow`?**
  _High betweenness centrality (0.138) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `SessionStore`, `VTParser`, `UnconfirmedRenderingTests`, `TerminalCell`, `TerminalSession`, `PrivateKeyAuthenticationDelegate`, `CellPosition`, `SSHKey`, `.sendMouse`, `.init`, `TerminalHostView`?**
  _High betweenness centrality (0.084) - this node is a cross-community bridge._
- **Why does `TerminalBuffer` connect `VTParserTests` to `main.swift`, `SSHTransport`, `TerminalCell`, `SSHKey`, `FailureView`, `TerminalSnapshot`, `MouseTrackingMode`?**
  _High betweenness centrality (0.057) - this node is a cross-community bridge._
- **Are the 30 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 30 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `String` (e.g. with `.handle()` and `.drawRow()`) actually correct?**
  _`String` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 25 inferred relationships involving `VTParser` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`VTParser` has 25 INFERRED edges - model-reasoned connections that need verification._
- **What connects `Comments`, `status`, `malformedPacket` to the rest of the system?**
  _306 weakly-connected nodes found - possible documentation gaps or missing edges._