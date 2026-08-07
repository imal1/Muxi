# Graph Report - Muxi  (2026-08-07)

## Corpus Check
- 66 files · ~54,194 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 643 nodes · 1327 edges · 47 communities (25 shown, 22 thin omitted)
- Extraction: 97% EXTRACTED · 3% INFERRED · 0% AMBIGUOUS · INFERRED: 40 edges (avg confidence: 0.74)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `fca6e6ef`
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
- Foundation
- TransportEvent
- Package.swift
- Memory Maintenance
- CODING AGENTS: READ THIS FIRST
- AGENTS.md
- CLAUDE.md
- Mosh wraps the SSH Transport rather than sitting beside it, and is deferred
- Stages are reported as they complete, not declared up front
- The key toolbar takes layout space instead of floating over the terminal
- Foundation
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

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 74 edges
2. `TerminalBuffer` - 42 edges
3. `TerminalBuffer` - 37 edges
4. `VTParser` - 26 edges
5. `VTParser` - 21 edges
6. `String` - 21 edges
7. `Key` - 19 edges
8. `CellPosition` - 14 edges
9. `BenchResult` - 13 edges
10. `TerminalSession` - 13 edges

## Surprising Connections (you probably didn't know these)
- `TerminalBuffer` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/TerminalBuffer.swift → Muxi/TerminalUI/TerminalView.swift
- `TerminalSnapshot` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/TerminalBuffer.swift → Muxi/TerminalUI/TerminalView.swift
- `swiftVersionSummary()` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift
- `parseWorkload()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/TerminalBuffer.swift
- `scrollbackCOWAfterSnapshot()` --calls--> `TerminalBuffer`  [INFERRED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/TerminalBuffer.swift

## Import Cycles
- None detected.

## Communities (47 total, 22 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.06
Nodes (38): Any, CGContext, CGFloat, CGPoint, CGRect, ClosedRange, Comparable, BackgroundFillKey (+30 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.07
Nodes (14): MouseTrackingMode, ArraySlice, Bool, CellSnapshotMode, Character, IndexSet, Int, ScrollbackSnapshotMode (+6 more)

### Community 2 - ".begin"
Cohesion: 0.06
Nodes (40): Equatable, Hashable, StaticString, TerminalSignposts, Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode (+32 more)

### Community 3 - "Key"
Cohesion: 0.06
Nodes (30): Key, control, deleteForward, down, end, enter, escape, function (+22 more)

### Community 4 - "VTParser"
Cohesion: 0.18
Nodes (7): Bool, Int, UInt8, VTParser, TerminalBuffer, UInt32, VTParser

### Community 5 - "VTParserTests"
Cohesion: 0.13
Nodes (5): Muxi, Int, TerminalSnapshot, VTParserTests, XCTest

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.15
Nodes (23): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+15 more)

### Community 8 - "support.js"
Cohesion: 0.07
Nodes (52): boot(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory(), createExternalModules() (+44 more)

### Community 9 - "SSHTransport.swift"
Cohesion: 0.27
Nodes (8): ChannelHandlerContext, ChannelInboundHandler, SSHInboundHandler, Error, UInt8, Void, TransportErrorHandler, NIOAny

### Community 10 - ".resize"
Cohesion: 0.14
Nodes (9): App, Language, Muxi, MuxiApp, Int, TerminalHostView, Scene, SwiftUI (+1 more)

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "State"
Cohesion: 0.16
Nodes (10): AnyObject, TerminalSession, Error, UInt8, TerminalTransport, TransportEvent, connected, data (+2 more)

### Community 13 - "SSHTransport"
Cohesion: 0.33
Nodes (6): State, csi, escape, ground, osc, oscEscape

### Community 14 - "TerminalSession"
Cohesion: 0.28
Nodes (4): AsyncStream, Channel, EventLoopGroup, SSHTransport

### Community 15 - "Foundation"
Cohesion: 0.32
Nodes (6): ConnectionView, Void, TerminalScreen, ConnectionProfile, Int, View

### Community 19 - "Memory Maintenance"
Cohesion: 0.33
Nodes (5): Add/update threshold, Discovery Model, Maintenance Actions, Memory Maintenance, Style

### Community 20 - "CODING AGENTS: READ THIS FIRST"
Cohesion: 0.40
Nodes (4): About the design files, Bundle contents, CODING AGENTS: READ THIS FIRST, What you should do — IMPORTANT

### Community 26 - "Foundation"
Cohesion: 0.20
Nodes (5): Foundation, NIOCore, NIOPosix, NIOSSH, os

### Community 27 - "State"
Cohesion: 0.29
Nodes (6): State, csi, escape, ground, osc, oscEscape

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.40
Nodes (4): Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.40
Nodes (4): Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.33
Nodes (4): EventLoopPromise, AcceptAllHostKeysDelegate, NIOSSHClientServerAuthenticationDelegate, NIOSSHPublicKey

### Community 46 - "Muxi"
Cohesion: 0.33
Nodes (5): Architecture, Current scope, Environment, Muxi, Verification

## Knowledge Gaps
- **111 isolated node(s):** `Architecture`, `Environment`, `Verification`, `Current scope`, `01 — Shrink the terminal cell to eight bytes` (+106 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **22 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `TerminalView`, `TerminalBuffer`, `.begin`, `Key`, `VTParserTests`, `Foundation`?**
  _High betweenness centrality (0.182) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `.begin`, `.resize`, `State`?**
  _High betweenness centrality (0.134) - this node is a cross-community bridge._
- **Why does `TerminalBuffer` connect `TerminalBuffer` to `.begin`, `String`?**
  _High betweenness centrality (0.066) - this node is a cross-community bridge._
- **Are the 6 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 6 INFERRED edges - model-reasoned connections that need verification._
- **What connects `Architecture`, `Environment`, `Verification` to the rest of the system?**
  _111 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `TerminalView` be split into smaller, more focused modules?**
  _Cohesion score 0.060073260073260075 - nodes in this community are weakly interconnected._
- **Should `TerminalBuffer` be split into smaller, more focused modules?**
  _Cohesion score 0.06993006993006994 - nodes in this community are weakly interconnected._