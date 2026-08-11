# Graph Report - Muxi  (2026-08-11)

## Corpus Check
- 128 files · ~263,680 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1376 nodes · 2725 edges · 124 communities (60 shown, 64 thin omitted)
- Extraction: 92% EXTRACTED · 8% INFERRED · 0% AMBIGUOUS · INFERRED: 221 edges (avg confidence: 0.79)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `8293e155`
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
- FailureView
- TerminalFontFace
- .toggleRow
- LanguageMetricsTests
- .put
- DesignButtonStyle
- HomeView
- KnownHostsAuthenticationDelegate
- AppTheme
- SessionPreview
- TerminalCellTests
- AIDrawer
- FontSettingsView
- ConnectingView
- Binding
- Date
- Double
- TimeInterval

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 91 edges
2. `TerminalBuffer` - 77 edges
3. `String` - 76 edges
4. `TerminalSession` - 54 edges
5. `TerminalTheme` - 49 edges
6. `VTParser` - 46 edges
7. `FakeTransport` - 32 edges
8. `SSHKeyStore` - 22 edges
9. `SwiftUI` - 21 edges
10. `ProfileStore` - 21 edges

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

## Communities (124 total, 64 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.13
Nodes (11): TerminalSnapshot, TimeInterval, UInt8, Void, TerminalView, Timer, UIKeyboardAppearance, UIKeyInput (+3 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.16
Nodes (10): Channel, EventLoopGroup, SSHTransport, Any, AsyncStream, ConnectionProfile, Int, NIOSSHClientUserAuthenticationDelegate (+2 more)

### Community 3 - "Key"
Cohesion: 0.06
Nodes (28): Key, control, deleteForward, down, end, enter, escape, function (+20 more)

### Community 4 - "VTParser"
Cohesion: 0.13
Nodes (12): ConnectionProfile, Date, Double, Duration, Int, PreviewLine, TerminalSnapshot, TimeInterval (+4 more)

### Community 5 - "VTParserTests"
Cohesion: 0.06
Nodes (19): AppLanguage, EnvironmentKey, Muxi, LanguageMetricsKey, LanguageMetricsTests, ConnectionProfileMatchTests, ConnectionProfile, SessionStoreTests (+11 more)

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
Cohesion: 0.22
Nodes (6): Bool, Duration, StaticString, TimeInterval, UInt, TerminalSessionTests

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 13 - "SSHTransport"
Cohesion: 0.08
Nodes (26): CGRect, CGPoint, Character, DesignIcon, Element, circle, path, roundedRect (+18 more)

### Community 14 - "TerminalSession"
Cohesion: 0.09
Nodes (14): App, AIDrawer, Bool, UInt8, Void, ConnectingView, Void, MuxiApp (+6 more)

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

### Community 26 - "String"
Cohesion: 0.43
Nodes (4): CryptoKit, NIOCore, NIOSSH, Security

### Community 27 - "State"
Cohesion: 0.23
Nodes (11): NewSessionPicker, SessionGridView, SessionTile, Bool, ConnectionProfile, Void, CGFloat, UIColor (+3 more)

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.33
Nodes (5): Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.33
Nodes (5): Comments, Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.17
Nodes (12): LocalizedError, SSHKeyStoreError, keychain, SSHTransportError, credentialUnsupported, execRefused, hostKeyChanged, keyMissing (+4 more)

### Community 46 - "Muxi"
Cohesion: 0.11
Nodes (16): Input, Latency Budget, Muxi Architecture, Non-Goals, Parser And Buffer, Performance Model, Rendering, Scrollback (+8 more)

### Community 47 - "MuxiApp"
Cohesion: 0.16
Nodes (15): Hashable, AppTab, files, sessions, settings, snippets, DesignTabBar, EmptyTabView (+7 more)

### Community 48 - "TerminalCell"
Cohesion: 0.23
Nodes (10): KeyButtonStyle, KeyToolbar, Binding, Bool, CGFloat, Configuration, UIColor, UInt8 (+2 more)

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
Cohesion: 0.20
Nodes (7): String, PrivateKeyAuthenticationDelegate, EventLoopPromise, NIOSSHAvailableUserAuthenticationMethods, NIOSSHClientUserAuthenticationDelegate, NIOSSHPrivateKey, NIOSSHUserAuthenticationOffer

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.09
Nodes (28): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+20 more)

### Community 55 - "ProfileStore"
Cohesion: 0.09
Nodes (15): Curve25519, Data, ProfileStore, Bool, ConnectionProfile, IndexSet, UserDefaults, UUID (+7 more)

### Community 56 - "FailureView"
Cohesion: 0.08
Nodes (19): MouseTrackingMode, CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full, ArraySlice (+11 more)

### Community 57 - "HomeView"
Cohesion: 0.17
Nodes (9): AnyObject, Int, TerminalTransport, TerminalWindowSize, FakeTransport, AsyncStream, ConnectionProfile, Error (+1 more)

### Community 58 - "SessionFailure"
Cohesion: 0.05
Nodes (35): Foundation, Action, dismiss, editProfile, retry, FailureView, ConnectionProfile, Void (+27 more)

### Community 59 - "HomeView"
Cohesion: 0.09
Nodes (32): Date, Double, BlinkingCaret, DesignButtonStyle, DesignChip, DesignHairline, DesignSegmentedControl, EnvironmentValues (+24 more)

### Community 60 - "ProfileEditorView"
Cohesion: 0.29
Nodes (4): SessionStore, ConnectionProfile, TerminalSession, ObservableObject

### Community 61 - "TerminalScreen.swift"
Cohesion: 0.15
Nodes (16): Color, Font, KnownHost, LocalizedStringKey, KnownHostsView, ProfileStore, String, Binding (+8 more)

### Community 62 - "SessionState"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "MouseTrackingMode"
Cohesion: 0.05
Nodes (38): Equatable, StaticString, TerminalSignposts, Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString (+30 more)

### Community 64 - "AIDrawer"
Cohesion: 0.18
Nodes (10): ChannelHandlerContext, ChannelInboundHandler, CollectedOutput, SSHInboundHandler, Error, UInt8, Void, TransportErrorHandler (+2 more)

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 66 - "SessionStore"
Cohesion: 0.21
Nodes (6): CGContext, ClosedRange, ArraySlice, CGFloat, CGRect, Int

### Community 82 - "TerminalSession"
Cohesion: 0.19
Nodes (5): Bool, CGFloat, TerminalCell, TextAttributesKey, UIFont

### Community 83 - "PrivateKeyAuthenticationDelegate"
Cohesion: 0.20
Nodes (8): Observing, Binding, Bool, ConnectionProfile, Content, Void, TerminalScreen, TerminalTopBar

### Community 84 - "CellPosition"
Cohesion: 0.20
Nodes (7): Comparable, CellPosition, CellRange, Any, Bool, IndexSet, Selector

### Community 85 - "TextAttributesKey"
Cohesion: 0.38
Nodes (4): BackgroundFillKey, TerminalColor, UIColor, NSAttributedString

### Community 86 - ".sendMouse"
Cohesion: 0.54
Nodes (3): Set, UIEvent, UITouch

### Community 87 - "CodingKeys"
Cohesion: 0.50
Nodes (3): Icon Composer 用图层（SVG，1024×1024）, 建议图层顺序（自下而上）, 注意

### Community 89 - ".init"
Cohesion: 0.38
Nodes (3): NSCoder, UILongPressGestureRecognizer, UIPanGestureRecognizer

### Community 92 - "TerminalHostView"
Cohesion: 0.31
Nodes (4): Bool, Context, TerminalHostView, UIViewRepresentable

### Community 101 - "SSHKey"
Cohesion: 0.29
Nodes (7): Error, UInt8, TransportEvent, connected, data, disconnected, stage

### Community 102 - "CodingKeys"
Cohesion: 0.13
Nodes (15): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, keyID (+7 more)

### Community 105 - "Identifiable"
Cohesion: 0.17
Nodes (12): CaseIterable, Identifiable, Locale, Page, modifiers, navigation, tmux, AppLanguage (+4 more)

### Community 107 - "TerminalFontFace"
Cohesion: 0.16
Nodes (12): EdgeInsets, FontSample, FontSettingsView, AttributedString, UIColor, Content, DesignCard, TerminalFontFace (+4 more)

### Community 112 - "HomeView"
Cohesion: 0.16
Nodes (13): ButtonStyle, AppButtonStyle, DevelopmentPassword, HomeView, SessionCard, Binding, Bool, Configuration (+5 more)

### Community 113 - "KnownHostsAuthenticationDelegate"
Cohesion: 0.33
Nodes (5): KnownHostsAuthenticationDelegate, EventLoopPromise, Int, Void, NIOSSHClientServerAuthenticationDelegate

### Community 114 - "AppTheme"
Cohesion: 0.33
Nodes (5): ColorScheme, AppTheme, day, night, system

### Community 115 - "SessionPreview"
Cohesion: 0.40
Nodes (5): AttributedString, SessionPreview, CGFloat, UIColor, PreviewLine

## Knowledge Gaps
- **282 isolated node(s):** `Comments`, `sessions`, `snippets`, `files`, `settings` (+277 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **64 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `SSHKey` to `TerminalView`, `.begin`, `Key`, `VTParser`, `String`, `SSHTransport.swift`, `SSHTransport`, `TerminalSession`, `TerminalTheme`, `.connect`, `TerminalCell`, `NIOSSHPublicKey`, `ProfileStore`, `FailureView`, `HomeView`, `SessionFailure`, `TerminalScreen.swift`, `MouseTrackingMode`, `AIDrawer`, `SessionStore`, `CellPosition`, `SSHKey`, `CodingKeys`, `Identifiable`, `TerminalFontFace`, `KnownHostsAuthenticationDelegate`?**
  _High betweenness centrality (0.190) - this node is a cross-community bridge._
- **Why does `TerminalTheme` connect `State` to `SessionStore`, `VTParserTests`, `TerminalFontFace`, `TerminalSession`, `MuxiApp`, `HomeView`, `TerminalCell`, `AppTheme`, `SessionPreview`, `PrivateKeyAuthenticationDelegate`, `SessionFailure`, `HomeView`, `TerminalScreen.swift`, `MouseTrackingMode`?**
  _High betweenness centrality (0.101) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `SessionStore`, `VTParser`, `HomeView`, `TerminalSession`, `CellPosition`, `SSHKey`, `TextAttributesKey`, `.sendMouse`, `.init`, `TerminalHostView`, `MouseTrackingMode`?**
  _High betweenness centrality (0.076) - this node is a cross-community bridge._
- **Are the 30 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 30 INFERRED edges - model-reasoned connections that need verification._
- **Are the 3 inferred relationships involving `String` (e.g. with `.handle()` and `.drawRow()`) actually correct?**
  _`String` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `TerminalTheme` (e.g. with `.draw()` and `.drawCursor()`) actually correct?**
  _`TerminalTheme` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `Comments`, `sessions`, `snippets` to the rest of the system?**
  _282 weakly-connected nodes found - possible documentation gaps or missing edges._