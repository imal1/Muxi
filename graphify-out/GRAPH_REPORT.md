# Graph Report - Muxi  (2026-08-08)

## Corpus Check
- 67 files · ~55,246 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 670 nodes · 1387 edges · 53 communities (26 shown, 27 thin omitted)
- Extraction: 94% EXTRACTED · 6% INFERRED · 0% AMBIGUOUS · INFERRED: 80 edges (avg confidence: 0.77)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `7d4b3210`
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
- MuxiApp
- TerminalCell
- TerminalColor
- TerminalSnapshot
- UIPress
- Void

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 73 edges
2. `TerminalBuffer` - 53 edges
3. `TerminalBuffer` - 42 edges
4. `TerminalCell` - 37 edges
5. `VTParser` - 26 edges
6. `VTParser` - 24 edges
7. `String` - 21 edges
8. `Key` - 19 edges
9. `TerminalSnapshot` - 17 edges
10. `TerminalColor` - 14 edges

## Surprising Connections (you probably didn't know these)
- `swiftVersionSummary()` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift
- `TerminalBuffer` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/TerminalBuffer.swift → Muxi/TerminalUI/TerminalView.swift
- `TerminalSnapshot` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/TerminalBuffer.swift → Muxi/TerminalUI/TerminalView.swift
- `TerminalEngine` --calls--> `TerminalBuffer`  [INFERRED]
  Muxi/Session/TerminalEngine.swift → Muxi/TerminalCore/TerminalBuffer.swift
- `TerminalEngine` --calls--> `VTParser`  [INFERRED]
  Muxi/Session/TerminalEngine.swift → Muxi/TerminalCore/VTParser.swift

## Import Cycles
- None detected.

## Communities (53 total, 27 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.06
Nodes (41): Any, CGContext, CGFloat, CGPoint, CGRect, ClosedRange, Comparable, Hashable (+33 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.11
Nodes (11): MouseTrackingMode, ArraySlice, CellSnapshotMode, Character, IndexSet, Int, ScrollbackSnapshotMode, TerminalCell (+3 more)

### Community 2 - ".begin"
Cohesion: 0.06
Nodes (37): Equatable, StaticString, TerminalSignposts, Bool, CellSnapshotMode, Int, ScrollbackSnapshotMode, StaticString (+29 more)

### Community 3 - "Key"
Cohesion: 0.06
Nodes (29): Key, control, deleteForward, down, end, enter, escape, function (+21 more)

### Community 4 - "VTParser"
Cohesion: 0.29
Nodes (6): Bool, Int, UInt8, TerminalBuffer, UInt32, VTParser

### Community 5 - "VTParserTests"
Cohesion: 0.10
Nodes (8): Muxi, Int, TerminalSnapshot, TerminalBufferTests, Int, TerminalSnapshot, VTParserTests, XCTest

### Community 6 - "check.sh"
Cohesion: 0.27
Nodes (18): acquire_xcodegen_lock(), fail(), is_simulator_booted(), is_xcode_platform_unavailable(), pass(), release_xcodegen_lock(), run_in_root_or_fail(), run_or_fail() (+10 more)

### Community 7 - "String"
Cohesion: 0.22
Nodes (20): BenchResult, makeControlMixedBytes(), makeLogBytes(), makeTUIRepaintBytes(), makeUTF8Bytes(), measure(), parseWorkload(), printResult() (+12 more)

### Community 8 - "support.js"
Cohesion: 0.07
Nodes (52): boot(), cdnScriptFor(), collectProps(), compileAttr(), compileTemplate(), contentKey(), createComponentFactory(), createExternalModules() (+44 more)

### Community 9 - "SSHTransport.swift"
Cohesion: 0.27
Nodes (8): ChannelHandlerContext, ChannelInboundHandler, SSHInboundHandler, Error, UInt8, Void, TransportErrorHandler, NIOAny

### Community 10 - ".resize"
Cohesion: 0.25
Nodes (5): Language, Muxi, Int, TerminalHostView, UIViewRepresentable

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
Cohesion: 0.24
Nodes (6): AsyncStream, Channel, EventLoopGroup, SSHTransport, Int, TerminalWindowSize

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
Cohesion: 0.07
Nodes (15): Bool, UnicodeScalar, TerminalBuffer, TerminalSnapshot, Bool, UInt32, UInt8, UnicodeScalar (+7 more)

### Community 27 - "State"
Cohesion: 0.15
Nodes (8): Foundation, State, csi, escape, ground, osc, oscEscape, os

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.40
Nodes (4): Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.40
Nodes (4): Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.20
Nodes (7): EventLoopPromise, AcceptAllHostKeysDelegate, NIOCore, NIOPosix, NIOSSH, NIOSSHClientServerAuthenticationDelegate, NIOSSHPublicKey

### Community 46 - "Muxi"
Cohesion: 0.33
Nodes (5): Architecture, Current scope, Environment, Muxi, Verification

### Community 47 - "MuxiApp"
Cohesion: 0.33
Nodes (4): App, MuxiApp, Scene, SwiftUI

## Knowledge Gaps
- **114 isolated node(s):** `full`, `delta`, `full`, `delta`, `defaultForeground` (+109 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **27 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `TerminalView`, `TerminalBuffer`, `Key`, `VTParserTests`, `Foundation`, `Foundation`?**
  _High betweenness centrality (0.162) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `.begin`, `String`, `.resize`, `State`, `Foundation`?**
  _High betweenness centrality (0.136) - this node is a cross-community bridge._
- **Why does `TerminalBuffer` connect `Foundation` to `TerminalBuffer`, `.begin`, `String`?**
  _High betweenness centrality (0.077) - this node is a cross-community bridge._
- **Are the 4 inferred relationships involving `TerminalBuffer` (e.g. with `TerminalEngine` and `.testBrightColoursMapToTheUpperEight()`) actually correct?**
  _`TerminalBuffer` has 4 INFERRED edges - model-reasoned connections that need verification._
- **Are the 6 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 6 INFERRED edges - model-reasoned connections that need verification._
- **Are the 6 inferred relationships involving `TerminalCell` (e.g. with `.scrollUp()` and `.takeDirtySnapshot()`) actually correct?**
  _`TerminalCell` has 6 INFERRED edges - model-reasoned connections that need verification._
- **What connects `full`, `delta`, `full` to the rest of the system?**
  _114 weakly-connected nodes found - possible documentation gaps or missing edges._