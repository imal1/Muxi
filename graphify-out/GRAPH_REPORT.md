# Graph Report - Muxi  (2026-12-28)

## Corpus Check
- 206 files · ~251,812 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 4 file(s) not represented in the graph (top: (none) 3, .xcstrings 1)

## Summary
- 2855 nodes · 6888 edges · 161 communities (107 shown, 54 thin omitted)
- Extraction: 83% EXTRACTED · 17% INFERRED · 0% AMBIGUOUS · INFERRED: 1187 edges (avg confidence: 0.87)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `ac869ae1`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- TerminalView
- Muxi Performance Baseline Design
- TransportEvent
- DesignCard
- .connect
- GhosttyTerminal
- check.sh
- AIDrawer
- support.js
- MoshTransport
- Muxi
- Landing the Muxi interface design
- KnownHostStore
- .path
- String
- FileTransfer
- test_verify_tests.py
- PackageDescription
- SFTPReader
- Memory Maintenance
- CODING AGENTS: READ THIS FIRST
- AGENTS.md
- Agent skills
- SFTP opens its own SSH connection rather than riding the Session's
- TerminalCell
- ProfileStore
- XCTestCase
- Identifiable
- TerminalWindowSize
- TerminalBuffer
- TerminalCellTests
- SSHTransport
- Text
- Key
- Key
- MetalTerminalRenderer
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
- KnownHostsView
- Implementation Slices
- OpenHostIntent
- Landing the visual design the interface was built from
- Synchronization
- .buildRenderFrame
- VTParser
- SSHKeyStore
- Int
- Handoff — Muxi iOS UI「塑料感」重设计（v2，可直接投给 Claude Design）
- MoshTransportError
- SFTPProtocolTests
- SFTPResponse
- Muxi
- Domain Docs
- HomeView
- SSHTransportError
- TerminalControlTests
- .apply
- Sendable
- triage-labels.md
- .write
- TerminalSnapshot
- ConnectionProfile
- StoredProfileRecord
- Muxi Architecture
- 07 — Bring the AI drawer to the design
- Foundation
- 09 — Add the navigation and tmux pages to the key toolbar
- 10 — Build the connecting screen the design draws
- SessionFailure
- GlyphAtlas
- TerminalSnapshot
- .generate
- SSHKeyImportTests
- TransportErrorHandler
- 资源目录
- StringCatalogueTests
- SFTPConnection
- MouseTrackingMode
- SettingsView
- Muxi Performance
- FontSettingsView
- TerminalHostView
- MuxiSwiftDataVault
- Milestones
- Phases
- ModernArchitectureTests
- .bytes
- TerminalView.swift
- MouseTrackingMode
- AppTheme
- TerminalEngine
- .themeEdge
- User Stories
- ProfileRow
- Runbook
- Why the interface reads as plastic on a device
- LanguageMetricsTests
- VTParserTests
- Keyboard
- AppTab
- Hashable
- TerminalTheme
- Error
- PullToWelcome
- RealDeviceSmokeTests
- Moving the interface onto system materials
- SessionStore
- Implementation Decisions
- FakeTransport
- Icon Composer 用图层（SVG，1024×1024）
- SFTPClient
- TerminalSnapshotTests
- CellSnapshotMode
- 01 — Raise the deployment floor to iOS 26
- 02 — Give the specular highlight its second rim
- RootTabView
- 11 — Delete the depth tokens nothing reads any more
- test.sh
- 06 — Present the session grid as a system sheet
- SSHKey
- 08 — Put the key toolbar's base on glass, and leave the keys off it
- LaunchDestinationTests
- SSHKeyAlgorithm
- SFTPHost
- .testUnconfirmedCellsDrawInPredictAndRevertWhenTheFlagClears
- 13-app-icon-matches-the-design.md
- MuxiUITests
- Style
- CellSnapshotMode
- Int
- 08 — Generate and import keys, and say so when one is old
- 03-the-bottom-right-control.md
- MuxiApp
- 06-correct-the-design-index.md
- .run
- View
- TerminalScreen
- TerminalFontFace
- Every Host key is accepted without verification
- SSHKeyStoreError
- 09 — Teach the renderer to honour the unconfirmed flag
- TerminalSession
- test-device.sh
- SFTPPacketType
- CodingKeys
- ProfileEditorView

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 120 edges
2. `TerminalSession` - 82 edges
3. `ConnectionProfile` - 76 edges
4. `TerminalTheme` - 74 edges
5. `SSHKeyStore` - 60 edges
6. `Text` - 59 edges
7. `CGFloat` - 53 edges
8. `TerminalBuffer` - 52 edges
9. `Runbook` - 48 edges
10. `TerminalBuffer` - 46 edges

## Surprising Connections (you probably didn't know these)
- `M1 — Foundations` --references--> `SessionStore`  [INFERRED]
  .scratch/design-v2/spec.md → Muxi/Session/SessionStore.swift
- `Slice 3: Performance Documentation` --references--> `TerminalEngine`  [INFERRED]
  docs/superpowers/plans/2026-06-30-performance-baseline-implementation-plan.md → Muxi/Session/TerminalEngine.swift
- `Phase 2: Low-Latency Rendering Path` --references--> `TerminalEngine`  [INFERRED]
  docs/superpowers/specs/2026-06-30-performance-baseline-design.md → Muxi/Session/TerminalEngine.swift
- `Session and Sessions` --references--> `TerminalSession`  [INFERRED]
  .scratch/design-landing/spec.md → Muxi/Session/TerminalSession.swift
- `Input` --references--> `TerminalInputEncoder`  [INFERRED]
  docs/ARCHITECTURE.md → Muxi/TerminalUI/TerminalInputEncoder.swift

## Import Cycles
- None detected.

## Communities (161 total, 54 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.07
Nodes (16): Consequences, TerminalView, .autocapitalizationType, .autocorrectionType, .canBecomeFirstResponder, .currentScale, .fontFace, .fontSize (+8 more)

### Community 1 - "Muxi Performance Baseline Design"
Cohesion: 0.12
Nodes (15): Accept Environment Differences, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories, Goal (+7 more)

### Community 2 - "TransportEvent"
Cohesion: 0.11
Nodes (10): Consequences, Stages are reported as they complete, not declared up front, Transport, RoamingTransport, TerminalTransport, TransportEvent, connected, data (+2 more)

### Community 3 - "DesignCard"
Cohesion: 0.06
Nodes (40): 4.3 Muxi 的具体着陆点, 6. 实现侧现状（设计版本到位后会被替换）, .hosts, .knownHosts, .fields, .tmux, .body, .body (+32 more)

### Community 5 - "GhosttyTerminal"
Cohesion: 0.07
Nodes (4): CallbackBox, GhosttyTerminal, CallbackBox, GhosttyTerminal

### Community 6 - "check.sh"
Cohesion: 0.28
Nodes (20): acquire_xcodegen_lock(), fail(), find_fallback_simulator_id(), find_simulator_id(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock() (+12 more)

### Community 7 - "AIDrawer"
Cohesion: 0.10
Nodes (16): FoundationModels, AIDrawer, .context, AIDrawerController, .isOnDeviceAvailable, AppleFoundationModelsEngine, .isAvailable, TerminalAssistant (+8 more)

### Community 8 - "support.js"
Cohesion: 0.06
Nodes (75): boot(), bundledBlob(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory() (+67 more)

### Community 9 - "MoshTransport"
Cohesion: 0.13
Nodes (8): Direction, clientToServer, serverToClient, MoshBootstrapInfo, MoshDatagram, MoshTransport, .latestRTTMilliseconds, State

### Community 11 - "Landing the Muxi interface design"
Cohesion: 0.20
Nodes (9): Existing seam: terminal core, Further Notes, Landing the Muxi interface design, New seam: injected Transport, Not tested, Out of Scope, Problem Statement, Solution (+1 more)

### Community 12 - "KnownHostStore"
Cohesion: 0.13
Nodes (8): KnownHost, .id, KnownHostsAuthenticationDelegate, KnownHostStore, .hosts, KnownHostStoreTests, 03 — Remember a Host's key on first connection and refuse it if it changes, Comments

### Community 13 - ".path"
Cohesion: 0.06
Nodes (27): CGPoint, Character, .isSeparator, .body, Element, circle, path, roundedRect (+19 more)

### Community 14 - "String"
Cohesion: 0.23
Nodes (3): OpenSSHPrivateKey, Reader, unsupportedType

### Community 15 - "FileTransfer"
Cohesion: 0.09
Nodes (12): Direction, download, upload, FileTransfer, .downloads, .fraction, .remaining, State (+4 more)

### Community 16 - "test_verify_tests.py"
Cohesion: 0.15
Nodes (6): bundle(), VerificationTests, cases(), verify_bundles(), visit(), verify_coverage()

### Community 18 - "SFTPReader"
Cohesion: 0.29
Nodes (3): unsupportedVersion, SFTPReader, .isAtEnd

### Community 19 - "Memory Maintenance"
Cohesion: 0.33
Nodes (5): Add/update threshold, Discovery Model, Maintenance Actions, Memory Maintenance, Style

### Community 20 - "CODING AGENTS: READ THIS FIRST"
Cohesion: 0.40
Nodes (4): About the design files, Bundle contents, CODING AGENTS: READ THIS FIRST, What you should do — IMPORTANT

### Community 22 - "Agent skills"
Cohesion: 0.33
Nodes (5): Agent skills, Domain docs, graphify, Issue tracker, Triage labels

### Community 23 - "SFTP opens its own SSH connection rather than riding the Session's"
Cohesion: 0.27
Nodes (4): Consequences, Mosh wraps the SSH Transport rather than sitting beside it, and is deferred, Consequences, SFTP opens its own SSH connection rather than riding the Session's

### Community 24 - "TerminalCell"
Cohesion: 0.11
Nodes (16): TerminalCell, .backgroundColor, .bold, .character, .foregroundColor, .isBlank, .unconfirmed, .unicodeScalar (+8 more)

### Community 25 - "ProfileStore"
Cohesion: 0.14
Nodes (5): .body, ProfileStore, 05 — Save Profiles and list them on the home screen, Comments, 05 — Store Runbooks, and reach them from the toolbar and their own tab

### Community 27 - "Identifiable"
Cohesion: 0.07
Nodes (25): .faceName, Page, .id, .label, modifiers, navigation, snippets, tmux (+17 more)

### Community 28 - "TerminalWindowSize"
Cohesion: 0.12
Nodes (8): ConnectionState, TerminalWindowSize, RealDeviceTests, Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 30 - "TerminalCellTests"
Cohesion: 0.18
Nodes (4): Optimizations Landed, TerminalCellTests, 01 — Shrink the terminal cell to eight bytes, Comments

### Community 31 - "SSHTransport"
Cohesion: 0.14
Nodes (5): FilesStore, SSHTransport, SSHIntegrationTests, 07 — Build the Files tab on top of the SFTP client, Comments

### Community 32 - "Text"
Cohesion: 0.09
Nodes (38): .body, .body, .body, .body, .body, .body, FontSample, .body (+30 more)

### Community 33 - "Key"
Cohesion: 0.23
Nodes (7): HardwareKeyboardTests, Key, .charactersIgnoringModifiers, .keyCode, .modifierFlags, Press, .key

### Community 34 - "Key"
Cohesion: 0.13
Nodes (15): Key, control, deleteForward, down, end, escape, function, home (+7 more)

### Community 35 - "MetalTerminalRenderer"
Cohesion: 0.12
Nodes (5): Frame, GlyphInstance, MetalTerminalRenderer, QuadInstance, ViewportUniforms

### Community 38 - "MouseAction"
Cohesion: 0.40
Nodes (5): MouseAction, drag, move, press, release

### Community 45 - "SFTPEntry"
Cohesion: 0.10
Nodes (22): FileListView, .body, .pathRow, .transfers, FileLocation, FileRow, .isOwnerOnly, .meta (+14 more)

### Community 46 - "LatencyBars"
Cohesion: 0.09
Nodes (15): SessionCard, .body, .divider, .tmuxLabel, SessionPreview, .body, BlinkingCaret, .body (+7 more)

### Community 47 - "Handoff — Muxi iOS UI「塑料感」重设计（v2，可直接投给 Claude Design）"
Cohesion: 0.17
Nodes (11): 0. 给 Claude Design 的一句话任务, 1. Muxi 是什么（v1 未决项，已回答）, 2. 真正的成因（v1 第 3 节作废）, 3. 已锁定的决策（v1 保留，不再讨论）, 4.1 直接治塑料感的, 4.2 新的硬约束, 4. 本轮的重点：iOS 27（用户明确要求加重）, 5. 请求交付物 (+3 more)

### Community 48 - "KnownHostsView"
Cohesion: 0.27
Nodes (6): KnownHostsView, .actions, .body, .inventory, 14 — Add the key inventory the keys screen is missing, Comments

### Community 49 - "Implementation Slices"
Cohesion: 0.14
Nodes (13): Commit Plan, Current State, Implementation Slices, Muxi Performance Baseline Implementation Plan, Objective, Out Of Scope For This Plan, Slice 1: Repository And Ignore Baseline, Slice 2: Quick Check Script (+5 more)

### Community 50 - "OpenHostIntent"
Cohesion: 0.12
Nodes (9): ActivityKit, AppIntents, ContentState, MuxiShortcutBridge, MuxiShortcutsProvider, .appShortcuts, OpenHostIntent, RunSnippetIntent (+1 more)

### Community 51 - "Landing the visual design the interface was built from"
Cohesion: 0.29
Nodes (6): Acceptance criteria are numeric, Implementation Decisions, Landing the visual design the interface was built from, Problem Statement, Solution, Source of truth

### Community 52 - "Synchronization"
Cohesion: 0.17
Nodes (9): CryptoKit, Network, NIOCore, NIOPosix, NIOSSH, NIOTransportServices, Security, Synchronization (+1 more)

### Community 54 - "VTParser"
Cohesion: 0.07
Nodes (34): BenchResult, .bytesPerSecond, ghosttyWorkload(), makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure() (+26 more)

### Community 57 - "Handoff — Muxi iOS UI「塑料感」重设计（v2，可直接投给 Claude Design）"
Cohesion: 0.17
Nodes (11): 0. 给 Claude Design 的一句话任务, 1. Muxi 是什么（v1 未决项，已回答）, 2. 真正的成因（v1 第 3 节作废）, 3. 已锁定的决策（v1 保留，不再讨论）, 4.1 直接治塑料感的, 4.2 新的硬约束, 4. 本轮的重点：iOS 27（用户明确要求加重）, 5. 请求交付物 (+3 more)

### Community 58 - "MoshTransportError"
Cohesion: 0.29
Nodes (7): MoshTransportError, bootstrapFailed, datagramAuthFailed, .errorDescription, invalidConnectLine, invalidKey, invalidPort

### Community 60 - "SFTPResponse"
Cohesion: 0.11
Nodes (15): SFTPAttributes, .isDirectory, SFTPError, disconnected, .errorDescription, malformedPacket, status, subsystemRefused (+7 more)

### Community 61 - "Muxi"
Cohesion: 0.14
Nodes (5): LocalAuthentication, Muxi, SwiftUI, UIKit, XCTest

### Community 62 - "Domain Docs"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "HomeView"
Cohesion: 0.07
Nodes (22): A front door above the tab bar, and the only home settings gets, Consequences, HomeView, .header, .meta, .passwordPromptBinding, .query, .searching (+14 more)

### Community 64 - "SSHTransportError"
Cohesion: 0.09
Nodes (15): ProfileAuthentication, ResolvedCredential, password, privateKey, SSHTransportError, authenticationRefused, credentialUnsupported, .errorDescription (+7 more)

### Community 66 - ".apply"
Cohesion: 0.16
Nodes (4): Press, .state, TerminalViewTests, Touch

### Community 67 - "Sendable"
Cohesion: 0.23
Nodes (14): PreviewLine, .text, PreviewRun, SemanticCommandRecord, SemanticPromptState, ImportedOpenSSHKey, ed25519, p256 (+6 more)

### Community 69 - ".write"
Cohesion: 0.22
Nodes (7): Latency Budget, Goals, Allocation And Memory, Input Latency, Output Throughput, Performance Metrics, Rendering Stability

### Community 71 - "ConnectionProfile"
Cohesion: 0.09
Nodes (20): ConnectionProfile, .endpoint, .title, CredentialKind, agent, .id, .isAvailable, .label (+12 more)

### Community 72 - "StoredProfileRecord"
Cohesion: 0.33
Nodes (4): StoredKnownHostRecord, StoredProfileRecord, StoredRunbookRecord, SwiftData

### Community 73 - "Muxi Architecture"
Cohesion: 0.13
Nodes (13): Input, Muxi Architecture, Non-Goals, Parser And Buffer, Performance Model, Rendering, Scrollback, Selection (+5 more)

### Community 75 - "Foundation"
Cohesion: 0.21
Nodes (4): Foundation, GhosttyVt, TerminalShaders, Observation

### Community 78 - "SessionFailure"
Cohesion: 0.12
Nodes (15): Kind, authentication, hostKeyChanged, other, terminalRefused, SessionFailure, SessionState, connected (+7 more)

### Community 79 - "GlyphAtlas"
Cohesion: 0.26
Nodes (3): Entry, GlyphAtlas, Key

### Community 84 - "资源目录"
Cohesion: 0.20
Nodes (9): 2026-08-25：欢迎页（welcome）, 2026-08-25：设计稿追平已定案的交互, App 图标.dc.html, AppIcon.icon, Muxi 终端.dc.html, 已删除, 材质规格的三条硬约束, 目录 (+1 more)

### Community 85 - "StringCatalogueTests"
Cohesion: 0.22
Nodes (3): chinese, StringCatalogueTests, .catalogue

### Community 88 - "MouseTrackingMode"
Cohesion: 0.33
Nodes (5): MouseTrackingMode, any, drag, normal, off

### Community 89 - "SettingsView"
Cohesion: 0.19
Nodes (11): SettingsView, .ai, .appearance, .keyboard, .keys, .security, .terminal, View (+3 more)

### Community 90 - "Muxi Performance"
Cohesion: 0.20
Nodes (9): Baseline Results, Benchmark Scenarios, Device Profiling Checklist, Input Latency, Known Bottlenecks To Measure, Muxi Performance, Output Throughput, Quick Verification (+1 more)

### Community 91 - "FontSettingsView"
Cohesion: 0.29
Nodes (4): FontSettingsView, .preview, 13 — Rebuild the font picker with size chips and a live preview, Comments

### Community 92 - "TerminalHostView"
Cohesion: 0.18
Nodes (4): The key toolbar takes layout space instead of floating over the terminal, TerminalHostView, 05 — Present the AI drawer as a system sheet, Decision: the drawer stays a sibling, box 1 is struck

### Community 94 - "Milestones"
Cohesion: 0.33
Nodes (6): M0: Repeatable Verification Baseline, M1: Terminal Core Benchmark Baseline, M2: Rendering Measurement And Optimization, M3: Input Latency Contract, M4: Product Features Behind Gates, Milestones

### Community 95 - "Phases"
Cohesion: 0.33
Nodes (6): Phase 0: Engineering Baseline, Phase 1: Terminal Core Performance Baseline, Phase 2: Low-Latency Rendering Path, Phase 3: Input Path Hardening, Phase 4: Product Features Behind Performance Gates, Phases

### Community 96 - "ModernArchitectureTests"
Cohesion: 0.14
Nodes (7): FakeUIKey, .charactersIgnoringModifiers, .keyCode, .modifierFlags, FakeUIPress, .key, ModernArchitectureTests

### Community 98 - ".bytes"
Cohesion: 0.14
Nodes (3): .prefixBytes, TerminalInputEncoder, TerminalInputEncoderTests

### Community 99 - "TerminalView.swift"
Cohesion: 0.28
Nodes (5): CoreGraphics, CoreText, Metal, String, QuartzCore

### Community 100 - "MouseTrackingMode"
Cohesion: 0.33
Nodes (5): MouseTrackingMode, any, drag, normal, off

### Community 101 - "AppTheme"
Cohesion: 0.07
Nodes (15): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker", AppTheme, day, .id (+7 more)

### Community 102 - "TerminalEngine"
Cohesion: 0.11
Nodes (9): Minimum Deployable Performance MVP, Signposts, Slice 7: App-Side Signpost Plan Stub, TerminalSignposts, State, TerminalEngine, TerminalEngineTests, OSLog (+1 more)

### Community 103 - ".themeEdge"
Cohesion: 0.22
Nodes (6): .body, 09 — Decide the fate of the card and the hairline, Answer, 10 — Put what survived onto the material tokens, From the device look, with button shapes turned on, Notes from the build

### Community 104 - "User Stories"
Cohesion: 0.25
Nodes (8): Assistance, Establishing a Session, Hosts, Profiles and credentials, Reading the terminal, Returning to work, Settings, User Stories, Working in the terminal

### Community 105 - "ProfileRow"
Cohesion: 0.12
Nodes (12): Consequences, System materials over hand-built ones, and the iOS 26 floor that buys them, ProfileRow, .subtitle, NewSessionPicker, .body, SessionGridView, SessionTile (+4 more)

### Community 106 - "Runbook"
Cohesion: 0.13
Nodes (9): .cleaned, Runbook, .firstStep, .isSnippet, RunbookStore, .procedures, .snippets, RunbookStoreTests (+1 more)

### Community 107 - "Why the interface reads as plastic on a device"
Cohesion: 0.33
Nodes (5): Answered from CONTEXT.md, Not done, Second defect: the day card shadow is roughly four times too large, The finding, Why the interface reads as plastic on a device

### Community 110 - "Keyboard"
Cohesion: 0.52
Nodes (6): IOSDevice(), Keyboard(), key(), row(), StatusBar(), svg()

### Community 111 - "AppTab"
Cohesion: 0.15
Nodes (11): AppTab, files, .id, search, sessions, snippets, .symbol, .title (+3 more)

### Community 112 - "Hashable"
Cohesion: 0.08
Nodes (27): TerminalCellFlags, TerminalCellStyle, TerminalColor, ansi, defaultBackground, defaultForeground, rgb, TerminalUnderlineStyle (+19 more)

### Community 113 - "TerminalTheme"
Cohesion: 0.06
Nodes (27): RunbookEditorView, WelcomeView, .banner, .blue, .body, .dim, .green, .hostCount (+19 more)

### Community 114 - "Error"
Cohesion: 0.13
Nodes (7): ClientState, Error, invalidClientInitLength, invalidPeerPublicKey, invalidServerReplyLength, MLKEM768X25519KeyExchange, ServerResult

### Community 115 - "PullToWelcome"
Cohesion: 0.29
Nodes (4): EnvironmentValues, PullToWelcome, .past, View

### Community 118 - "Moving the interface onto system materials"
Cohesion: 0.33
Nodes (5): Moving the interface onto system materials, Problem Statement, Solution, Source of truth, Verification

### Community 119 - "SessionStore"
Cohesion: 0.17
Nodes (5): SessionStore, SessionStoreTests, .profile, 06 — Keep several Sessions live and switch between them, Comments

### Community 120 - "Implementation Decisions"
Cohesion: 0.25
Nodes (8): Assistance, Implementation Decisions, Layout and input, Palette and theming, Session and Sessions, Terminal cell, Terminal view, Transport

### Community 121 - "FakeTransport"
Cohesion: 0.12
Nodes (9): FakeTransport, .commandOutput, .commands, .connectedProfiles, .connectError, .disconnectCount, .resizes, .writes (+1 more)

### Community 122 - "Icon Composer 用图层（SVG，1024×1024）"
Cohesion: 0.50
Nodes (3): Icon Composer 用图层（SVG，1024×1024）, 建议图层顺序（自下而上）, 注意

### Community 123 - "SFTPClient"
Cohesion: 0.26
Nodes (5): SFTPClient, .isLive, status, SFTPWriter, M2 — The three capabilities

### Community 125 - "CellSnapshotMode"
Cohesion: 0.29
Nodes (6): CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full

### Community 128 - "RootTabView"
Cohesion: 0.07
Nodes (18): AppLock, LockScreenView, RootTabView, .body, .searchSheet, .settingsSheet, .body, ScreenStateTests (+10 more)

### Community 131 - "06 — Present the session grid as a system sheet"
Cohesion: 0.50
Nodes (3): 06 — Present the session grid as a system sheet, From the device look, Notes from the build

### Community 132 - "SSHKey"
Cohesion: 0.33
Nodes (5): .keyDetail, .keyName, .selectedKey, SSHKey, .keys

### Community 136 - "SSHKeyAlgorithm"
Cohesion: 0.18
Nodes (8): SSHKeyAlgorithm, .defaultBaseName, ed25519, .isHardwareBacked, p256, secureEnclaveP256, keychain, StoredKey

### Community 137 - "SFTPHost"
Cohesion: 0.12
Nodes (10): FileTransferTests, SFTPClientTests, Entry, SFTPHost, .client, .reply, .sent, .version (+2 more)

### Community 140 - "MuxiUITests"
Cohesion: 0.06
Nodes (20): MuxiUITests, 14 — Give the icon a dark appearance, Auth, .supportedAuthenticationMethods, Endpoint, Events, LoopbackSSHServer, .events (+12 more)

### Community 141 - "Style"
Cohesion: 0.50
Nodes (4): Style, bordered, filled, warn

### Community 142 - "CellSnapshotMode"
Cohesion: 0.29
Nodes (6): CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full

### Community 150 - ".run"
Cohesion: 0.24
Nodes (3): CollectedOutput, .text, SSHTransportResolutionTests

### Community 151 - "View"
Cohesion: 0.18
Nodes (7): KeyButtonStyle, KeyToolbar, .body, CGFloat, .nonZero, 06 — Rebuild the key toolbar to the design's one-row layout, Comments

### Community 152 - "TerminalScreen"
Cohesion: 0.09
Nodes (18): ConnectingView, .subtitle, .sweep, Action, dismiss, editProfile, forgetHostKey, openKnownHosts (+10 more)

### Community 153 - "TerminalFontFace"
Cohesion: 0.11
Nodes (12): TerminalFontFace, .familyName, ibmPlexMono, .id, .isBundled, jetBrainsMono, .label, .note (+4 more)

### Community 155 - "Every Host key is accepted without verification"
Cohesion: 0.33
Nodes (5): Comments, Every Host key is accepted without verification, Fix, Notes, Problem

### Community 156 - "SSHKeyStoreError"
Cohesion: 0.25
Nodes (7): SSHKeyStoreError, encrypted, .errorDescription, missing, presenceRefused, secureEnclaveUnavailable, unreadable

### Community 162 - "TerminalSession"
Cohesion: 0.07
Nodes (10): TerminalSession, .connectionDuration, .connectionDurationLabel, .isAwaitingInput, 02 — Make the Transport injectable into a Session, Comments, 08 — Give the terminal a top bar and a key toolbar that take space instead of covering output, Comments (+2 more)

### Community 167 - "SFTPPacketType"
Cohesion: 0.14
Nodes (14): SFTPPacketType, attributes, close, data, initialise, name, open, opendir (+6 more)

### Community 175 - "CodingKeys"
Cohesion: 0.13
Nodes (14): CodingKeys, attachesTmux, credential, environment, host, id, keyID, lastAttemptFailed (+6 more)

### Community 183 - "ProfileEditorView"
Cohesion: 0.15
Nodes (8): EnvironmentPair, ProfileEditorView, .actions, .body, .canSave, .environment, 08 — Rebuild the profile editor as cards with an action bar, Comments

## Knowledge Gaps
- **513 isolated node(s):** `full`, `delta`, `full`, `delta`, `.unicodeScalar` (+508 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 919 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **54 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `ConnectionProfile` connect `ConnectionProfile` to `RootTabView`, `TransportEvent`, `DesignCard`, `SSHKey`, `.connect`, `SSHKeyAlgorithm`, `MoshTransport`, `SFTP opens its own SSH connection rather than riding the Session's`, `TerminalScreen`, `ProfileStore`, `Identifiable`, `TerminalWindowSize`, `SSHTransport`, `TerminalSession`, `SFTPEntry`, `CodingKeys`, `KnownHostsView`, `ProfileEditorView`, `Muxi`, `HomeView`, `SSHTransportError`, `Sendable`, `.generate`, `SFTPConnection`, `MuxiSwiftDataVault`, `ProfileRow`, `Runbook`, `TerminalTheme`, `SessionStore`, `FakeTransport`?**
  _High betweenness centrality (0.097) - this node is a cross-community bridge._
- **Are the 13 inferred relationships involving `TerminalView` (e.g. with `The key toolbar takes layout space instead of floating over the terminal` and `Optimizations Landed`) actually correct?**
  _`TerminalView` has 13 INFERRED edges - model-reasoned connections that need verification._
- **What connects `full`, `delta`, `full` to the rest of the system?**
  _513 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `TerminalView` be split into smaller, more focused modules?**
  _Cohesion score 0.06560283687943262 - nodes in this community are weakly interconnected._
- **Why does `TerminalTheme` connect `TerminalTheme` to `RootTabView`, `DesignCard`, `AIDrawer`, `View`, `TerminalScreen`, `Text`, `SFTPEntry`, `LatencyBars`, `Handoff — Muxi iOS UI「塑料感」重设计（v2，可直接投给 Claude Design）`, `KnownHostsView`, `Landing the visual design the interface was built from`, `.buildRenderFrame`, `ProfileEditorView`, `Handoff — Muxi iOS UI「塑料感」重设计（v2，可直接投给 Claude Design）`, `Muxi`, `HomeView`, `Sendable`, `资源目录`, `SettingsView`, `FontSettingsView`, `AppTheme`, `.themeEdge`, `ProfileRow`, `PullToWelcome`?**
  _High betweenness centrality (0.092) - this node is a cross-community bridge._
- **Are the 21 inferred relationships involving `TerminalSession` (e.g. with `SFTP opens its own SSH connection rather than riding the Session's` and `Optimizations Landed`) actually correct?**
  _`TerminalSession` has 21 INFERRED edges - model-reasoned connections that need verification._
- **Should `Muxi Performance Baseline Design` be split into smaller, more focused modules?**
  _Cohesion score 0.125 - nodes in this community are weakly interconnected._