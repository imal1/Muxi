# Graph Report - Muxi  (2026-08-10)

## Corpus Check
- 108 files · ~230,432 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1230 nodes · 2501 edges · 91 communities (54 shown, 37 thin omitted)
- Extraction: 92% EXTRACTED · 8% INFERRED · 0% AMBIGUOUS · INFERRED: 202 edges (avg confidence: 0.79)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `811da47c`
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
- .init
- TerminalHostView
- FontSettingsView
- AIDrawer

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 91 edges
2. `String` - 91 edges
3. `TerminalBuffer` - 77 edges
4. `TerminalSession` - 62 edges
5. `VTParser` - 46 edges
6. `TerminalTheme` - 45 edges
7. `FakeTransport` - 32 edges
8. `ProfileStore` - 25 edges
9. `SSHKeyStore` - 22 edges
10. `KnownHostStore` - 20 edges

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

## Communities (91 total, 37 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.14
Nodes (11): TerminalSnapshot, TimeInterval, UInt8, Void, TerminalView, Timer, UIKeyboardAppearance, UIKeyInput (+3 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.06
Nodes (32): Accept Environment Differences, Allocation And Memory, Current Context, Do Not Freeze All Thresholds Too Early, Do Not Hide Product Work In Phase 0, Do Not Rewrite Rendering First, Engineering Baseline, Files And Directories (+24 more)

### Community 2 - ".begin"
Cohesion: 0.23
Nodes (8): Channel, EventLoopGroup, SSHTransport, credentialUnsupported, Any, AsyncStream, ConnectionProfile, NIOSSHClientUserAuthenticationDelegate

### Community 3 - "Key"
Cohesion: 0.06
Nodes (28): Key, control, deleteForward, down, end, enter, escape, function (+20 more)

### Community 4 - "VTParser"
Cohesion: 0.05
Nodes (46): AnyObject, Observing, Binding, Bool, ConnectionProfile, Content, Void, TerminalScreen (+38 more)

### Community 5 - "VTParserTests"
Cohesion: 0.13
Nodes (12): SessionPreview, AttributedString, CGFloat, PreviewLine, UIColor, TerminalColor, CGFloat, StaticString (+4 more)

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.05
Nodes (47): CaseIterable, Codable, CodingKey, ColorScheme, Decoder, Identifiable, Page, modifiers (+39 more)

### Community 8 - "support.js"
Cohesion: 0.07
Nodes (52): boot(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory(), createExternalModules() (+44 more)

### Community 9 - "SSHTransport.swift"
Cohesion: 0.19
Nodes (4): SSHKeyStore, ProfileStoreTests, SSHKeyStoreTests, UserDefaults

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "State"
Cohesion: 0.16
Nodes (11): ButtonStyle, DesignButtonStyle, Kind, primary, secondary, LatencyBars, Bool, Configuration (+3 more)

### Community 13 - "SSHTransport"
Cohesion: 0.48
Nodes (5): EnvironmentPair, ProfileEditorView, Bool, ConnectionProfile, Void

### Community 14 - "TerminalSession"
Cohesion: 0.10
Nodes (13): App, ConnectingView, Void, MuxiApp, ProfileRow, ConnectionProfile, RootView, SettingsDefault (+5 more)

### Community 15 - "TerminalTheme"
Cohesion: 0.16
Nodes (12): KnownHost, KnownHostsAuthenticationDelegate, KnownHostStore, EventLoopPromise, Int, NIOSSHPublicKey, UserDefaults, Void (+4 more)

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
Cohesion: 0.17
Nodes (7): CryptoKit, Foundation, NIOCore, NIOPosix, NIOSSH, os, Security

### Community 27 - "State"
Cohesion: 0.33
Nodes (6): NewSessionPicker, SessionGridView, SessionTile, Bool, ConnectionProfile, Void

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.33
Nodes (5): Comments, Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.33
Nodes (5): Comments, Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.29
Nodes (7): SSHTransportError, execRefused, hostKeyChanged, keyMissing, notConnected, pseudoTerminalRefused, shellRefused

### Community 46 - "Muxi"
Cohesion: 0.11
Nodes (16): Input, Latency Budget, Muxi Architecture, Non-Goals, Parser And Buffer, Performance Model, Rendering, Scrollback (+8 more)

### Community 47 - "MuxiApp"
Cohesion: 0.40
Nodes (3): Int, SSHTransportResolutionTests, SocketAddress

### Community 48 - "TerminalCell"
Cohesion: 0.21
Nodes (9): KeyButtonStyle, KeyToolbar, Binding, Bool, CGFloat, Configuration, UIColor, UInt8 (+1 more)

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
Cohesion: 0.14
Nodes (8): swiftVersionSummary(), LocalizedError, DevelopmentPassword, SessionCard, String, SSHKeyStoreError, keychain, OSStatus

### Community 53 - "SSHKey"
Cohesion: 0.23
Nodes (6): Curve25519, Data, KnownHostsView, SSHKey, Date, UUID

### Community 54 - "NIOSSHPublicKey"
Cohesion: 0.09
Nodes (27): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+19 more)

### Community 55 - "ProfileStore"
Cohesion: 0.26
Nodes (6): ProfileStore, Bool, ConnectionProfile, IndexSet, UserDefaults, UUID

### Community 56 - "FailureView"
Cohesion: 0.05
Nodes (27): MouseTrackingMode, CellSnapshotMode, delta, full, ScrollbackSnapshotMode, delta, full, ArraySlice (+19 more)

### Community 57 - "HomeView"
Cohesion: 0.31
Nodes (5): HomeView, Binding, Bool, ConnectionProfile, Void

### Community 58 - "SessionFailure"
Cohesion: 0.09
Nodes (21): Action, dismiss, editProfile, retry, FailureView, ConnectionProfile, Void, Kind (+13 more)

### Community 59 - "HomeView"
Cohesion: 0.14
Nodes (22): BlinkingCaret, DesignChip, DesignHairline, DesignSegmentedControl, ScreenHeader, SectionHeader, Style, bordered (+14 more)

### Community 60 - "ProfileEditorView"
Cohesion: 0.25
Nodes (7): State, csi, escape, escapeIntermediate, ground, osc, oscEscape

### Community 61 - "TerminalScreen.swift"
Cohesion: 0.19
Nodes (14): EdgeInsets, Font, FontSample, Binding, SettingsView, Binding, Bool, Content (+6 more)

### Community 62 - "SessionState"
Cohesion: 0.33
Nodes (5): Before exploring, read these, Domain Docs, File structure, Flag ADR conflicts, Use the glossary's vocabulary

### Community 63 - "MouseTrackingMode"
Cohesion: 0.06
Nodes (37): Equatable, StaticString, TerminalSignposts, Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString (+29 more)

### Community 64 - "AIDrawer"
Cohesion: 0.20
Nodes (9): ChannelHandlerContext, ChannelInboundHandler, CollectedOutput, SSHInboundHandler, Error, UInt8, Void, TransportErrorHandler (+1 more)

### Community 65 - "TerminalCellTests"
Cohesion: 0.33
Nodes (5): Conventions, Issue tracker: Local Markdown, Wayfinding operations, When a skill says "fetch the relevant ticket", When a skill says "publish to the issue tracker"

### Community 66 - "SessionStore"
Cohesion: 0.19
Nodes (7): CGContext, CGRect, ClosedRange, ArraySlice, CGFloat, Int, TerminalCell

### Community 82 - "TerminalSession"
Cohesion: 0.33
Nodes (3): Muxi, ConnectionProfile, XCTest

### Community 83 - "PrivateKeyAuthenticationDelegate"
Cohesion: 0.29
Nodes (6): PrivateKeyAuthenticationDelegate, EventLoopPromise, NIOSSHAvailableUserAuthenticationMethods, NIOSSHClientUserAuthenticationDelegate, NIOSSHPrivateKey, NIOSSHUserAuthenticationOffer

### Community 84 - "CellPosition"
Cohesion: 0.27
Nodes (6): Comparable, CellPosition, CellRange, Any, Bool, Selector

### Community 85 - "TextAttributesKey"
Cohesion: 0.21
Nodes (6): Hashable, BackgroundFillKey, TerminalColor, UIColor, TextAttributesKey, NSAttributedString

### Community 86 - ".sendMouse"
Cohesion: 0.28
Nodes (4): CGPoint, Set, UIEvent, UITouch

### Community 89 - ".init"
Cohesion: 0.27
Nodes (4): IndexSet, NSCoder, UILongPressGestureRecognizer, UIPanGestureRecognizer

### Community 92 - "TerminalHostView"
Cohesion: 0.31
Nodes (4): Bool, Context, TerminalHostView, UIViewRepresentable

### Community 95 - "FontSettingsView"
Cohesion: 0.47
Nodes (3): FontSettingsView, AttributedString, UIColor

### Community 97 - "AIDrawer"
Cohesion: 0.40
Nodes (4): AIDrawer, Bool, UInt8, Void

## Knowledge Gaps
- **249 isolated node(s):** `PackageDescription`, `full`, `delta`, `full`, `delta` (+244 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **37 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `TerminalFontFace` to `TerminalView`, `Key`, `VTParser`, `String`, `SSHTransport.swift`, `SSHTransport`, `TerminalSession`, `TerminalTheme`, `.connect`, `MuxiApp`, `TerminalCell`, `SSHKey`, `NIOSSHPublicKey`, `ProfileStore`, `FailureView`, `HomeView`, `SessionFailure`, `HomeView`, `TerminalScreen.swift`, `MouseTrackingMode`, `AIDrawer`, `SessionStore`, `PrivateKeyAuthenticationDelegate`, `CellPosition`, `FontSettingsView`?**
  _High betweenness centrality (0.318) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `SessionStore`, `VTParser`, `String`, `CellPosition`, `TerminalFontFace`, `TextAttributesKey`, `.sendMouse`, `.init`, `TerminalHostView`, `MouseTrackingMode`?**
  _High betweenness centrality (0.116) - this node is a cross-community bridge._
- **Why does `TerminalBuffer` connect `FailureView` to `TerminalFontFace`, `NIOSSHPublicKey`?**
  _High betweenness centrality (0.063) - this node is a cross-community bridge._
- **Are the 3 inferred relationships involving `String` (e.g. with `.handle()` and `.drawRow()`) actually correct?**
  _`String` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Are the 30 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 30 INFERRED edges - model-reasoned connections that need verification._
- **Are the 25 inferred relationships involving `VTParser` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`VTParser` has 25 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `full`, `delta` to the rest of the system?**
  _249 weakly-connected nodes found - possible documentation gaps or missing edges._