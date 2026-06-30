# Muxi Performance

Muxi treats terminal performance as a product requirement. Input must stay independent from rendering, output must be batched without starving the keyboard, and renderer work must be measured before it is replaced.

## Goals

- Key event to `TerminalTransport.write`: p95 under 1 ms, p99 under 2 ms on real devices.
- Output parsing and buffer mutation happen off the main thread on the engine queue.
- UIKit rendering applies snapshots on the main thread and draws dirty rows only.
- Core benchmarks produce comparable numbers before and after performance-sensitive changes.
- Device profiling records Time Profiler, Core Animation, and Allocations evidence before renderer rewrites.

## Quick Verification

Run:

```sh
Scripts/check.sh
```

The script reports `PASS`, `SKIP`, and `FAIL` sections. Missing full Xcode or the iPhoneOS SDK is reported as `SKIP`, not silent success.

## Input Latency

The synchronous input path is:

```text
TerminalView input event -> TerminalInputEncoder -> TerminalSession inputSink -> TerminalTransport.write
```

Rules:

- Input writes must not wait for parser work.
- Input writes must not wait for `TerminalBuffer` mutation.
- Input writes must not wait for snapshot delivery.
- Input writes must not wait for `TerminalView.apply(_:)` or `draw(_:)`.
- Special-key input should be near zero-allocation after warmup.

Targets:

| Metric | Target |
| --- | --- |
| key event to transport write p95 | < 1 ms |
| key event to transport write p99 | < 2 ms |
| dependency on output/rendering | none |

## Output Throughput

The output path is:

```text
Transport read -> TerminalEngine.feed -> VTParser -> TerminalBuffer -> TerminalSnapshot -> TerminalView.apply
```

Core benchmarks should track:

- Bytes parsed per second.
- Rows mutated per second.
- Dirty rows emitted per batch.
- Snapshot creation time.
- Scrollback pressure behavior.
- Allocation trend where tooling supports it.

Initial throughput numbers are local baselines, not final thresholds. Tighten them only after representative measurements exist.

## Rendering Stability

Rendering should stay dirty-row based until measurements prove a different renderer is needed.

Targets:

- No visible stalls during large output.
- No full redraw unless viewport, selection, resize, or mode state requires it.
- Main-thread drawing respects the frame budget:
  - 60 Hz: 16.67 ms.
  - 120 Hz: 8.33 ms.
- Renderer changes must compare against the current CoreGraphics baseline.

## Device Profiling Checklist

Use a real device when judging perceived latency.

1. Build and run Muxi on device with a Release or profiling configuration.
2. Connect to a low-latency SSH host.
3. Record Time Profiler while running:
   - shell prompt typing
   - `cat` or `yes`-style large output
   - `htop`, `vim`, or another full-screen TUI
   - scrollback pan when mouse reporting is off
4. Record Core Animation while repeating large output and TUI refresh.
5. Record Allocations while sending special keys, paste, large output, and alternate screen transitions.
6. Copy summary observations into the Baseline Results table below.

## Signposts

App-side instrumentation uses `OSLog` signposts under subsystem `dev.imali.Muxi` and category `TerminalPipeline`.

Implemented intervals:

- `TerminalView.insertText`
- `TerminalView.deleteBackward`
- `TerminalView.paste`
- `TerminalView.pressesBegan`
- `TerminalView.sendMouse`
- `TerminalView.sendFocus`
- `TerminalSession.transportWrite`
- `TerminalEngine.feed`
- `TerminalEngine.resize`
- `TerminalEngine.snapshot.initial`
- `TerminalEngine.snapshot.resize`
- `TerminalEngine.snapshot.immediate`
- `TerminalEngine.snapshot.deferred`
- `TerminalView.apply`
- `TerminalView.draw`

Use these signposts in Instruments to compare:

- input event handling against `TerminalSession.transportWrite`
- parser and buffer work inside `TerminalEngine.feed`
- snapshot copy cost in the `TerminalEngine.snapshot.*` intervals
- main-thread snapshot application in `TerminalView.apply`
- main-thread rendering cost in `TerminalView.draw`

The local quick check compiles and runs the non-UIKit `TerminalEngine` signpost path. Full `TerminalView` and `TerminalSession` signpost validation requires full Xcode and an iOS build.

## Known Bottlenecks To Measure

- `TerminalBuffer.takeDirtySnapshot()` shares visible `cells` and `scrollbackCells` through Swift copy-on-write; when the UI retains a snapshot, the next buffer mutation can pay the copy cost.
- `TerminalView.draw(_:)` still converts each visible character into a `String` for drawing.
- `TerminalEngine.feed(_:deliver:)` uses a fixed 4 ms coalescing delay for larger output.
- `TerminalView.apply(_:)` can invalidate the full view when the viewport is not at the bottom, selection changes, or no dirty rows are present.
- Current rendering uses CoreGraphics/UIKit drawing; CoreText or Metal should be compared only after the current path is measured.

## Optimizations Landed

- `TerminalView.draw(_:)` caches `UIColor` lookups and text attribute dictionaries by terminal style, avoiding repeated per-cell color conversion and `[NSAttributedString.Key: Any]` allocation for common styles.

## Benchmark Scenarios

Core benchmarks should include:

- Plain log output.
- TUI-style full-screen repaint.
- UTF-8 mixed scalar output.
- CSI/OSC mixed control stream.
- Dirty snapshot after small update.
- Dirty snapshot after large update.
- Scrollback pressure workload.
- Visible-cell copy-on-write pressure after a retained snapshot.
- Scrollback copy-on-write pressure after a retained snapshot.

Run benchmarks with:

```sh
Scripts/check.sh --bench
```

If the benchmark harness is not available yet, the script should report an actionable failure in benchmark mode.

## Baseline Results

These values are local baselines, not final thresholds. Use them for before-and-after comparison until representative device and workload data exists.

Environment:

- Date: 2026-06-30
- Machine: 陈周均的MacBook Air
- Swift: Apple Swift version 6.4 (swiftlang-6.4.0.23.5 clang-2100.3.23.3)
- Command: `Scripts/check.sh --bench`
- Build mode: SwiftPM release benchmark target

| Scenario | Iterations | Elapsed | Per Iteration | Throughput |
| --- | ---: | ---: | ---: | ---: |
| plain_log_output | 20 | 711.491 ms | 35574.569 us | 1054124 bytes/sec |
| tui_full_repaint | 200 | 125.898 ms | 629.489 us | 3307447 bytes/sec |
| utf8_mixed_scalars | 40 | 962.241 ms | 24056.028 us | 685899 bytes/sec |
| csi_osc_mixed_stream | 40 | 30.415 ms | 760.384 us | 10559133 bytes/sec |
| dirty_snapshot_small_update | 10000 | 11.420 ms | 1.142 us | 10000 snapshots |
| dirty_snapshot_large_update | 500 | 220.173 ms | 440.347 us | 4728091 bytes/sec, 500 snapshots |
| scrollback_pressure | 20 | 277.668 ms | 13883.375 us | 1620643 bytes/sec |
| visible_cow_after_snapshot | 10000 | 125.666 ms | 12.567 us | 557032 bytes/sec, 10000 snapshots |
| scrollback_cow_after_snapshot | 200 | 239.883 ms | 1199.415 us | 62530 bytes/sec, 1177 retained scrollback rows |
