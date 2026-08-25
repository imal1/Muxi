# Graph Report - Muxi  (2026-08-25)

## Corpus Check
- 169 files · ~143,174 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1897 nodes · 3792 edges · 180 communities (94 shown, 86 thin omitted)
- Extraction: 92% EXTRACTED · 8% INFERRED · 0% AMBIGUOUS · INFERRED: 322 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `61e4af45`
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
- Identifiable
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
- SessionGridView
- FailureView
- HomeView
- .put
- Moving the interface onto system materials
- ConnectingView
- FontSettingsView
- SessionStoreTests
- LatencyBars
- TerminalCellTests
- RunbookBar
- UUID
- 01 — Raise the deployment floor to iOS 26
- 02 — Give the specular highlight its second rim
- 03-tab-bar-on-the-system-material.md
- 04-screen-header-on-the-navigation-bar.md
- 05-ai-drawer-as-a-sheet.md
- 06-session-grid-as-a-sheet.md
- 07-buttons-on-the-system-glass-style.md
- 08-key-toolbar-base-on-glass.md
- 09-decide-the-card-and-the-hairline.md
- CGFloat
- 12-guard-the-invariant-in-tests.md
- AppLock
- UnconfirmedRenderingTests
- 13-app-icon-matches-the-design.md
- Configuration
- CellSnapshotMode
- .init
- AppTheme
- .testARunbookWritesOneStepPerAdvance
- AttributedString
- PreviewLine
- String
- State
- String
- FailureView
- UInt8
- Content
- .resolve
- DesignButtonStyle
- FontSettingsView
- .apply
- SFTPConnection
- SSHTransportError
- UIColor
- .init
- Style
- MuxiApp
- TerminalCell
- ProfileRow
- URL
- UUID
- SFTPPacketType
- AppLock
- AttributedString
- PreviewLine
- UIColor
- Locale
- LocalizedStringKey
- Color
- ProfileStoreTests.swift
- Any
- KnownHostsView
- .takeDirtySnapshot
- ConnectionProfile

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 93 edges
2. `TerminalBuffer` - 77 edges
3. `TerminalSession` - 66 edges
4. `VTParser` - 46 edges
5. `SSHKeyStore` - 43 edges
6. `SFTPClient` - 39 edges
7. `TerminalTheme` - 38 edges
8. `FakeTransport` - 35 edges
9. `FileTransfer` - 33 edges
10. `SwiftUI` - 26 edges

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

## Communities (180 total, 86 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.11
Nodes (14): TerminalColor, TimeInterval, UIColor, UInt8, Void, TerminalView, TextAttributesKey, NSAttributedString (+6 more)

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
Cohesion: 0.15
Nodes (9): ProfileStore, Bool, ConnectionProfile, IndexSet, String, UserDefaults, UUID, ProfileStoreTests (+1 more)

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
Cohesion: 0.20
Nodes (16): CFDictionary, CFTypeRef, Codable, Data, SSHKey, SSHKeyStore, keychain, StoredKey (+8 more)

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "State"
Cohesion: 0.16
Nodes (14): KnownHost, KnownHostsAuthenticationDelegate, KnownHostStore, EventLoopPromise, Int, NIOSSHPublicKey, String, UserDefaults (+6 more)

### Community 13 - "SSHTransport"
Cohesion: 0.07
Nodes (32): CGPoint, Character, DesignIcon, Element, circle, path, roundedRect, Glyph (+24 more)

### Community 14 - "TerminalSession"
Cohesion: 0.18
Nodes (11): OpenSSHPrivateKey, Reader, SSHKeyStoreError, encrypted, missing, presenceRefused, unreadable, unsupportedType (+3 more)

### Community 15 - "TerminalTheme"
Cohesion: 0.11
Nodes (19): Direction, download, upload, FilesStore, FileTransfer, State, finished, interrupted (+11 more)

### Community 18 - "ios-frame.jsx"
Cohesion: 0.19
Nodes (10): CGContext, ClosedRange, Comparable, BackgroundFillKey, CellPosition, CellRange, ArraySlice, Bool (+2 more)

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

### Community 27 - "Identifiable"
Cohesion: 0.18
Nodes (11): CaseIterable, Identifiable, Locale, AppLanguage, chinese, english, LaunchDestination, sessions (+3 more)

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.33
Nodes (5): Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.33
Nodes (5): Comments, Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.17
Nodes (17): FileTransfer, FileListView, FileLocation, FileRow, FilesView, Bool, ConnectionProfile, ProfileStore (+9 more)

### Community 46 - "Muxi"
Cohesion: 0.11
Nodes (16): Input, Latency Budget, Muxi Architecture, Non-Goals, Parser And Buffer, Performance Model, Rendering, Scrollback (+8 more)

### Community 47 - "MuxiApp"
Cohesion: 0.14
Nodes (13): 0. 给 Claude Design 的一句话任务, 1. Muxi 是什么（v1 未决项，已回答）, 2. 真正的成因（v1 第 3 节作废）, 3. 已锁定的决策（v1 保留，不再讨论）, 4.1 直接治塑料感的, 4.2 新的硬约束, 4.3 Muxi 的具体着陆点, 4. 本轮的重点：iOS 27（用户明确要求加重） (+5 more)

### Community 48 - "TerminalCell"
Cohesion: 0.20
Nodes (11): ChannelHandlerContext, ChannelInboundHandler, CollectedOutput, SSHInboundHandler, Bool, Error, String, UInt8 (+3 more)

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
Nodes (5): CryptoKit, Muxi, ConnectionProfile, UIKit, XCTest

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.28
Nodes (6): Bool, Int, TerminalBuffer, UInt32, UInt8, VTParser

### Community 56 - "FailureView"
Cohesion: 0.11
Nodes (5): IndexSet, Int, PreviewLine, TerminalCell, TerminalSnapshot

### Community 57 - "HomeView"
Cohesion: 0.14
Nodes (13): 0. 给 Claude Design 的一句话任务, 1. Muxi 是什么（v1 未决项，已回答）, 2. 真正的成因（v1 第 3 节作废）, 3. 已锁定的决策（v1 保留，不再讨论）, 4.1 直接治塑料感的, 4.2 新的硬约束, 4.3 Muxi 的具体着陆点, 4. 本轮的重点：iOS 27（用户明确要求加重） (+5 more)

### Community 58 - "SessionFailure"
Cohesion: 0.14
Nodes (14): Kind, authentication, hostKeyChanged, other, terminalRefused, SessionFailure, SessionState, connected (+6 more)

### Community 59 - "HomeView"
Cohesion: 0.16
Nodes (23): EdgeInsets, BlinkingCaret, DesignCard, DesignChip, DesignHairline, DesignRow, DesignSegmentedControl, EnvironmentValues (+15 more)

### Community 60 - "ProfileEditorView"
Cohesion: 0.15
Nodes (12): 1. 先读这些，不要凭印象, 2. 当前设计状态（代码侧）, 3.1 设计稿本身有问题，代码是对的, 3.2 代码有意偏离设计，按用户指令, 3.3 已知未闭合, 3. 代码与设计不符的地方（按「谁对」分类）, 4. 用户的硬性要求（不要重新讨论）, 5. 建议调用的 skill (+4 more)

### Community 62 - "SessionState"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "MouseTrackingMode"
Cohesion: 0.33
Nodes (3): SessionStore, ConnectionProfile, ObservableObject

### Community 64 - "AIDrawer"
Cohesion: 0.27
Nodes (20): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+12 more)

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 66 - "SessionStore"
Cohesion: 0.29
Nodes (4): String, Any, String, Selector

### Community 82 - "TerminalSession"
Cohesion: 0.42
Nodes (4): SSHKeyImportTests, Curve25519, String, UInt8

### Community 83 - "PrivateKeyAuthenticationDelegate"
Cohesion: 0.13
Nodes (15): CodingKey, CodingKeys, attachesTmux, credential, environment, host, id, keyID (+7 more)

### Community 84 - "CellPosition"
Cohesion: 0.20
Nodes (9): 2026-08-25：欢迎页（welcome）, 2026-08-25：设计稿追平已定案的交互, App 图标.dc.html, AppIcon.icon, Muxi 终端.dc.html, 已删除, 材质规格的三条硬约束, 目录 (+1 more)

### Community 85 - "TextAttributesKey"
Cohesion: 0.29
Nodes (3): Any, StringCatalogueTests, String

### Community 86 - ".sendMouse"
Cohesion: 0.54
Nodes (3): Set, UIEvent, UITouch

### Community 87 - "CodingKeys"
Cohesion: 0.15
Nodes (12): 1. 先读这些，不要凭印象, 2. 当前设计状态（代码侧）, 3.1 设计稿本身有问题，代码是对的, 3.2 代码有意偏离设计，按用户指令, 3.3 已知未闭合, 3. 代码与设计不符的地方（按「谁对」分类）, 4. 用户的硬性要求（不要重新讨论）, 5. 建议调用的 skill (+4 more)

### Community 89 - ".init"
Cohesion: 0.11
Nodes (25): Color, DesignIcon, Configuration, RunbookEditorView, SnippetsView, ProfileStore, RunbookStore, SessionStore (+17 more)

### Community 92 - "TerminalHostView"
Cohesion: 0.31
Nodes (4): Bool, Context, TerminalHostView, UIViewRepresentable

### Community 101 - "SSHKey"
Cohesion: 0.16
Nodes (7): TerminalColor, CGFloat, StaticString, UIColor, UInt, UInt32, TerminalThemeTests

### Community 102 - "CodingKeys"
Cohesion: 0.06
Nodes (37): Equatable, Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString, TerminalBuffer, TerminalEngine (+29 more)

### Community 103 - "TerminalSnapshot"
Cohesion: 0.24
Nodes (4): IndexSet, NSCoder, UILongPressGestureRecognizer, UIPanGestureRecognizer

### Community 104 - "ProfileStore"
Cohesion: 0.12
Nodes (19): LocalizedError, SFTPAttributes, SFTPEntry, SFTPError, disconnected, malformedPacket, status, subsystemRefused (+11 more)

### Community 105 - "Identifiable"
Cohesion: 0.33
Nodes (6): NewSessionPicker, SessionGridView, SessionTile, Bool, ConnectionProfile, Void

### Community 106 - "Runbook"
Cohesion: 0.20
Nodes (8): Runbook, RunbookStore, Bool, String, UserDefaults, RunbookStoreTests, String, UserDefaults

### Community 107 - "TerminalFontFace"
Cohesion: 0.29
Nodes (6): Answered from CONTEXT.md, Not done, Second defect: the day card shadow is roughly four times too large, The finding, What was changed, Why the interface reads as plastic on a device

### Community 108 - "main.swift"
Cohesion: 0.22
Nodes (4): EnvironmentKey, LanguageMetricsKey, LanguageMetricsTests, XCTestCase

### Community 109 - "VTParserTests"
Cohesion: 0.12
Nodes (8): MouseTrackingMode, Bool, String, TerminalBuffer, Int, String, TerminalSnapshot, VTParserTests

### Community 110 - ".put"
Cohesion: 0.80
Nodes (4): IOSDevice(), Keyboard(), StatusBar(), svg()

### Community 111 - "DesignButtonStyle"
Cohesion: 0.21
Nodes (8): SSHTransport, credentialUnsupported, Any, AsyncStream, Channel, ConnectionProfile, EventLoopGroup, NIOSSHClientUserAuthenticationDelegate

### Community 112 - "SessionPreview"
Cohesion: 0.12
Nodes (16): Hashable, AppTab, files, search, sessions, snippets, RootTabView, SettingsRoute (+8 more)

### Community 113 - ".resolve"
Cohesion: 0.22
Nodes (8): Bool, CGFloat, TerminalFontFace, ibmPlexMono, jetBrainsMono, spaceMono, system, UIFont

### Community 114 - "SessionGridView"
Cohesion: 0.19
Nodes (7): StaticString, TerminalSignposts, UInt8, CGRect, UIPress, OSSignpostID, UIPressesEvent

### Community 115 - "FailureView"
Cohesion: 0.23
Nodes (11): EnvironmentValues, PullToWelcome, PullToWelcomeRow, Binding, Bool, CGFloat, Content, TerminalTheme (+3 more)

### Community 117 - ".put"
Cohesion: 0.09
Nodes (16): App, FilesStore, AIDrawer, Bool, UInt8, Void, ConnectingView, String (+8 more)

### Community 118 - "Moving the interface onto system materials"
Cohesion: 0.29
Nodes (6): Moving the interface onto system materials, Problem Statement, Solution, Source of truth, Verification, What is not in scope

### Community 119 - "ConnectingView"
Cohesion: 0.25
Nodes (7): A front door above the tab bar, Decisions taken before the tickets were written, Problem Statement, Solution, Source of truth, Verification, What is not in scope

### Community 120 - "FontSettingsView"
Cohesion: 0.22
Nodes (5): Foundation, NIOCore, NIOPosix, NIOSSH, os

### Community 122 - "LatencyBars"
Cohesion: 0.13
Nodes (17): AttributedString, DevelopmentPassword, HomeView, SessionCard, SessionPreview, Binding, Bool, CGFloat (+9 more)

### Community 123 - "TerminalCellTests"
Cohesion: 0.18
Nodes (10): CheckedContinuation, FileHandle, Task, SFTPClient, status, names, Error, String (+2 more)

### Community 131 - "06-session-grid-as-a-sheet.md"
Cohesion: 0.50
Nodes (3): 06 — Present the session grid as a system sheet, From the device look, Notes from the build

### Community 137 - "AppLock"
Cohesion: 0.15
Nodes (12): SFTPWriter, FileTransferTests, Int, UInt8, URL, SFTPClientTests, Entry, SFTPHost (+4 more)

### Community 138 - "UnconfirmedRenderingTests"
Cohesion: 0.22
Nodes (8): Bool, Int, StaticString, TerminalSnapshot, UIColor, UInt, UInt8, UnconfirmedRenderingTests

### Community 141 - "CellSnapshotMode"
Cohesion: 0.16
Nodes (10): LocalizedStringKey, SettingsView, Binding, Bool, Content, String, TerminalTheme, Text (+2 more)

### Community 143 - "AppTheme"
Cohesion: 0.33
Nodes (5): ColorScheme, AppTheme, day, night, system

### Community 148 - "State"
Cohesion: 0.25
Nodes (7): State, csi, escape, escapeIntermediate, ground, osc, oscEscape

### Community 150 - "FailureView"
Cohesion: 0.22
Nodes (7): Action, dismiss, editProfile, retry, FailureView, ConnectionProfile, Void

### Community 151 - "UInt8"
Cohesion: 0.19
Nodes (12): KeyToolbar, Page, modifiers, navigation, snippets, tmux, Binding, Bool (+4 more)

### Community 152 - "Content"
Cohesion: 0.22
Nodes (10): Observing, RunbookBar, Binding, Bool, ConnectionProfile, Content, Int, Void (+2 more)

### Community 153 - ".resolve"
Cohesion: 0.22
Nodes (6): Error, URL, Int, SSHTransportResolutionTests, Result, SocketAddress

### Community 154 - "DesignButtonStyle"
Cohesion: 0.28
Nodes (8): ButtonStyle, Glass, DesignButtonStyle, Kind, primary, secondary, StyledLabel, Configuration

### Community 155 - "FontSettingsView"
Cohesion: 0.39
Nodes (5): FontSample, FontSettingsView, AttributedString, String, UIColor

### Community 157 - "SFTPConnection"
Cohesion: 0.29
Nodes (5): SFTPConnection, Channel, ConnectionProfile, EventLoopGroup, UInt8

### Community 158 - "SSHTransportError"
Cohesion: 0.29
Nodes (7): SSHTransportError, execRefused, hostKeyChanged, keyMissing, notConnected, pseudoTerminalRefused, shellRefused

### Community 159 - "UIColor"
Cohesion: 0.50
Nodes (3): CGFloat, UIColor, UInt32

### Community 161 - "Style"
Cohesion: 0.50
Nodes (4): Style, bordered, filled, warn

### Community 162 - "MuxiApp"
Cohesion: 0.10
Nodes (14): ConnectionProfile, Date, Double, Duration, Int, Never, PreviewLine, String (+6 more)

### Community 167 - "SFTPPacketType"
Cohesion: 0.13
Nodes (15): SFTPPacketType, attributes, close, data, handle, initialise, name, open (+7 more)

### Community 168 - "AppLock"
Cohesion: 0.20
Nodes (7): LAPolicy, LocalAuthentication, AppLock, LockScreenView, Bool, String, Void

### Community 180 - "KnownHostsView"
Cohesion: 0.22
Nodes (8): Font, KeyButtonStyle, UIColor, KnownHostsView, String, LocalizedStringKey, Design, Text

### Community 181 - ".takeDirtySnapshot"
Cohesion: 0.50
Nodes (3): CellSnapshotMode, ScrollbackSnapshotMode, TerminalSnapshot

### Community 183 - "ConnectionProfile"
Cohesion: 0.29
Nodes (8): EnvironmentPair, ProfileEditorView, Binding, Bool, ConnectionProfile, String, Void, UIKeyboardType

## Knowledge Gaps
- **398 isolated node(s):** `01 — The layer and the launch destination`, `02 — The front door's content`, `03 — The bottom-right control`, `04 — Pull down to the front door`, `05 — One way into settings` (+393 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **86 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TerminalSession` connect `MuxiApp` to `TerminalView`, `.begin`, `VTParser`, `CodingKeys`, `Identifiable`, `Runbook`, `UnconfirmedRenderingTests`, `.put`, `Content`, `SessionStoreTests`, `SessionFailure`, `Identifiable`, `TerminalHostView`, `MouseTrackingMode`?**
  _High betweenness centrality (0.096) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `MuxiApp`, `SessionStore`, `TerminalCell`, `.begin`, `TerminalSnapshot`, `UnconfirmedRenderingTests`, `.resolve`, `ios-frame.jsx`, `SessionGridView`, `.apply`, `.sendMouse`, `TerminalHostView`?**
  _High betweenness centrality (0.056) - this node is a cross-community bridge._
- **Why does `TerminalTheme` connect `HomeView` to `ProfileRow`, `SSHKey`, `CodingKeys`, `AppLock`, `Identifiable`, `AppTheme`, `SessionGridView`, `KnownHostsView`, `.put`, `FailureView`, `UInt8`, `Content`, `ConnectionProfile`, `DesignButtonStyle`, `FontSettingsView`, `UIColor`?**
  _High betweenness centrality (0.051) - this node is a cross-community bridge._
- **Are the 30 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 30 INFERRED edges - model-reasoned connections that need verification._
- **Are the 3 inferred relationships involving `TerminalSession` (e.g. with `TerminalWindowSize` and `.makeStore()`) actually correct?**
  _`TerminalSession` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Are the 25 inferred relationships involving `VTParser` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`VTParser` has 25 INFERRED edges - model-reasoned connections that need verification._
- **What connects `01 — The layer and the launch destination`, `02 — The front door's content`, `03 — The bottom-right control` to the rest of the system?**
  _398 weakly-connected nodes found - possible documentation gaps or missing edges._