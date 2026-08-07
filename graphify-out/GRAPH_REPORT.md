# Graph Report - Muxi  (2026-08-08)

## Corpus Check
- 71 files · ~56,801 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 744 nodes · 1552 edges · 55 communities (26 shown, 29 thin omitted)
- Extraction: 93% EXTRACTED · 7% INFERRED · 0% AMBIGUOUS · INFERRED: 106 edges (avg confidence: 0.78)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `210509da`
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
- AsyncStream
- NIOSSHPublicKey

## God Nodes (most connected - your core abstractions)
1. `TerminalView` - 71 edges
2. `TerminalBuffer` - 53 edges
3. `TerminalBuffer` - 42 edges
4. `TerminalCell` - 37 edges
5. `VTParser` - 26 edges
6. `TerminalSession` - 24 edges
7. `VTParser` - 24 edges
8. `String` - 21 edges
9. `KnownHostStore` - 20 edges
10. `FakeTransport` - 19 edges

## Surprising Connections (you probably didn't know these)
- `FakeTransport` --references--> `TransportEvent`  [EXTRACTED]
  MuxiTests/FakeTransport.swift → Muxi/Transport/TerminalTransport.swift
- `FakeTransport` --inherits--> `TerminalTransport`  [EXTRACTED]
  MuxiTests/FakeTransport.swift → Muxi/Transport/TerminalTransport.swift
- `FakeTransport` --references--> `TerminalWindowSize`  [EXTRACTED]
  MuxiTests/FakeTransport.swift → Muxi/Transport/TerminalTransport.swift
- `swiftVersionSummary()` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift → Muxi/TerminalUI/TerminalView.swift
- `TerminalBuffer` --references--> `String`  [EXTRACTED]
  Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/TerminalBuffer.swift → Muxi/TerminalUI/TerminalView.swift

## Import Cycles
- None detected.

## Communities (55 total, 29 thin omitted)

### Community 0 - "TerminalView"
Cohesion: 0.05
Nodes (41): Any, CGContext, CGFloat, CGPoint, CGRect, ClosedRange, Comparable, Hashable (+33 more)

### Community 1 - "TerminalBuffer"
Cohesion: 0.10
Nodes (12): MouseTrackingMode, ArraySlice, CellSnapshotMode, Character, IndexSet, Int, ScrollbackSnapshotMode, TerminalCell (+4 more)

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
Cohesion: 0.12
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
Cohesion: 0.33
Nodes (4): Language, Muxi, TerminalHostView, UIViewRepresentable

### Community 11 - ".validateHostKey"
Cohesion: 0.08
Nodes (25): Assistance, Assistance, Establishing a Session, Existing seam: terminal core, Further Notes, Hosts, Profiles and credentials, Implementation Decisions, Landing the Muxi interface design (+17 more)

### Community 12 - "State"
Cohesion: 0.15
Nodes (11): AnyObject, Duration, Error, String, UInt8, TerminalTransport, TransportEvent, connected (+3 more)

### Community 13 - "SSHTransport"
Cohesion: 0.19
Nodes (10): Int, String, UInt8, Void, TerminalSession, TerminalSessionTests, Never, ObservableObject (+2 more)

### Community 14 - "TerminalSession"
Cohesion: 0.20
Nodes (7): Channel, EventLoopGroup, SSHTransport, AsyncStream, Int, TerminalWindowSize, ConnectionProfile

### Community 15 - "Foundation"
Cohesion: 0.31
Nodes (4): FakeTransport, AsyncStream, Error, UInt8

### Community 19 - "Memory Maintenance"
Cohesion: 0.33
Nodes (5): Add/update threshold, Discovery Model, Maintenance Actions, Memory Maintenance, Style

### Community 20 - "CODING AGENTS: READ THIS FIRST"
Cohesion: 0.40
Nodes (4): About the design files, Bundle contents, CODING AGENTS: READ THIS FIRST, What you should do — IMPORTANT

### Community 26 - "Foundation"
Cohesion: 0.08
Nodes (14): Bool, UnicodeScalar, TerminalBuffer, Bool, UInt32, UInt8, UnicodeScalar, TerminalCell (+6 more)

### Community 27 - "State"
Cohesion: 0.06
Nodes (24): App, Foundation, ConnectionView, Void, TerminalScreen, MuxiApp, ConnectionProfile, Int (+16 more)

### Community 28 - "Session reports "connected" even when the Host refuses a PTY or shell"
Cohesion: 0.40
Nodes (4): Fix, Notes, Problem, Session reports "connected" even when the Host refuses a PTY or shell

### Community 29 - "Every Host key is accepted without verification"
Cohesion: 0.40
Nodes (4): Every Host key is accepted without verification, Fix, Notes, Problem

### Community 45 - ".connect"
Cohesion: 0.09
Nodes (26): Codable, CryptoKit, EventLoopPromise, Identifiable, LocalizedError, KnownHost, KnownHostsAuthenticationDelegate, KnownHostStore (+18 more)

### Community 46 - "Muxi"
Cohesion: 0.33
Nodes (5): Architecture, Current scope, Environment, Muxi, Verification

### Community 47 - "MuxiApp"
Cohesion: 0.50
Nodes (3): Bool, StaticString, UInt

## Knowledge Gaps
- **116 isolated node(s):** `NIOPosix`, `pseudoTerminalRefused`, `shellRefused`, `hostKeyChanged`, `stage` (+111 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **29 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TerminalView` connect `TerminalView` to `TerminalBuffer`, `.resize`, `Foundation`?**
  _High betweenness centrality (0.130) - this node is a cross-community bridge._
- **Why does `String` connect `String` to `TerminalView`, `TerminalBuffer`, `Key`, `VTParserTests`, `Foundation`, `State`?**
  _High betweenness centrality (0.126) - this node is a cross-community bridge._
- **Why does `TerminalCell` connect `Foundation` to `TerminalView`, `TerminalBuffer`, `.begin`?**
  _High betweenness centrality (0.076) - this node is a cross-community bridge._
- **Are the 4 inferred relationships involving `TerminalBuffer` (e.g. with `TerminalEngine` and `.testBrightColoursMapToTheUpperEight()`) actually correct?**
  _`TerminalBuffer` has 4 INFERRED edges - model-reasoned connections that need verification._
- **Are the 6 inferred relationships involving `TerminalBuffer` (e.g. with `parseWorkload()` and `scrollbackCOWAfterSnapshot()`) actually correct?**
  _`TerminalBuffer` has 6 INFERRED edges - model-reasoned connections that need verification._
- **Are the 6 inferred relationships involving `TerminalCell` (e.g. with `.scrollUp()` and `.takeDirtySnapshot()`) actually correct?**
  _`TerminalCell` has 6 INFERRED edges - model-reasoned connections that need verification._
- **What connects `NIOPosix`, `pseudoTerminalRefused`, `shellRefused` to the rest of the system?**
  _116 weakly-connected nodes found - possible documentation gaps or missing edges._