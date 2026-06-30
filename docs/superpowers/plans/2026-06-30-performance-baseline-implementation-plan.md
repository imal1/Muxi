# Muxi Performance Baseline Implementation Plan

Date: 2026-06-30
Design: `docs/superpowers/specs/2026-06-30-performance-baseline-design.md`
Status: Ready for implementation

## Objective

Build the engineering baseline that lets Muxi pursue extreme terminal performance and near-zero perceived rendering latency without guessing. This plan turns the approved design into small implementation slices. It intentionally starts with verification, benchmarks, and documentation before product features or renderer replacement.

## Current State

The repository has one committed design document. The app source, tests, project configuration, README, and architecture doc are currently untracked. The next implementation pass should preserve that source work, add ignore rules for generated/local artifacts, and establish a clean baseline commit before adding benchmark infrastructure.

Relevant current code paths:

- Input write path: `TerminalSession.attach(_:)` assigns `TerminalView.inputSink` directly to `TerminalTransport.write`.
- Output parse path: `TerminalSession.handle(_:)` sends transport bytes into `TerminalEngine.feed`.
- Engine batching: `TerminalEngine.feed` parses on the engine queue and emits ordinary output through queue-tail coalesced snapshots.
- Snapshot cost target: `TerminalBuffer.takeDirtySnapshot()` sends full cells for initial/resize snapshots and visible/scrollback deltas for ordinary output snapshots.
- Renderer target: `TerminalView.apply(_:)` updates snapshot state and `TerminalView.draw(_:)` draws dirty rows.

## Implementation Slices

### Slice 1: Repository And Ignore Baseline

Purpose: make the repository usable before adding more files.

Tasks:

- Add `.gitignore` for local/generated files:
  - `.DS_Store`
  - `DerivedData/`
  - `.build/`
  - `.swiftpm/`
  - `*.xcuserstate`
  - `xcuserdata/`
  - `.code-review-graph/graph.db`
  - benchmark raw output artifacts
- Decide generated project handling:
  - Treat `Muxi.xcodeproj/` as generated from `project.yml` and ignore it unless implementation discovers XcodeGen is not reliable enough for this project.
- Stage and commit the real project baseline:
  - `Muxi/`
  - `MuxiTests/`
  - `README.md`
  - `docs/ARCHITECTURE.md`
  - `project.yml`
  - `.gitignore`

Verification:

```sh
git status --short
git check-ignore .DS_Store Muxi.xcodeproj/project.pbxproj .code-review-graph/graph.db
```

Done when:

- Local/generated files are ignored.
- Source, tests, docs, and project config are tracked.
- `git status --short` contains no important untracked source files.

### Slice 2: Quick Check Script

Purpose: create one fast local command that reports what can be verified on the current machine.

Tasks:

- Add `Scripts/check.sh`.
- Make the script strict enough for real failures:
  - `set -u`
  - explicit error reporting
  - readable section output
- Make unsupported tooling explicit skips:
  - missing `xcodegen`
  - missing full Xcode
  - missing iOS SDK
- Include checks that work in this environment:
  - resource JSON validation with `jq` when available
  - pure terminal-core compile harness with `swiftc`
  - optional `xcodegen generate`
  - optional `xcodebuild -list`
- Avoid claiming simulator/device coverage when unavailable.

Verification:

```sh
chmod +x Scripts/check.sh
Scripts/check.sh
```

Done when:

- The script exits non-zero for real failures.
- Missing platform tooling is printed as `SKIP`, not silent success.
- The output gives a clear summary of pass/skip/fail sections.

### Slice 3: Performance Documentation

Purpose: create the living page that future benchmark and device profiling results update.

Tasks:

- Add `docs/PERFORMANCE.md`.
- Include:
  - performance goals
  - input latency contract
  - output throughput metrics
  - rendering frame budgets
  - allocation/memory notes
  - benchmark scenarios
  - device profiling checklist
  - result table template
  - known bottleneck section
- Seed known bottlenecks from current code:
  - previous full `cells` and `scrollbackCells` copies in ordinary `TerminalBuffer.takeDirtySnapshot()` output
  - repeated per-cell attributed string drawing in `TerminalView.draw(_:)`
  - previous fixed 4 ms large-output coalescing policy in `TerminalEngine`

Verification:

```sh
rg -n "Input Latency|Output Throughput|Rendering|Allocations|Known Bottlenecks" docs/PERFORMANCE.md
```

Done when:

- A developer can run checks and know where to record benchmark results.
- Device profiling has concrete Instruments steps.

### Slice 4: Core Benchmark Harness

Purpose: measure terminal core without UIKit, simulator boot, or SSH.

Tasks:

- Add `Benchmarks/CoreBenchmarks/`.
- Prefer a SwiftPM-style command-line target.
- Wire benchmark sources so they compile the current `TerminalCore` files directly or through a small shared target if implementation chooses to introduce one.
- Include workloads:
  - plain log output
  - TUI-style full-screen repaint
  - UTF-8 mixed scalar workload
  - CSI/OSC mixed workload
  - dirty snapshot after small update
  - dirty snapshot after large update
  - scrollback pressure workload
- Print stable, comparable output:
  - workload name
  - bytes processed
  - iterations
  - elapsed time
  - bytes/sec where applicable
  - snapshots/sec or microseconds/snapshot where applicable
- Keep raw generated outputs ignored by git.

Verification:

```sh
swift run --package-path Benchmarks/CoreBenchmarks CoreBenchmarks
```

Fallback if SwiftPM layout cannot import current source cleanly:

```sh
swiftc Muxi/TerminalCore/*.swift Benchmarks/CoreBenchmarks/main.swift -O -o /tmp/muxi-core-bench
/tmp/muxi-core-bench
```

Done when:

- Benchmarks run without UIKit.
- At least one large-output and one TUI-style workload produce numbers.
- Results can be copied into `docs/PERFORMANCE.md`.

### Slice 5: Check Script Integrates Benchmarks

Purpose: make performance measurement discoverable while keeping quick checks fast.

Tasks:

- Add optional benchmark mode to `Scripts/check.sh`.
- Keep default quick check short.
- Add one explicit command for benchmarks, such as:

```sh
Scripts/check.sh --bench
```

- Ensure benchmark failures fail the script only when benchmark mode is requested.

Verification:

```sh
Scripts/check.sh
Scripts/check.sh --bench
```

Done when:

- Default check remains quick.
- Benchmark mode runs the core benchmark harness and prints copyable results.

### Slice 6: Baseline Result Recording

Purpose: turn benchmark output into project knowledge.

Tasks:

- Run the benchmark harness.
- Add the first result summary to `docs/PERFORMANCE.md`.
- Record environment details:
  - date
  - machine
  - Swift version
  - build mode
  - command used
- Note that these are local baseline values, not final thresholds.

Verification:

```sh
rg -n "2026-06-30|Baseline Results|Command" docs/PERFORMANCE.md
```

Done when:

- `docs/PERFORMANCE.md` contains the first measured baseline.
- The numbers are clearly labeled as local baseline data.

### Slice 7: App-Side Signpost Plan Stub

Purpose: prepare Phase 2 and Phase 3 without mixing renderer optimization into M0/M1.

Tasks:

- Add a short section to `docs/PERFORMANCE.md` that names future signpost points:
  - input begin in `TerminalView.insertText`, `deleteBackward`, and `pressesBegan`
  - transport write in `TerminalSession.attach`
  - parse begin/end in `TerminalEngine.feed`
  - snapshot delivery
  - `TerminalView.apply`
  - `TerminalView.draw`
- Do not add app instrumentation code in this initial baseline unless the previous slices are complete and stable.

Verification:

```sh
rg -n "Signpost|TerminalView.apply|TerminalEngine.feed|transport.write" docs/PERFORMANCE.md
```

Done when:

- Phase 2 and Phase 3 instrumentation points are documented.
- No renderer rewrite has been introduced.

## Commit Plan

Use small commits that each leave the project understandable:

1. `Add repository ignore baseline`
2. `Track initial Muxi project sources`
3. `Add local verification script`
4. `Document performance verification workflow`
5. `Add terminal core benchmark harness`
6. `Record initial core benchmark baseline`

If the repository baseline commit naturally combines commits 1 and 2, keep the commit message explicit about both ignore rules and tracked source baseline.

## Verification Gates

Before considering this implementation plan complete, verify:

```sh
git status --short
Scripts/check.sh
Scripts/check.sh --bench
rg -n "Baseline Results|Known Bottlenecks|Device Profiling|Signpost" docs/PERFORMANCE.md
```

Expected evidence:

- Local/generated files are ignored.
- Project source and tests are tracked.
- Quick check runs and reports pass/skip/fail clearly.
- Benchmark mode runs or reports a real actionable failure.
- Performance documentation contains goals, workflow, known bottlenecks, and baseline results.

## Out Of Scope For This Plan

- Keychain-backed credentials.
- Private key auth.
- Connection profile UI.
- Reconnect behavior.
- Unicode width implementation.
- OSC 8 hyperlinks.
- Mosh transport.
- CoreText or Metal renderer replacement.
- App-side signpost implementation beyond documented insertion points.
