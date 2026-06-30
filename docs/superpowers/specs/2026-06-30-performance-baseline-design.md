# Muxi Performance Baseline Design

Date: 2026-06-30
Status: Draft for user review

## Goal

Muxi should become an iOS SSH terminal whose engineering baseline is built around extreme performance and near-zero perceived rendering latency. The next development phase should not optimize by guesswork. It should first make latency, throughput, frame stability, and allocation cost measurable, then use those measurements to guide renderer and input-path work.

This design prioritizes engineering discipline before product expansion. Keychain, private key auth, connection profiles, reconnect behavior, Unicode polish, OSC 8, Mosh, and tmux helpers remain important, but they should enter after performance gates exist.

## Current Context

The current project already has a clean architectural split:

- `TerminalCore` owns terminal cells, buffer mutation, dirty rows, modes, scrollback, and VT parsing.
- `TerminalUI` owns the UIKit terminal view, direct keyboard input, paste, selection, mouse reporting, focus reporting, and dirty-row drawing.
- `Transport` exposes byte-stream terminal I/O, with SSH implemented through `swift-nio-ssh`.
- `Session` connects transport events to parser, buffer, and renderer without coupling SSH to UI.
- `App` uses SwiftUI only as the connection shell.

The existing architecture already protects the most important rule: input must not wait for output rendering. The input path is direct:

```text
UIKeyInput / UIPress -> TerminalInputEncoder -> TerminalTransport.write
```

The output path is batched:

```text
Transport read -> engine queue -> VTParser -> TerminalBuffer -> dirty snapshot -> TerminalView.draw
```

The next plan should preserve this split and make it enforceable.

## Recommended Approach

Use a performance-contract-first engineering baseline.

This means Phase 0 and Phase 1 focus on repeatable validation and measurement before adding major features or replacing the renderer. Renderer experiments remain part of the plan, but CoreGraphics should be measured first. CoreText or Metal should be introduced only when data shows that drawing, rather than snapshot copying, queue scheduling, parser work, or buffer mutation, is the limiting factor.

## Phases

### Phase 0: Engineering Baseline

Create the minimum project infrastructure needed to make every future change verifiable.

Deliverables:

- A clean initial repository baseline with generated and local-only files ignored.
- A repeatable local check command.
- A documented verification model for machines with and without full Xcode.
- A performance documentation page that defines targets, tools, scenarios, and result recording.
- A terminal-core benchmark entry point that can run without UIKit.

Phase 0 is complete when a developer can answer:

- Does the terminal core still compile?
- Do the behavior tests still pass where the local environment supports them?
- Which checks were skipped because the machine lacks full Xcode or iOS SDK support?
- Where will benchmark and profiling results be recorded?

### Phase 1: Terminal Core Performance Baseline

Measure parser, buffer, scrollback, dirty-row snapshot, and batch behavior before optimizing.

Benchmark scenarios:

- Large plain-text output, such as continuous logs.
- Full-screen TUI refresh patterns.
- UTF-8 and wide-character workloads.
- Mixed CSI, OSC, printable text, and scrollback workloads.
- Dirty snapshot creation after small and large updates.

Initial outputs:

- Bytes parsed per second.
- Rows mutated per second.
- Dirty rows emitted per batch.
- Snapshot creation time.
- Allocation trend where available.

This phase should establish baseline numbers first. It should not prematurely set hard throughput thresholds before the project has real measurements.

### Phase 2: Low-Latency Rendering Path

Measure and optimize the existing rendering path before replacing it.

Focus areas:

- `TerminalEngine` batching policy.
- `TerminalView.apply(_:)` main-thread work.
- Dirty-row invalidation rectangles.
- Font metric caching.
- Attribute and color conversion cost.
- Snapshot copy cost.
- Main-thread draw duration under log output, scrollback, and TUI refresh.

The goal is stable perceived rendering: no visible stalls during remote output, scrollback, or TUI repaint. On 60 Hz devices, drawing should respect a 16.67 ms frame budget. On 120 Hz devices, rendering work should be designed with an 8.33 ms budget in mind.

Renderer abstraction should be introduced only when it clarifies measurement and comparison. CoreText or Metal experiments should be framed as measured alternatives to the current CoreGraphics renderer, not as a rewrite by default.

### Phase 3: Input Path Hardening

Treat input as the highest-priority path in the app.

Targets:

- Key event to `TerminalTransport.write` p95 under 1 ms.
- Key event to `TerminalTransport.write` p99 under 2 ms.
- Input write path must not wait for parser, buffer mutation, snapshot delivery, draw, or SSH read handling.
- Special-key input should be near zero-allocation after warmup.
- Paste, touch mouse reporting, focus reporting, and hardware keyboard handling must keep the same principle: encode and write quickly, then return.

This phase should add probes and regression checks around the input path. The result should be a clear contract that future features cannot violate.

### Phase 4: Product Features Behind Performance Gates

After the baseline and critical measurements exist, product-facing work can proceed safely.

Feature order:

1. Keychain-backed credentials and private key auth.
2. Connection profile management.
3. Disconnect, reconnect, and visible connection state.
4. Unicode width table, combining marks, and emoji sequence handling.
5. OSC 8 hyperlinks.
6. Mosh transport.
7. tmux/rmux helpers and profile actions.

Each feature must state:

- Which path it affects: input, output, parser, buffer, rendering, transport, or app shell.
- Which existing tests or benchmarks prove it did not regress core latency.
- Whether new tests or profiling scenarios are required.

## Performance Metrics

### Input Latency

Measure the synchronous path from keyboard or press event handling to `TerminalTransport.write`.

Target:

- p95 under 1 ms.
- p99 under 2 ms.
- No dependency on output processing or rendering.

### Output Throughput

Measure parser and buffer work on the engine queue.

Baseline metrics:

- Bytes per second.
- Rows per second.
- Dirty rows per second.
- Snapshot time per batch.

Initial work should record data rather than invent final thresholds. Thresholds can be tightened after baseline measurements from representative devices and workloads.

### Rendering Stability

Measure main-thread work from snapshot application through dirty-row drawing.

Targets:

- No visible stalls during large output.
- Dirty rows only; no full redraw unless the viewport or selection requires it.
- Frame-aware batching that protects input responsiveness.
- 60 Hz frame budget awareness: 16.67 ms.
- 120 Hz frame budget awareness: 8.33 ms.

### Allocation And Memory

Measure trends rather than absolute limits at first.

Targets:

- Special-key input path near zero-allocation after warmup.
- Parser avoids per-byte and avoidable per-scalar allocation.
- Snapshot design controls copy cost.
- Renderer work avoids rebuilding expensive attributes and metrics per cell when cacheable.

## Engineering Baseline

### Files And Directories

Add these artifacts in the next implementation plan:

- `.gitignore`
  Ignore local and generated files such as `.DS_Store`, DerivedData, Xcode user state, SwiftPM build output, and generated graph databases.

- `Scripts/check.sh`
  Run the fastest useful local validation. It should generate the Xcode project when tooling is available, validate resource JSON, compile or test the terminal core where possible, and clearly report skipped checks when full Xcode or the iOS SDK is unavailable.

- `docs/PERFORMANCE.md`
  Define metrics, benchmark scenarios, profiling checklists, current results, and known bottlenecks.

- `Benchmarks/CoreBenchmarks/`
  Host terminal-core benchmarks that do not depend on UIKit. These should cover parser throughput, dirty snapshot cost, scrollback, and representative terminal workloads.

### Verification Layers

Use three layers of verification.

1. Quick check

   A fast command for everyday changes. It should validate resources, compile the pure core when possible, and run small behavior checks.

2. Benchmark

   A repeatable performance command for before-and-after comparison. It should print stable numbers that can be copied into `docs/PERFORMANCE.md`.

3. Device profiling

   A documented manual workflow for real iOS devices using Instruments. It should cover Time Profiler, Core Animation, Allocations, and representative SSH/TUI scenarios.

## Milestones

### M0: Repeatable Verification Baseline

Complete `.gitignore`, initial repository baseline, `Scripts/check.sh`, `docs/PERFORMANCE.md`, and the benchmark entry point.

Success criteria:

- Local validation is one command.
- Unsupported checks are reported clearly.
- Generated/local-only files are not part of normal commits.
- Performance goals and profiling workflow are documented.

### M1: Terminal Core Benchmark Baseline

Benchmark parser, buffer, dirty snapshots, scrollback, UTF-8, and mixed control-sequence workloads.

Success criteria:

- Benchmarks produce comparable numeric output.
- At least one large-output workload and one TUI-style workload are covered.
- Baseline numbers are recorded in `docs/PERFORMANCE.md`.

### M2: Rendering Measurement And Optimization

Instrument and optimize `TerminalEngine -> TerminalView.apply -> draw`.

Success criteria:

- Main-thread apply and draw cost can be measured.
- Dirty-row rendering remains the default path.
- CoreGraphics bottlenecks are documented before any renderer replacement.
- CoreText or Metal experiments have clear comparison criteria.

### M3: Input Latency Contract

Add probes and regression checks for the input write path.

Success criteria:

- Input latency targets are documented and measurable.
- Input remains independent from output processing.
- Hardware keyboard, paste, mouse, and focus reporting respect the short-path contract.

### M4: Product Features Behind Gates

Add product features only after the measurement system can protect the terminal experience.

Success criteria:

- Each product feature states its affected paths.
- Each feature includes tests, benchmark notes, or profiling notes.
- Performance regressions are visible before they become architecture debt.

## Risks And Tradeoffs

### Do Not Rewrite Rendering First

CoreText and Metal may become necessary, but a renderer rewrite before measurement risks optimizing the wrong layer. CoreGraphics should be treated as the current baseline and measured honestly.

### Do Not Hide Product Work In Phase 0

Connection management and credential storage are important, but Phase 0 should remain focused on verification and performance infrastructure. Product work should not dilute the baseline.

### Do Not Freeze All Thresholds Too Early

Input latency can have hard targets now. Parser throughput, rendering stability, and allocation limits should begin as measured baselines and become stricter after real data exists.

### Keep SwiftUI Out Of Terminal Rendering

SwiftUI should remain the app shell and configuration UI. Terminal cells, rendering, input focus, mouse reporting, selection, and paste should stay in UIKit or lower-level rendering paths.

### Accept Environment Differences

The project may be opened on machines without full Xcode or the iOS SDK. The verification design should support core-only checks on those machines while documenting simulator and device profiling requirements separately.

## Non-Goals

- No web view terminal.
- No SwiftUI terminal cell rendering.
- No immediate Metal rewrite.
- No product feature expansion before performance gates.
- No coupling of SSH transport directly to UI.
- No macOS abstraction unless it directly improves the iOS terminal.

## Implementation Defaults

Use these defaults unless implementation work discovers a concrete blocker:

- Core benchmarks should use a SwiftPM-style command-line entry point so they can run without UIKit and without simulator/device boot.
- `Scripts/check.sh` should treat missing XcodeGen, full Xcode, or iOS SDK support as explicit skips, not silent success.
- App-side latency and rendering probes should use structured signposts where the platform supports them, because they integrate cleanly with Instruments.
- Benchmark summaries should be recorded in `docs/PERFORMANCE.md`; raw generated benchmark artifacts should be ignored by git.
