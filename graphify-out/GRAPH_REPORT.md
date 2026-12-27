# Graph Report - Muxi  (2026-12-27)

## Corpus Check
- 191 files · ~232,938 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 4 file(s) not represented in the graph (top: (none) 3, .xcstrings 1)

## Summary
- 2454 nodes · 5797 edges · 155 communities (97 shown, 58 thin omitted)
- Extraction: 82% EXTRACTED · 18% INFERRED · 0% AMBIGUOUS · INFERRED: 1046 edges (avg confidence: 0.87)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `2cfd9c43`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- TerminalView
- Muxi Performance Baseline Design
- TransportEvent
- .bytes
- .connect
- check.sh
- KeyButtonStyle
- support.js
- .privateKey
- Muxi
- Implementation Decisions
- KnownHostStore
- .path
- .ed25519Seed
- FileTransfer
- test_verify_tests.py
- Package.swift
- SFTPReader
- Memory Maintenance
- CODING AGENTS: READ THIS FIRST
- AGENTS.md
- Agent skills
- Mosh wraps the SSH Transport rather than sitting beside it, and is deferred
- TerminalCell
- ProfileStore
- String
- Identifiable
- Session reports "connected" even when the Host refuses a PTY or shell
- TerminalBuffer
- TerminalCellTests
- SSHTransport
- DesignChip
- Key
- Key
- main.swift
- 07 — Survive a brief trip to another app, and reconnect deliberately after a long one
- TerminalBufferTests
- MouseAction
- 10 — Show establishment Stage by Stage, and stop reporting success that did not happen
- 11 — Turn a failed connection into a next action
- 12 — Settings for appearance, terminal and keyboard
- 13 — Choose the terminal font and size, with a live sample
- 14 — Show the Hosts whose keys have been trusted
- 15 — A drawer that types into the shell for you
- SFTPEntry
- LatencyBars
- Handoff — Muxi iOS UI「塑料感」重设计（v2，可直接投给 Claude Design）
- .openConnection
- Implementation Slices
- AppTheme
- Landing the visual design the interface was built from
- Solution
- XCTest
- VTParser
- SSHKeyStoreTests
- Int
- Handoff — Muxi iOS UI「塑料感」重设计（v2，可直接投给 Claude Design）
- SFTPResponse
- DesignButtonStyle
- SFTPProtocolTests
- String
- Domain Docs
- SessionStore
- SSHTransportError
- TerminalControlTests
- .apply
- Equatable
- triage-labels.md
- .write
- TerminalSnapshot
- .start
- SSHKeyStore
- Muxi Architecture
- 07 — Bring the AI drawer to the design
- DesignIcon
- 09 — Add the navigation and tmux pages to the key toolbar
- ConnectingView
- SessionFailure
- 02 — Backfill every remaining screen into the string catalogue
- TerminalCell
- Muxi
- SSHKeyImportTests
- CodingKeys
- 资源目录
- StringCatalogueTests
- SFTPConnection
- MouseTrackingMode
- SettingsView
- Muxi Performance
- Text
- TerminalHostView
- Risks And Tradeoffs
- Milestones
- Phases
- TerminalCellFlags
- MouseTrackingMode
- TerminalThemeTests
- Sendable
- Page
- RootView
- TerminalTheme
- Runbook
- Why the interface reads as plastic on a device
- LanguageMetricsTests
- VTParserTests
- Keyboard
- AppTab
- Hashable
- WelcomeView
- RunbookEditorView
- PullToWelcome
- FontSettingsView
- Moving the interface onto system materials
- Muxi Performance Baseline Implementation Plan
- Foundation
- FakeTransport
- Icon Composer 用图层（SVG，1024×1024）
- SFTPClient
- XCTestCase
- RunbookStoreTests
- 01 — Raise the deployment floor to iOS 26
- 02 — Give the specular highlight its second rim
- 10 — Put what survived onto the material tokens
- 11 — Delete the depth tokens nothing reads any more
- test.sh
- 06 — Present the session grid as a system sheet
- SessionStoreTests
- 08 — Put the key toolbar's base on glass, and leave the keys off it
- 05 — Save Profiles and list them on the home screen
- Comments
- SFTPHost
- .testUnconfirmedCellsDrawInPredictAndRevertWhenTheFlagClears
- 13-app-icon-matches-the-design.md
- MuxiUITests
- Int
- SwiftUI
- 03-the-bottom-right-control.md
- View
- 06-correct-the-design-index.md
- KeyToolbar
- TerminalScreen
- TerminalFontFace
- SSHKeyStoreError
- TerminalSession
- SFTPPacketType
- ConnectionProfile
- ProfileEditorView

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 117 edges
2. `TerminalSession` - 83 edges
3. `TerminalTheme` - 74 edges
4. `ConnectionProfile` - 65 edges
5. `Text` - 58 edges
6. `SSHKeyStore` - 54 edges
7. `TerminalBuffer` - 52 edges
8. `TerminalBuffer` - 46 edges
9. `ProfileStore` - 42 edges
10. `FileTransfer` - 40 edges

## Surprising Connections (you probably didn't know these)
- `Consequences` --references--> `HomeView`  [INFERRED]
  docs/adr/0007-a-front-door-above-the-tab-bar.md → Muxi/App/HomeView.swift
- `Problem Statement` --references--> `RootTabView`  [INFERRED]
  .scratch/welcome/spec.md → Muxi/App/RootTabView.swift
- `Comments` --references--> `ProfileStore`  [INFERRED]
  .scratch/design-landing/issues/05-persist-profiles-and-host-list.md → Muxi/Session/ProfileStore.swift
- `M1 — Foundations` --references--> `SessionStore`  [INFERRED]
  .scratch/design-v2/spec.md → Muxi/Session/SessionStore.swift
- `Slice 3: Performance Documentation` --references--> `TerminalEngine`  [INFERRED]
  docs/superpowers/plans/2026-06-30-performance-baseline-implementation-plan.md → Muxi/Session/TerminalEngine.swift

## Import Cycles
- None detected.

## Communities (155 total, 58 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.06
Nodes (18): Consequences, The key toolbar takes layout space instead of floating over the terminal, BackgroundFillKey, TerminalView, .autocapitalizationType, .autocorrectionType, .canBecomeFirstResponder, .fontFace (+10 more)

### Community 1 - "Muxi Performance Baseline Design"
Cohesion: 0.20
Nodes (9): Current Context, Engineering Baseline, Files And Directories, Goal, Implementation Defaults, Muxi Performance Baseline Design, Non-Goals, Recommended Approach (+1 more)

### Community 2 - "TransportEvent"
Cohesion: 0.14
Nodes (7): Consequences, Stages are reported as they complete, not declared up front, TransportEvent, connected, data, disconnected, stage

### Community 3 - ".bytes"
Cohesion: 0.18
Nodes (3): .prefixBytes, TerminalInputEncoder, TerminalInputEncoderTests

### Community 6 - "check.sh"
Cohesion: 0.28
Nodes (20): acquire_xcodegen_lock(), fail(), find_fallback_simulator_id(), find_simulator_id(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock() (+12 more)

### Community 8 - "support.js"
Cohesion: 0.06
Nodes (75): boot(), bundledBlob(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory() (+67 more)

### Community 11 - "Implementation Decisions"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "KnownHostStore"
Cohesion: 0.10
Nodes (13): KnownHost, .id, KnownHostsAuthenticationDelegate, KnownHostStore, .hosts, KnownHostStoreTests, 03 — Remember a Host's key on first connection and refuse it if it changes, Comments (+5 more)

### Community 13 - ".path"
Cohesion: 0.06
Nodes (26): CGPoint, Character, .isSeparator, .body, Element, circle, path, roundedRect (+18 more)

### Community 14 - ".ed25519Seed"
Cohesion: 0.29
Nodes (4): OpenSSHPrivateKey, Reader, 08 — Generate and import keys, and say so when one is old, Comments

### Community 15 - "FileTransfer"
Cohesion: 0.08
Nodes (15): Direction, download, upload, FilesStore, FileTransfer, .downloads, .fraction, .remaining (+7 more)

### Community 16 - "test_verify_tests.py"
Cohesion: 0.15
Nodes (6): bundle(), VerificationTests, cases(), verify_bundles(), visit(), verify_coverage()

### Community 18 - "SFTPReader"
Cohesion: 0.19
Nodes (5): SFTPAttributes, .isDirectory, SFTPReader, .isAtEnd, SFTPWriter

### Community 19 - "Memory Maintenance"
Cohesion: 0.33
Nodes (5): Add/update threshold, Discovery Model, Maintenance Actions, Memory Maintenance, Style

### Community 20 - "CODING AGENTS: READ THIS FIRST"
Cohesion: 0.40
Nodes (4): About the design files, Bundle contents, CODING AGENTS: READ THIS FIRST, What you should do — IMPORTANT

### Community 22 - "Agent skills"
Cohesion: 0.33
Nodes (5): Agent skills, Domain docs, graphify, Issue tracker, Triage labels

### Community 24 - "TerminalCell"
Cohesion: 0.11
Nodes (16): TerminalCell, .backgroundColor, .bold, .character, .foregroundColor, .isBlank, .unconfirmed, .unicodeScalar (+8 more)

### Community 25 - "ProfileStore"
Cohesion: 0.15
Nodes (5): .body, .shownProfiles, ProfileStore, ProfileStoreTests, 02 — The front door's content

### Community 27 - "Identifiable"
Cohesion: 0.13
Nodes (13): AppLanguage, english, .id, .label, .locale, .stored, LaunchDestination, .id (+5 more)

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.33
Nodes (5): Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 30 - "TerminalCellTests"
Cohesion: 0.18
Nodes (4): Optimizations Landed, TerminalCellTests, 01 — Shrink the terminal cell to eight bytes, Comments

### Community 32 - "DesignChip"
Cohesion: 0.09
Nodes (23): 4.3 Muxi 的具体着陆点, Action, editProfile, retry, FailureView, .log, .title, .knownHosts (+15 more)

### Community 33 - "Key"
Cohesion: 0.18
Nodes (7): HardwareKeyboardTests, Key, .charactersIgnoringModifiers, .keyCode, .modifierFlags, Press, .key

### Community 34 - "Key"
Cohesion: 0.13
Nodes (15): Key, control, deleteForward, down, end, escape, function, home (+7 more)

### Community 35 - "main.swift"
Cohesion: 0.25
Nodes (15): BenchResult, .bytesPerSecond, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload() (+7 more)

### Community 38 - "MouseAction"
Cohesion: 0.25
Nodes (5): MouseAction, drag, move, press, release

### Community 45 - "SFTPEntry"
Cohesion: 0.08
Nodes (15): FileListView, .pathRow, .transfers, FileLocation, FileRow, .isOwnerOnly, .meta, TransferCard (+7 more)

### Community 46 - "LatencyBars"
Cohesion: 0.13
Nodes (12): .body, SessionCard, .body, .divider, .tmuxLabel, LatencyBars, .body, .floorHeight (+4 more)

### Community 47 - "Handoff — Muxi iOS UI「塑料感」重设计（v2，可直接投给 Claude Design）"
Cohesion: 0.17
Nodes (11): 0. 给 Claude Design 的一句话任务, 1. Muxi 是什么（v1 未决项，已回答）, 2. 真正的成因（v1 第 3 节作废）, 3. 已锁定的决策（v1 保留，不再讨论）, 4.1 直接治塑料感的, 4.2 新的硬约束, 4. 本轮的重点：iOS 27（用户明确要求加重）, 5. 请求交付物 (+3 more)

### Community 48 - ".openConnection"
Cohesion: 0.11
Nodes (4): CollectedOutput, .text, SSHInboundHandler, TransportErrorHandler

### Community 49 - "Implementation Slices"
Cohesion: 0.29
Nodes (7): Implementation Slices, Slice 1: Repository And Ignore Baseline, Slice 2: Quick Check Script, Slice 3: Performance Documentation, Slice 4: Core Benchmark Harness, Slice 5: Check Script Integrates Benchmarks, Slice 6: Baseline Result Recording

### Community 50 - "AppTheme"
Cohesion: 0.14
Nodes (12): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker", AppTheme, day, .id (+4 more)

### Community 51 - "Landing the visual design the interface was built from"
Cohesion: 0.29
Nodes (6): Acceptance criteria are numeric, Implementation Decisions, Landing the visual design the interface was built from, Problem Statement, Solution, Source of truth

### Community 52 - "Solution"
Cohesion: 0.29
Nodes (6): M1 — Foundations, M3 — What depends on the rest, Out of scope, Problem Statement, Solution, The second interface pass: language, navigation, and the three things a terminal cannot do

### Community 54 - "VTParser"
Cohesion: 0.10
Nodes (17): .value, State, csi, escape, escapeIntermediate, ground, osc, oscEscape (+9 more)

### Community 57 - "Handoff — Muxi iOS UI「塑料感」重设计（v2，可直接投给 Claude Design）"
Cohesion: 0.17
Nodes (11): 0. 给 Claude Design 的一句话任务, 1. Muxi 是什么（v1 未决项，已回答）, 2. 真正的成因（v1 第 3 节作废）, 3. 已锁定的决策（v1 保留，不再讨论）, 4.1 直接治塑料感的, 4.2 新的硬约束, 4. 本轮的重点：iOS 27（用户明确要求加重）, 5. 请求交付物 (+3 more)

### Community 58 - "SFTPResponse"
Cohesion: 0.13
Nodes (13): SFTPError, disconnected, .errorDescription, malformedPacket, status, subsystemRefused, unsupportedVersion, SFTPResponse (+5 more)

### Community 59 - "DesignButtonStyle"
Cohesion: 0.07
Nodes (24): 6. 实现侧现状（设计版本到位后会被替换）, .actions, DesignButtonStyle, .glass, .body, EnvironmentValues, .languageMetrics, Kind (+16 more)

### Community 62 - "Domain Docs"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "SessionStore"
Cohesion: 0.09
Nodes (14): DevelopmentPassword, HomeView, .header, .meta, .passwordPromptBinding, .searching, .shownSessions, SessionStore (+6 more)

### Community 64 - "SSHTransportError"
Cohesion: 0.12
Nodes (11): ProfileAuthentication, SSHTransportError, authenticationRefused, credentialUnsupported, .errorDescription, execRefused, hostKeyChanged, keyMissing (+3 more)

### Community 66 - ".apply"
Cohesion: 0.16
Nodes (4): Press, .state, TerminalViewTests, Touch

### Community 67 - "Equatable"
Cohesion: 0.36
Nodes (6): PreviewLine, .text, PreviewRun, PreviewLine, .text, PreviewRun

### Community 69 - ".write"
Cohesion: 0.20
Nodes (8): Latency Budget, Goals, Current State, Allocation And Memory, Input Latency, Output Throughput, Performance Metrics, Rendering Stability

### Community 73 - "Muxi Architecture"
Cohesion: 0.20
Nodes (10): Input, Muxi Architecture, Non-Goals, Parser And Buffer, Performance Model, Rendering, Scrollback, Selection (+2 more)

### Community 75 - "DesignIcon"
Cohesion: 0.12
Nodes (11): Consequences, System materials over hand-built ones, and the iOS 26 floor that buys them, DesignIcon, DesignSegmentedControl, 08 — Rebuild the profile editor as cards with an action bar, Comments, 12 — Build the settings screen the design specifies, Comments (+3 more)

### Community 77 - "ConnectingView"
Cohesion: 0.22
Nodes (5): ConnectingView, .subtitle, .sweep, 10 — Build the connecting screen the design draws, Comments

### Community 78 - "SessionFailure"
Cohesion: 0.11
Nodes (15): Kind, authentication, hostKeyChanged, other, terminalRefused, SessionFailure, SessionState, connected (+7 more)

### Community 80 - "TerminalCell"
Cohesion: 0.08
Nodes (14): CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full, TerminalSnapshot, CellSnapshotMode (+6 more)

### Community 81 - "Muxi"
Cohesion: 0.29
Nodes (5): Architecture, Current scope, Environment, Muxi, Verification

### Community 83 - "CodingKeys"
Cohesion: 0.13
Nodes (14): CodingKeys, attachesTmux, credential, environment, host, id, keyID, lastAttemptFailed (+6 more)

### Community 84 - "资源目录"
Cohesion: 0.20
Nodes (9): 2026-08-25：欢迎页（welcome）, 2026-08-25：设计稿追平已定案的交互, App 图标.dc.html, AppIcon.icon, Muxi 终端.dc.html, 已删除, 材质规格的三条硬约束, 目录 (+1 more)

### Community 85 - "StringCatalogueTests"
Cohesion: 0.25
Nodes (3): chinese, StringCatalogueTests, .catalogue

### Community 88 - "MouseTrackingMode"
Cohesion: 0.33
Nodes (5): MouseTrackingMode, any, drag, normal, off

### Community 89 - "SettingsView"
Cohesion: 0.21
Nodes (10): SettingsView, .ai, .appearance, .keyboard, .keys, .security, .terminal, View (+2 more)

### Community 90 - "Muxi Performance"
Cohesion: 0.20
Nodes (9): Baseline Results, Benchmark Scenarios, Device Profiling Checklist, Input Latency, Known Bottlenecks To Measure, Muxi Performance, Output Throughput, Quick Verification (+1 more)

### Community 91 - "Text"
Cohesion: 0.10
Nodes (43): .body, .body, .body, .body, .body, .root, .body, .body (+35 more)

### Community 92 - "TerminalHostView"
Cohesion: 0.21
Nodes (3): TerminalHostView, 05 — Present the AI drawer as a system sheet, Decision: the drawer stays a sibling, box 1 is struck

### Community 93 - "Risks And Tradeoffs"
Cohesion: 0.33
Nodes (6): Accept Environment Differences, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Keep SwiftUI Out Of Terminal Rendering, Risks And Tradeoffs

### Community 94 - "Milestones"
Cohesion: 0.33
Nodes (6): M0: Repeatable Verification Baseline, M1: Terminal Core Benchmark Baseline, M2: Rendering Measurement And Optimization, M3: Input Latency Contract, M4: Product Features Behind Gates, Milestones

### Community 95 - "Phases"
Cohesion: 0.33
Nodes (6): Phase 0: Engineering Baseline, Phase 1: Terminal Core Performance Baseline, Phase 2: Low-Latency Rendering Path, Phase 3: Input Path Hardening, Phase 4: Product Features Behind Performance Gates, Phases

### Community 100 - "MouseTrackingMode"
Cohesion: 0.33
Nodes (5): MouseTrackingMode, any, drag, normal, off

### Community 101 - "TerminalThemeTests"
Cohesion: 0.13
Nodes (3): TerminalThemeTests, 12 — Guard the principle in the test suite, Notes from the build

### Community 102 - "Sendable"
Cohesion: 0.11
Nodes (6): Minimum Deployable Performance MVP, Signposts, Slice 7: App-Side Signpost Plan Stub, TerminalSignposts, TerminalEngine, os

### Community 103 - "Page"
Cohesion: 0.25
Nodes (8): Page, .id, .label, modifiers, navigation, snippets, tmux, .totalWeight

### Community 104 - "RootView"
Cohesion: 0.17
Nodes (5): AppLock, RootView, .body, 04 — Gate the app and the stored keys behind Face ID, Comments

### Community 105 - "TerminalTheme"
Cohesion: 0.07
Nodes (19): SessionPreview, .body, NewSessionPicker, SessionGridView, .body, SessionTile, .body, TerminalTheme (+11 more)

### Community 106 - "Runbook"
Cohesion: 0.21
Nodes (6): Runbook, .firstStep, .isSnippet, RunbookStore, .procedures, .snippets

### Community 107 - "Why the interface reads as plastic on a device"
Cohesion: 0.33
Nodes (5): Answered from CONTEXT.md, Not done, Second defect: the day card shadow is roughly four times too large, The finding, Why the interface reads as plastic on a device

### Community 110 - "Keyboard"
Cohesion: 0.52
Nodes (6): IOSDevice(), Keyboard(), key(), row(), StatusBar(), svg()

### Community 111 - "AppTab"
Cohesion: 0.25
Nodes (8): AppTab, files, .id, search, sessions, snippets, .symbol, .title

### Community 112 - "Hashable"
Cohesion: 0.22
Nodes (8): TerminalColor, ansi, defaultBackground, defaultForeground, TerminalColor, ansi, defaultBackground, defaultForeground

### Community 113 - "WelcomeView"
Cohesion: 0.08
Nodes (23): A front door above the tab bar, and the only home settings gets, Consequences, LockScreenView, .body, WelcomeView, .blue, .body, .dim (+15 more)

### Community 114 - "RunbookEditorView"
Cohesion: 0.29
Nodes (3): RunbookEditorView, .cleaned, .body

### Community 115 - "PullToWelcome"
Cohesion: 0.26
Nodes (4): EnvironmentValues, PullToWelcome, .past, View

### Community 117 - "FontSettingsView"
Cohesion: 0.12
Nodes (11): FontSample, FontSettingsView, .faceName, .preview, .theme, SettingsDefault, .theme, BlinkingCaret (+3 more)

### Community 118 - "Moving the interface onto system materials"
Cohesion: 0.33
Nodes (5): Moving the interface onto system materials, Problem Statement, Solution, Source of truth, Verification

### Community 119 - "Muxi Performance Baseline Implementation Plan"
Cohesion: 0.33
Nodes (5): Commit Plan, Muxi Performance Baseline Implementation Plan, Objective, Out Of Scope For This Plan, Verification Gates

### Community 120 - "Foundation"
Cohesion: 0.19
Nodes (6): CryptoKit, Foundation, NIOCore, NIOPosix, NIOSSH, Security

### Community 121 - "FakeTransport"
Cohesion: 0.14
Nodes (3): TerminalTransport, TerminalWindowSize, FakeTransport

### Community 122 - "Icon Composer 用图层（SVG，1024×1024）"
Cohesion: 0.50
Nodes (3): Icon Composer 用图层（SVG，1024×1024）, 建议图层顺序（自下而上）, 注意

### Community 123 - "SFTPClient"
Cohesion: 0.24
Nodes (5): SFTPClient, .isLive, status, Comments, M2 — The three capabilities

### Community 124 - "XCTestCase"
Cohesion: 0.10
Nodes (5): LaunchDestinationTests, PersistenceBoundaryTests, SSHTransportResolutionTests, TerminalEngineTests, TerminalSnapshotTests

### Community 128 - "10 — Put what survived onto the material tokens"
Cohesion: 0.50
Nodes (3): 10 — Put what survived onto the material tokens, From the device look, with button shapes turned on, Notes from the build

### Community 131 - "06 — Present the session grid as a system sheet"
Cohesion: 0.50
Nodes (3): 06 — Present the session grid as a system sheet, From the device look, Notes from the build

### Community 137 - "SFTPHost"
Cohesion: 0.19
Nodes (4): FileTransferTests, Entry, SFTPHost, .sent

### Community 140 - "MuxiUITests"
Cohesion: 0.07
Nodes (17): MuxiUITests, 14 — Give the icon a dark appearance, Auth, .supportedAuthenticationMethods, Endpoint, Events, LoopbackSSHServer, .events (+9 more)

### Community 143 - "Int"
Cohesion: 0.09
Nodes (6): CellPosition, CellRange, String, .cursorRect, 05 — Fix the terminal body's cursor, insets, line height and font faces, Comments

### Community 144 - "SwiftUI"
Cohesion: 0.12
Nodes (6): LocalAuthentication, MuxiApp, .body, SwiftUI, UIKit, UniformTypeIdentifiers

### Community 146 - "View"
Cohesion: 0.13
Nodes (13): FilesView, .empty, .hostCount, RootTabView, .body, .searchSheet, .settingsSheet, SettingsRoute (+5 more)

### Community 152 - "TerminalScreen"
Cohesion: 0.13
Nodes (10): AIDrawer, dismiss, Observing, .body, RunbookBar, .isFinished, TerminalScreen, .body (+2 more)

### Community 153 - "TerminalFontFace"
Cohesion: 0.14
Nodes (10): TerminalFontFace, .familyName, ibmPlexMono, .id, .isBundled, jetBrainsMono, .label, .note (+2 more)

### Community 156 - "SSHKeyStoreError"
Cohesion: 0.25
Nodes (8): SSHKeyStoreError, encrypted, .errorDescription, keychain, missing, presenceRefused, unreadable, unsupportedType

### Community 162 - "TerminalSession"
Cohesion: 0.07
Nodes (11): TerminalSession, .connectionDuration, .connectionDurationLabel, .isAwaitingInput, 02 — Make the Transport injectable into a Session, Comments, 08 — Give the terminal a top bar and a key toolbar that take space instead of covering output, Comments (+3 more)

### Community 167 - "SFTPPacketType"
Cohesion: 0.13
Nodes (15): SFTPPacketType, attributes, close, data, handle, initialise, name, open (+7 more)

### Community 175 - "ConnectionProfile"
Cohesion: 0.09
Nodes (20): Consequences, SFTP opens its own SSH connection rather than riding the Session's, ConnectionProfile, .endpoint, .title, CredentialKind, agent, .id (+12 more)

### Community 183 - "ProfileEditorView"
Cohesion: 0.11
Nodes (15): KnownHostsView, .body, .inventory, EnvironmentPair, ProfileEditorView, .actions, .body, .canSave (+7 more)

## Knowledge Gaps
- **449 isolated node(s):** `PackageDescription`, `full`, `delta`, `full`, `delta` (+444 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 814 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **58 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TerminalTheme` connect `TerminalTheme` to `KeyButtonStyle`, `Int`, `SwiftUI`, `View`, `KeyToolbar`, `TerminalScreen`, `DesignChip`, `SFTPEntry`, `LatencyBars`, `Handoff — Muxi iOS UI「塑料感」重设计（v2，可直接投给 Claude Design）`, `AppTheme`, `Landing the visual design the interface was built from`, `ProfileEditorView`, `Handoff — Muxi iOS UI「塑料感」重设计（v2，可直接投给 Claude Design）`, `DesignButtonStyle`, `SessionStore`, `Equatable`, `DesignIcon`, `ConnectingView`, `资源目录`, `SettingsView`, `Text`, `TerminalThemeTests`, `Sendable`, `RootView`, `WelcomeView`, `RunbookEditorView`, `PullToWelcome`, `FontSettingsView`?**
  _High betweenness centrality (0.158) - this node is a cross-community bridge._
- **Are the 11 inferred relationships involving `TerminalView` (e.g. with `The key toolbar takes layout space instead of floating over the terminal` and `Optimizations Landed`) actually correct?**
  _`TerminalView` has 11 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `full`, `delta` to the rest of the system?**
  _449 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `TerminalView` be split into smaller, more focused modules?**
  _Cohesion score 0.056261343012704176 - nodes in this community are weakly interconnected._
- **Why does `TerminalSession` connect `TerminalSession` to `TerminalView`, `TransportEvent`, `.connect`, `SessionStoreTests`, `.testUnconfirmedCellsDrawInPredictAndRevertWhenTheFlagClears`, `Implementation Decisions`, `TerminalScreen`, `Identifiable`, `TerminalCellTests`, `SSHTransport`, `LatencyBars`, `ConnectionProfile`, `SessionStore`, `ConnectingView`, `SessionFailure`, `Muxi`, `Text`, `TerminalHostView`, `Sendable`, `RootView`, `TerminalTheme`, `Runbook`, `RunbookEditorView`, `FakeTransport`?**
  _High betweenness centrality (0.153) - this node is a cross-community bridge._
- **Are the 20 inferred relationships involving `TerminalSession` (e.g. with `SFTP opens its own SSH connection rather than riding the Session's` and `Optimizations Landed`) actually correct?**
  _`TerminalSession` has 20 INFERRED edges - model-reasoned connections that need verification._
- **Should `TransportEvent` be split into smaller, more focused modules?**
  _Cohesion score 0.14285714285714285 - nodes in this community are weakly interconnected._