# Graph Report - Muxi  (2026-08-24)

## Corpus Check
- 146 files · ~206,534 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1713 nodes · 3661 edges · 124 communities (74 shown, 50 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 356 edges (avg confidence: 0.8)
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
- SessionPreview
- ConnectingView
- LatencyBars
- UIPress
- AppLock
- UnconfirmedRenderingTests
- ScreenHeader
- UInt8
- Content
- KnownHostStore
- MuxiApp
- ConnectionProfile

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 93 edges
2. `TerminalBuffer` - 77 edges
3. `TerminalSession` - 70 edges
4. `TerminalTheme` - 57 edges
5. `VTParser` - 46 edges
6. `SSHKeyStore` - 43 edges
7. `SFTPClient` - 35 edges
8. `FakeTransport` - 35 edges
9. `Runbook` - 29 edges
10. `FileTransfer` - 28 edges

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

## Communities (124 total, 50 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.13
Nodes (12): TimeInterval, UIColor, UInt8, Void, TerminalView, NSAttributedString, Timer, UIKeyboardAppearance (+4 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.13
Nodes (11): Error, Int, String, UInt8, TerminalWindowSize, TransportEvent, connected, data (+3 more)

### Community 3 - "Key"
Cohesion: 0.06
Nodes (28): Key, control, deleteForward, down, end, enter, escape, function (+20 more)

### Community 4 - "VTParser"
Cohesion: 0.16
Nodes (12): FakeTransport, AsyncStream, Error, String, UInt8, Bool, Duration, StaticString (+4 more)

### Community 5 - "VTParserTests"
Cohesion: 0.15
Nodes (9): ProfileStore, Bool, ConnectionProfile, IndexSet, String, UserDefaults, UUID, ProfileStoreTests (+1 more)

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.21
Nodes (14): Codable, Decoder, ConnectionProfile, CredentialKind, agent, password, privateKey, Bool (+6 more)

### Community 8 - "support.js"
Cohesion: 0.07
Nodes (52): boot(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory(), createExternalModules() (+44 more)

### Community 9 - "SSHTransport.swift"
Cohesion: 0.23
Nodes (10): Data, SSHKey, keychain, StoredKey, Any, Bool, Curve25519, Date (+2 more)

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "State"
Cohesion: 0.60
Nodes (4): FontSettingsView, AttributedString, String, UIColor

### Community 13 - "SSHTransport"
Cohesion: 0.08
Nodes (26): CGPoint, Character, Element, circle, path, roundedRect, Glyph, files (+18 more)

### Community 14 - "TerminalSession"
Cohesion: 0.17
Nodes (12): LocalizedError, OpenSSHPrivateKey, Reader, SSHKeyStoreError, encrypted, missing, presenceRefused, unreadable (+4 more)

### Community 15 - "TerminalTheme"
Cohesion: 0.22
Nodes (8): Comparable, Hashable, BackgroundFillKey, CellPosition, CellRange, Bool, TerminalColor, TextAttributesKey

### Community 18 - "ios-frame.jsx"
Cohesion: 0.24
Nodes (4): SessionStore, ConnectionProfile, SessionStoreTests, ConnectionProfile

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
Cohesion: 0.29
Nodes (6): PrivateKeyAuthenticationDelegate, EventLoopPromise, NIOSSHAvailableUserAuthenticationMethods, NIOSSHClientUserAuthenticationDelegate, NIOSSHPrivateKey, NIOSSHUserAuthenticationOffer

### Community 27 - "State"
Cohesion: 0.14
Nodes (20): Color, EdgeInsets, Font, FontSample, SessionCard, Configuration, LocalizedStringKey, SettingsView (+12 more)

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.33
Nodes (5): Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.33
Nodes (5): Comments, Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.23
Nodes (10): FileListView, FileLocation, FileRow, FilesView, Bool, ConnectionProfile, String, UUID (+2 more)

### Community 46 - "Muxi"
Cohesion: 0.11
Nodes (16): Input, Latency Budget, Muxi Architecture, Non-Goals, Parser And Buffer, Performance Model, Rendering, Scrollback (+8 more)

### Community 47 - "MuxiApp"
Cohesion: 0.14
Nodes (13): 0. 给 Claude Design 的一句话任务, 1. Muxi 是什么（v1 未决项，已回答）, 2. 真正的成因（v1 第 3 节作废）, 3. 已锁定的决策（v1 保留，不再讨论）, 4.1 直接治塑料感的, 4.2 新的硬约束, 4.3 Muxi 的具体着陆点, 4. 本轮的重点：iOS 27（用户明确要求加重） (+5 more)

### Community 48 - "TerminalCell"
Cohesion: 0.05
Nodes (46): ChannelHandlerContext, ChannelInboundHandler, Error, URL, KnownHost, KnownHostsAuthenticationDelegate, KnownHostStore, EventLoopPromise (+38 more)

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
Nodes (23): CryptoKit, Foundation, Muxi, chinese, State, csi, escape, escapeIntermediate (+15 more)

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.22
Nodes (5): Bool, Int, TerminalBuffer, UInt32, UInt8

### Community 55 - "ProfileStore"
Cohesion: 0.15
Nodes (7): CFDictionary, CFTypeRef, SSHKeyStore, SSHKeyStoreTests, UserDefaults, OSStatus, UnsafeMutablePointer

### Community 56 - "FailureView"
Cohesion: 0.11
Nodes (7): ArraySlice, IndexSet, Int, PreviewLine, TerminalCell, UnicodeScalar, TerminalSnapshot

### Community 57 - "HomeView"
Cohesion: 0.14
Nodes (13): 0. 给 Claude Design 的一句话任务, 1. Muxi 是什么（v1 未决项，已回答）, 2. 真正的成因（v1 第 3 节作废）, 3. 已锁定的决策（v1 保留，不再讨论）, 4.1 直接治塑料感的, 4.2 新的硬约束, 4.3 Muxi 的具体着陆点, 4. 本轮的重点：iOS 27（用户明确要求加重） (+5 more)

### Community 58 - "SessionFailure"
Cohesion: 0.14
Nodes (14): Kind, authentication, hostKeyChanged, other, terminalRefused, SessionFailure, SessionState, connected (+6 more)

### Community 59 - "HomeView"
Cohesion: 0.08
Nodes (35): BlinkingCaret, DesignButtonStyle, DesignChip, DesignHairline, DesignRow, DesignSegmentedControl, EnvironmentValues, Kind (+27 more)

### Community 60 - "ProfileEditorView"
Cohesion: 0.22
Nodes (8): Bool, CGFloat, TerminalFontFace, ibmPlexMono, jetBrainsMono, spaceMono, system, UIFont

### Community 62 - "SessionState"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "MouseTrackingMode"
Cohesion: 0.07
Nodes (30): Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString, TerminalBuffer, TerminalEngine, PreviewLine (+22 more)

### Community 64 - "AIDrawer"
Cohesion: 0.21
Nodes (11): AppTab, files, sessions, settings, snippets, DesignTabBar, RootTabView, SettingsRoute (+3 more)

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 66 - "SessionStore"
Cohesion: 0.29
Nodes (4): String, Any, String, Selector

### Community 82 - "TerminalSession"
Cohesion: 0.49
Nodes (4): SSHKeyImportTests, Curve25519, String, UInt8

### Community 83 - "PrivateKeyAuthenticationDelegate"
Cohesion: 0.18
Nodes (7): CGContext, ClosedRange, ArraySlice, CGFloat, Int, TerminalCell, Int

### Community 84 - "CellPosition"
Cohesion: 0.25
Nodes (7): App 图标.dc.html, AppIcon.icon, Muxi 终端.dc.html, 已删除, 材质规格的三条硬约束, 目录, 资源目录

### Community 85 - "TextAttributesKey"
Cohesion: 0.29
Nodes (3): EnvironmentKey, LanguageMetricsKey, LanguageMetricsTests

### Community 86 - ".sendMouse"
Cohesion: 0.54
Nodes (3): Set, UIEvent, UITouch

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
Nodes (6): CaseIterable, AppLanguage, english, SettingsDefault, SettingsKey, Locale

### Community 102 - "CodingKeys"
Cohesion: 0.13
Nodes (15): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, keyID (+7 more)

### Community 103 - "TerminalSnapshot"
Cohesion: 0.24
Nodes (4): IndexSet, NSCoder, UILongPressGestureRecognizer, UIPanGestureRecognizer

### Community 104 - "ProfileStore"
Cohesion: 0.33
Nodes (6): ColorScheme, Identifiable, AppTheme, day, night, system

### Community 106 - "Runbook"
Cohesion: 0.20
Nodes (8): Runbook, RunbookStore, Bool, String, UserDefaults, RunbookStoreTests, String, UserDefaults

### Community 107 - "TerminalFontFace"
Cohesion: 0.29
Nodes (6): Answered from CONTEXT.md, Not done, Second defect: the day card shadow is roughly four times too large, The finding, What was changed, Why the interface reads as plastic on a device

### Community 108 - "main.swift"
Cohesion: 0.27
Nodes (20): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+12 more)

### Community 109 - "VTParserTests"
Cohesion: 0.13
Nodes (9): MouseTrackingMode, String, TerminalBuffer, VTParser, TerminalCellTests, Int, String, TerminalSnapshot (+1 more)

### Community 110 - ".put"
Cohesion: 0.80
Nodes (4): IOSDevice(), Keyboard(), StatusBar(), svg()

### Community 111 - "DesignButtonStyle"
Cohesion: 0.50
Nodes (3): App, MuxiApp, Scene

### Community 115 - "SessionPreview"
Cohesion: 0.29
Nodes (4): HomeView, Binding, Bool, ConnectionProfile

### Community 119 - "ConnectingView"
Cohesion: 0.06
Nodes (32): LocalAuthentication, AIDrawer, Bool, UInt8, Void, LockScreenView, String, Void (+24 more)

### Community 122 - "LatencyBars"
Cohesion: 0.11
Nodes (14): DevelopmentPassword, SessionPreview, AttributedString, CGFloat, PreviewLine, String, UIColor, TerminalColor (+6 more)

### Community 135 - "UIPress"
Cohesion: 0.23
Nodes (6): StaticString, TerminalSignposts, UInt8, UIPress, OSSignpostID, UIPressesEvent

### Community 137 - "AppLock"
Cohesion: 0.06
Nodes (54): CheckedContinuation, Equatable, SFTPAttributes, SFTPClient, SFTPEntry, SFTPError, disconnected, malformedPacket (+46 more)

### Community 138 - "UnconfirmedRenderingTests"
Cohesion: 0.24
Nodes (7): Bool, StaticString, TerminalSnapshot, UIColor, UInt, UInt8, UnconfirmedRenderingTests

### Community 144 - "ScreenHeader"
Cohesion: 0.50
Nodes (3): CellSnapshotMode, ScrollbackSnapshotMode, TerminalSnapshot

### Community 151 - "UInt8"
Cohesion: 0.17
Nodes (15): ButtonStyle, KeyButtonStyle, KeyToolbar, Page, modifiers, navigation, snippets, tmux (+7 more)

### Community 152 - "Content"
Cohesion: 0.19
Nodes (10): Observing, RunbookBar, Binding, Bool, ConnectionProfile, Content, Int, Void (+2 more)

### Community 154 - "KnownHostStore"
Cohesion: 0.07
Nodes (27): FileHandle, LAPolicy, AppLock, Bool, FilesStore, FileTransfer, State, finished (+19 more)

### Community 162 - "MuxiApp"
Cohesion: 0.10
Nodes (16): AnyObject, ConnectionProfile, Date, Double, Duration, Int, Never, PreviewLine (+8 more)

### Community 183 - "ConnectionProfile"
Cohesion: 0.14
Nodes (15): Action, dismiss, editProfile, retry, FailureView, ConnectionProfile, Void, EnvironmentPair (+7 more)

## Knowledge Gaps
- **339 isolated node(s):** `PackageDescription`, `full`, `delta`, `full`, `delta` (+334 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **50 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TerminalSession` connect `MuxiApp` to `TerminalView`, `.begin`, `VTParser`, `KnownHostStore`, `ProfileStore`, `Runbook`, `UnconfirmedRenderingTests`, `ios-frame.jsx`, `SessionPreview`, `ConnectingView`, `Content`, `SessionFailure`, `State`, `TerminalHostView`, `MouseTrackingMode`?**
  _High betweenness centrality (0.104) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `MuxiApp`, `SessionStore`, `.begin`, `TerminalSnapshot`, `UIPress`, `Identifiable`, `UnconfirmedRenderingTests`, `ProfileEditorView`, `TerminalTheme`, `PrivateKeyAuthenticationDelegate`, `.sendMouse`, `TerminalHostView`?**
  _High betweenness centrality (0.098) - this node is a cross-community bridge._
- **Why does `TerminalTheme` connect `ConnectingView` to `AIDrawer`, `UIPress`, `ProfileStore`, `HomeView`, `AppLock`, `State`, `.connect`, `SessionPreview`, `PrivateKeyAuthenticationDelegate`, `ConnectionProfile`, `UInt8`, `LatencyBars`, `State`, `Content`?**
  _High betweenness centrality (0.067) - this node is a cross-community bridge._
- **Are the 30 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 30 INFERRED edges - model-reasoned connections that need verification._
- **Are the 3 inferred relationships involving `TerminalSession` (e.g. with `TerminalWindowSize` and `.makeStore()`) actually correct?**
  _`TerminalSession` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `TerminalTheme` (e.g. with `.draw()` and `.drawCursor()`) actually correct?**
  _`TerminalTheme` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `full`, `delta` to the rest of the system?**
  _339 weakly-connected nodes found - possible documentation gaps or missing edges._