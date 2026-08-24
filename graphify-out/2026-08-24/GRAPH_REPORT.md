# Graph Report - Muxi  (2026-08-24)

## Corpus Check
- 159 files · ~211,753 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1771 nodes · 3649 edges · 160 communities (79 shown, 81 thin omitted)
- Extraction: 91% EXTRACTED · 9% INFERRED · 0% AMBIGUOUS · INFERRED: 341 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `f892399d`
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
- .resolve
- SFTPConnection
- SessionPreview
- KnownHostsAuthenticationDelegate
- UIColor
- Moving the interface onto system materials
- ConnectingView
- SSHTransport.swift
- SessionStoreTests
- LatencyBars
- Content
- .init
- System materials over hand-built ones, and the iOS 26 floor that buys them
- 01 — Raise the deployment floor to iOS 26
- 02 — Give the specular highlight its second rim
- 03-tab-bar-on-the-system-material.md
- 04-screen-header-on-the-navigation-bar.md
- 05-ai-drawer-as-a-sheet.md
- 06-session-grid-as-a-sheet.md
- 07-buttons-on-the-system-glass-style.md
- 08-key-toolbar-base-on-glass.md
- 09-decide-the-card-and-the-hairline.md
- Date
- 12-guard-the-invariant-in-tests.md
- AppLock
- UnconfirmedRenderingTests
- 13-app-icon-matches-the-design.md
- Double
- String
- TimeInterval
- TerminalColor
- ScreenHeader
- StaticString
- UInt
- FontSettingsView
- State
- SSHKey
- AppTheme
- UInt8
- Content
- UIKit
- KnownHostStore
- TerminalCell
- ProfileStoreTests.swift
- UIColor
- MuxiApp
- ConnectionProfile

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 93 edges
2. `TerminalBuffer` - 77 edges
3. `TerminalSession` - 69 edges
4. `TerminalTheme` - 49 edges
5. `VTParser` - 46 edges
6. `SSHKeyStore` - 43 edges
7. `SFTPClient` - 35 edges
8. `FakeTransport` - 35 edges
9. `FileTransfer` - 28 edges
10. `ProfileStore` - 27 edges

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

## Communities (160 total, 81 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.13
Nodes (11): TerminalSnapshot, TimeInterval, UInt8, Void, TerminalView, Timer, UIKeyboardAppearance, UIKeyInput (+3 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.12
Nodes (13): AnyObject, Error, Int, String, UInt8, TerminalTransport, TerminalWindowSize, TransportEvent (+5 more)

### Community 3 - "Key"
Cohesion: 0.06
Nodes (28): Key, control, deleteForward, down, end, enter, escape, function (+20 more)

### Community 4 - "VTParser"
Cohesion: 0.16
Nodes (12): FakeTransport, AsyncStream, Error, String, UInt8, Bool, Duration, StaticString (+4 more)

### Community 5 - "VTParserTests"
Cohesion: 0.24
Nodes (7): ProfileStore, Bool, ConnectionProfile, IndexSet, String, UserDefaults, UUID

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.22
Nodes (13): Decoder, ConnectionProfile, CredentialKind, agent, password, privateKey, Bool, Int (+5 more)

### Community 8 - "support.js"
Cohesion: 0.07
Nodes (52): boot(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory(), createExternalModules() (+44 more)

### Community 9 - "SSHTransport.swift"
Cohesion: 0.35
Nodes (5): Data, Any, Bool, Curve25519, UUID

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "State"
Cohesion: 0.17
Nodes (12): EdgeInsets, Font, Content, RunbookEditorView, SnippetsView, Void, DesignCard, ProfileStore (+4 more)

### Community 13 - "SSHTransport"
Cohesion: 0.08
Nodes (27): CGPoint, Character, DesignIcon, Element, circle, path, roundedRect, Glyph (+19 more)

### Community 14 - "TerminalSession"
Cohesion: 0.14
Nodes (13): Codable, LocalizedError, OpenSSHPrivateKey, SSHKeyStoreError, encrypted, keychain, missing, presenceRefused (+5 more)

### Community 15 - "TerminalTheme"
Cohesion: 0.21
Nodes (6): Hashable, BackgroundFillKey, TerminalColor, UIColor, TextAttributesKey, NSAttributedString

### Community 18 - "ios-frame.jsx"
Cohesion: 0.22
Nodes (6): HomeView, Binding, Bool, ConnectionProfile, SessionStore, ConnectionProfile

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
Cohesion: 0.16
Nodes (14): Color, SessionCard, Configuration, LocalizedStringKey, ProfileRow, ConnectionProfile, SettingsView, Binding (+6 more)

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.33
Nodes (5): Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.33
Nodes (5): Comments, Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.23
Nodes (12): FileListView, FileLocation, FileRow, FilesView, Bool, ConnectionProfile, String, UUID (+4 more)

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
Cohesion: 0.23
Nodes (4): CryptoKit, Muxi, ConnectionProfile, XCTest

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.28
Nodes (6): Bool, Int, TerminalBuffer, UInt32, UInt8, VTParser

### Community 55 - "ProfileStore"
Cohesion: 0.12
Nodes (9): CFDictionary, CFTypeRef, SSHKeyStore, ProfileStoreTests, SSHKeyStoreTests, String, UserDefaults, OSStatus (+1 more)

### Community 56 - "FailureView"
Cohesion: 0.11
Nodes (7): ArraySlice, IndexSet, Int, PreviewLine, TerminalCell, UnicodeScalar, TerminalSnapshot

### Community 57 - "HomeView"
Cohesion: 0.14
Nodes (13): 0. 给 Claude Design 的一句话任务, 1. Muxi 是什么（v1 未决项，已回答）, 2. 真正的成因（v1 第 3 节作废）, 3. 已锁定的决策（v1 保留，不再讨论）, 4.1 直接治塑料感的, 4.2 新的硬约束, 4.3 Muxi 的具体着陆点, 4. 本轮的重点：iOS 27（用户明确要求加重） (+5 more)

### Community 58 - "SessionFailure"
Cohesion: 0.13
Nodes (15): Kind, authentication, hostKeyChanged, other, terminalRefused, SessionFailure, SessionState, connected (+7 more)

### Community 59 - "HomeView"
Cohesion: 0.09
Nodes (33): Bool, ButtonStyle, Configuration, Content, Date, Double, Glass, Locale (+25 more)

### Community 60 - "ProfileEditorView"
Cohesion: 0.25
Nodes (8): Bool, CGFloat, TerminalFontFace, ibmPlexMono, jetBrainsMono, spaceMono, system, UIFont

### Community 61 - "TerminalScreen.swift"
Cohesion: 0.06
Nodes (38): Equatable, Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString, TerminalBuffer, UInt8 (+30 more)

### Community 62 - "SessionState"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 64 - "AIDrawer"
Cohesion: 0.27
Nodes (20): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+12 more)

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 66 - "SessionStore"
Cohesion: 0.21
Nodes (8): Comparable, CellPosition, CellRange, String, Any, Bool, String, Selector

### Community 82 - "TerminalSession"
Cohesion: 0.49
Nodes (4): SSHKeyImportTests, Curve25519, String, UInt8

### Community 83 - "PrivateKeyAuthenticationDelegate"
Cohesion: 0.17
Nodes (7): CGContext, ClosedRange, CGFloat, CGRect, IndexSet, Int, Int

### Community 84 - "CellPosition"
Cohesion: 0.25
Nodes (7): App 图标.dc.html, AppIcon.icon, Muxi 终端.dc.html, 已删除, 材质规格的三条硬约束, 目录, 资源目录

### Community 85 - "TextAttributesKey"
Cohesion: 0.22
Nodes (4): chinese, StringCatalogueTests, Any, String

### Community 86 - ".sendMouse"
Cohesion: 0.54
Nodes (3): Set, UIEvent, UITouch

### Community 87 - "CodingKeys"
Cohesion: 0.50
Nodes (3): Icon Composer 用图层（SVG，1024×1024）, 建议图层顺序（自下而上）, 注意

### Community 89 - ".init"
Cohesion: 0.29
Nodes (5): StaticString, TerminalSignposts, UIPress, OSSignpostID, UIPressesEvent

### Community 92 - "TerminalHostView"
Cohesion: 0.31
Nodes (4): Bool, Context, TerminalHostView, UIViewRepresentable

### Community 101 - "SSHKey"
Cohesion: 0.17
Nodes (12): CaseIterable, Identifiable, Page, modifiers, navigation, snippets, tmux, AppLanguage (+4 more)

### Community 102 - "CodingKeys"
Cohesion: 0.13
Nodes (15): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, keyID (+7 more)

### Community 103 - "TerminalSnapshot"
Cohesion: 0.38
Nodes (3): NSCoder, UILongPressGestureRecognizer, UIPanGestureRecognizer

### Community 104 - "ProfileStore"
Cohesion: 0.22
Nodes (5): Foundation, NIOCore, NIOPosix, NIOSSH, os

### Community 105 - "Identifiable"
Cohesion: 0.19
Nodes (11): AppTab, files, sessions, settings, snippets, RootTabView, SettingsRoute, font (+3 more)

### Community 106 - "Runbook"
Cohesion: 0.20
Nodes (8): Runbook, RunbookStore, Bool, String, UserDefaults, RunbookStoreTests, String, UserDefaults

### Community 107 - "TerminalFontFace"
Cohesion: 0.29
Nodes (6): Answered from CONTEXT.md, Not done, Second defect: the day card shadow is roughly four times too large, The finding, What was changed, Why the interface reads as plastic on a device

### Community 108 - "main.swift"
Cohesion: 0.20
Nodes (5): AppLanguage, EnvironmentKey, LanguageMetricsKey, LanguageMetricsTests, XCTestCase

### Community 109 - "VTParserTests"
Cohesion: 0.10
Nodes (8): MouseTrackingMode, Bool, String, TerminalBuffer, Int, String, TerminalSnapshot, VTParserTests

### Community 110 - ".put"
Cohesion: 0.80
Nodes (4): IOSDevice(), Keyboard(), StatusBar(), svg()

### Community 112 - "SessionPreview"
Cohesion: 0.25
Nodes (7): DevelopmentPassword, SessionPreview, AttributedString, CGFloat, PreviewLine, String, UIColor

### Community 115 - "SessionPreview"
Cohesion: 0.36
Nodes (4): Reader, String, UInt32, UInt8

### Community 118 - "Moving the interface onto system materials"
Cohesion: 0.29
Nodes (6): Moving the interface onto system materials, Problem Statement, Solution, Source of truth, Verification, What is not in scope

### Community 119 - "ConnectingView"
Cohesion: 0.08
Nodes (23): App, AIDrawer, Bool, UInt8, Void, ConnectingView, String, Void (+15 more)

### Community 122 - "LatencyBars"
Cohesion: 0.17
Nodes (7): CGFloat, UIColor, UInt32, TerminalThemeTests, StaticString, TerminalColor, UInt

### Community 137 - "AppLock"
Cohesion: 0.06
Nodes (50): CheckedContinuation, SFTPAttributes, SFTPClient, SFTPError, disconnected, malformedPacket, status, subsystemRefused (+42 more)

### Community 138 - "UnconfirmedRenderingTests"
Cohesion: 0.20
Nodes (7): Bool, StaticString, TerminalSnapshot, UIColor, UInt, UInt8, UnconfirmedRenderingTests

### Community 144 - "ScreenHeader"
Cohesion: 0.50
Nodes (3): CellSnapshotMode, ScrollbackSnapshotMode, TerminalSnapshot

### Community 147 - "FontSettingsView"
Cohesion: 0.31
Nodes (6): AttributedString, FontSample, FontSettingsView, TerminalFontFace, TerminalTheme, UIColor

### Community 148 - "State"
Cohesion: 0.25
Nodes (7): State, csi, escape, escapeIntermediate, ground, osc, oscEscape

### Community 149 - "SSHKey"
Cohesion: 0.48
Nodes (3): KnownHostsView, String, SSHKey

### Community 150 - "AppTheme"
Cohesion: 0.40
Nodes (5): ColorScheme, AppTheme, day, night, system

### Community 151 - "UInt8"
Cohesion: 0.25
Nodes (9): KeyButtonStyle, KeyToolbar, Binding, Bool, CGFloat, UIColor, UInt8, Void (+1 more)

### Community 152 - "Content"
Cohesion: 0.11
Nodes (18): ConnectionProfile, Action, dismiss, editProfile, retry, FailureView, Void, Observing (+10 more)

### Community 154 - "KnownHostStore"
Cohesion: 0.06
Nodes (31): FileHandle, LAPolicy, LocalAuthentication, AppLock, LockScreenView, Bool, String, Void (+23 more)

### Community 162 - "MuxiApp"
Cohesion: 0.11
Nodes (13): ConnectionProfile, Date, Double, Duration, Int, Never, PreviewLine, Task (+5 more)

### Community 183 - "ConnectionProfile"
Cohesion: 0.29
Nodes (8): EnvironmentPair, ProfileEditorView, Binding, Bool, ConnectionProfile, String, Void, UIKeyboardType

## Knowledge Gaps
- **357 isolated node(s):** `retry`, `editProfile`, `filled`, `bordered`, `warn` (+352 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **81 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TerminalSession` connect `MuxiApp` to `TerminalView`, `.begin`, `VTParser`, `SSHKey`, `KnownHostStore`, `Runbook`, `ios-frame.jsx`, `ConnectingView`, `Content`, `SessionStoreTests`, `SessionFailure`, `State`, `TerminalHostView`, `TerminalScreen.swift`?**
  _High betweenness centrality (0.099) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `MuxiApp`, `SessionStore`, `.begin`, `VTParser`, `TerminalSnapshot`, `ProfileEditorView`, `TerminalTheme`, `PrivateKeyAuthenticationDelegate`, `.sendMouse`, `.init`, `TerminalCell`, `TerminalHostView`?**
  _High betweenness centrality (0.085) - this node is a cross-community bridge._
- **Why does `TerminalTheme` connect `ConnectingView` to `UIKit`, `LatencyBars`, `Identifiable`, `HomeView`, `State`, `.connect`, `SessionPreview`, `ios-frame.jsx`, `PrivateKeyAuthenticationDelegate`, `SSHKey`, `AppTheme`, `UInt8`, `Content`, `ConnectionProfile`, `KnownHostStore`, `State`, `TerminalScreen.swift`?**
  _High betweenness centrality (0.067) - this node is a cross-community bridge._
- **Are the 30 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 30 INFERRED edges - model-reasoned connections that need verification._
- **Are the 3 inferred relationships involving `TerminalSession` (e.g. with `TerminalWindowSize` and `.makeStore()`) actually correct?**
  _`TerminalSession` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `TerminalTheme` (e.g. with `.draw()` and `.drawCursor()`) actually correct?**
  _`TerminalTheme` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 25 inferred relationships involving `VTParser` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`VTParser` has 25 INFERRED edges - model-reasoned connections that need verification._