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

The script reports `PASS`, `SKIP`, and `FAIL` sections. Missing full Xcode, the iPhoneOS SDK, or an eligible iOS build destination is reported as `SKIP`, not silent success.

For the minimum deployable build gate, run:

```sh
Scripts/check.sh --app-build
```

This adds a generic iOS app build with code signing disabled. A passing app build proves the generated Xcode project can compile the deployable target on the current machine. A skipped app build means the local Xcode installation still lacks an eligible iOS platform, runtime, or destination, so deployability is not yet verified.

For the simulator deployability gate, run:

```sh
Scripts/check.sh --sim-build
```

This adds a generic iOS Simulator app build with code signing disabled. A passing simulator build proves the generated Xcode project can compile the app bundle for the installed simulator runtime. It does not replace real device build and profiling evidence.

For the simulator runtime smoke gate, run:

```sh
Scripts/check.sh --sim-smoke
```

This builds the simulator app in a temporary DerivedData directory, boots an available iPhone simulator, installs the app, launches `dev.imali.Muxi`, terminates it, and shuts down the simulator if the script booted it. Each `simctl` step has a timeout so a CoreSimulator hang fails explicitly instead of blocking the check indefinitely.

If Xcode reports that the matching iOS platform is not installed, install it from Xcode Settings > Components or run:

```sh
xcodebuild -downloadPlatform iOS
```

For performance regression checks, run:

```sh
Scripts/check.sh --bench
```

Benchmark mode is separate from the deployable app build gate so fast local checks stay usable during terminal-core work.

## Minimum Deployable Performance MVP

The smallest deployable version is not feature-complete SSH product polish. It is the current terminal app with explicit evidence that the low-latency architecture still holds and the generated iOS app can build.

Required evidence:

- `Scripts/check.sh` passes with no failures.
- `Scripts/check.sh --bench` passes and prints comparable core benchmark numbers.
- `Scripts/check.sh --app-build` passes on a machine with an eligible iOS destination.
- `Scripts/check.sh --sim-build` passes on a machine with an eligible iOS Simulator destination.
- `Scripts/check.sh --sim-smoke` passes on a machine with an eligible iOS Simulator destination.
- UIKit terminal files typecheck against the iPhoneOS SDK when renderer changes land.
- Device profiling records `TerminalView.draw`, `TerminalView.apply`, `TerminalEngine.feed`, and `TerminalSession.transportWrite` signposts before claiming frame-stable rendering.

Current local deployability status:

- Date: 2026-07-01
- The iPhoneOS SDK is visible to `xcrun`.
- `xcodebuild -downloadPlatform iOS` installed iOS 26.5 simulator/runtime support.
- `xcodebuild -showdestinations` reports eligible iOS and iOS Simulator destinations.
- `Scripts/check.sh --app-build` passes with `PASS: 14`, `SKIP: 0`, `FAIL: 0`.
- `Scripts/check.sh --sim-build` passes with `PASS: 14`, `SKIP: 0`, `FAIL: 0`.
- `Scripts/check.sh --sim-smoke` passes with `PASS: 14`, `SKIP: 0`, `FAIL: 0`; `simctl launch` returned an app PID on iPhone 17.
- `Scripts/check.sh --sim-smoke` treats a CoreSimulator hang as an explicit timeout failure.

Current device profiling readiness:

- Date: 2026-07-01
- `xcrun devicectl list devices` reports no connected iOS devices.
- `xcrun xctrace list devices` reports this Mac and iOS simulators only.
- `DEVELOPMENT_TEAM` is empty in `project.yml`, so real-device signing is not configured.
- `security find-identity -v -p codesigning` reports 0 valid signing identities.
- `~/Library/MobileDevice/Provisioning Profiles` contains 0 provisioning profiles.
- `xcodebuild -showBuildSettings` reports `PROVISIONING_PROFILE_REQUIRED = YES` for the app target.
- `xcrun xctrace list templates` reports `Time Profiler`, `Allocations`, and `Animation Hitches`. Use `Animation Hitches` for the frame-stability capture on this Xcode installation if a `Core Animation` template is not listed.
- Real-device performance completion remains unverified until a trusted device is connected, signing is configured, the app is run on device, and Instruments traces are recorded.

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
4. Record Animation Hitches, or Core Animation on Xcode installations that list that template, while repeating large output and TUI refresh.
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
- `TerminalEngine.snapshot.coalesced`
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

- Ordinary output snapshots carry visible-cell deltas, but full visible snapshots are still used for initial attach and resize so the UI cache can rebuild safely.
- Full scrollback snapshots are still used for initial attach and resize so the UI cache can rebuild safely.
- `TerminalView.draw(_:)` now coalesces contiguous draw runs and resolves row-local cell/selection state once per row, but main-thread render duration still needs device Instruments validation under real SSH output and TUI refresh.
- Large output snapshots are delivered from the engine queue tail without a fixed millisecond delay, but device profiling still needs to confirm main-thread frame stability under sustained output.
- `TerminalView.apply(_:)` can still invalidate the full view when the viewport is not at the bottom.
- Current rendering uses CoreGraphics/UIKit drawing; CoreText or Metal should be compared only after the current path is measured.

## Optimizations Landed

- `TerminalView.draw(_:)` caches `UIColor` lookups and text attribute dictionaries by terminal style, avoiding repeated per-cell color conversion and `[NSAttributedString.Key: Any]` allocation for common styles.
- Ordinary output snapshots now carry incremental scrollback deltas instead of the full scrollback buffer. `TerminalView` merges those deltas into a local scrollback cache, avoiding full-history copy-on-write pressure during continuous output.
- `TerminalBuffer.scrollUp(top:bottom:)` now shifts the visible region with one contiguous range replacement instead of one replacement per row, reducing allocation churn during continuous scroll output.
- Terminal input now passes owned byte arrays directly through `TerminalView`, `TerminalSession`, and `TerminalTransport`, avoiding the previous `ArraySlice` to `Array` copy in `SSHTransport.write`; fixed special-key sequences are cached after warmup.
- `TerminalView.draw(_:)` now coalesces same-style foreground text into row runs, fills only non-default or selected background runs, and avoids drawing the extra row that dirty-row invalidation previously included at exact row boundaries.
- `TerminalEngine.feed(_:deliver:)` no longer waits on a fixed 4 ms timer for larger output. It schedules one queue-tail coalesced snapshot and cancels stale queued deliveries when an immediate snapshot already carried the dirty rows.
- Ordinary output snapshots now carry visible-cell deltas for dirty rows. `TerminalView` merges those deltas into a local visible-cell cache, avoiding retained-snapshot copy-on-write pressure on the next buffer mutation.
- Cursor-only snapshots now invalidate at most the old and new cursor rows instead of falling back to a full-view redraw when no content rows are dirty.
- Selection changes now invalidate only the visible rows covered by the previous and next selection ranges, instead of redrawing the entire terminal view during drag selection or copy-clear.
- `TerminalView.draw(_:)` now resolves each visible/history row once and reuses a row-local selected-column range, reducing per-cell cached-row lookup and selection-boundary branching during CoreGraphics drawing.
- `TerminalCell` shrank from a measured 48 bytes to 8: a `UInt32` scalar plus three `UInt8` fields for foreground, background and flags, with a stride assertion in `TerminalCellTests` to keep it there. Per-session scrollback for 5000 rows at 120 columns falls from about 29 MB to under 5 MB. The parser writes scalars straight into the buffer, so the `Character` conversion — a heap allocation on combining sequences, on the engine queue — is gone; the parse-heavy scenarios below moved most.

- Scrolling moves cells in place with `memmove`. The "one contiguous range replacement" above passed `replaceSubrange` a slice of the array it was writing to; the slice held a second reference to the storage, so every line feed copied the whole screen before moving it. Inserting and deleting lines did the same per row.
- The scrollback drops its oldest rows by moving a start offset and compacts a quarter of the limit at a time. `removeFirst` on every line moved the entire history — 3 MB at 5000×80 — for each line of a log longer than the limit; `seq 1 100000` spent seconds there. The pending rows for the next delta are a count, since they are always the newest suffix of the history, rather than a second copy of every row appended.
- The view's grid cache drops history the same way, and `TerminalView` reads history rows as slices of its storage. Its per-snapshot `removeFirst` ran on the main thread.
- Dirty rows are a flag per row, turned into the snapshot's `IndexSet` once per snapshot. Every printed character used to insert into an `IndexSet` — on Darwin, an `NSMutableIndexSet` call.
- The parser hands runs of printable ASCII to `TerminalBuffer.printASCII`, which copies the style once, stores the cells through a pointer and marks the row dirty once. Valid UTF-8 sequences are decoded in place; only short or malformed ones go through the byte-at-a-time decoder.
- Character width tries the CJK, kana and Hangul blocks first, then the wide-range table, and only then the Unicode category lookup. Colon sub-parameters are a bitmask, not a second array.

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
- A log longer than the scrollback limit (`scrollback_overflow`).
- An editor scrolling inside a region with its status line repainted (`editor_region_scroll`).
- Syntax-highlighted repaint, a colour change per word (`syntax_highlight_repaint`).
- Insert-line/delete-line churn (`insert_delete_lines`).
- CJK text lines (`cjk_text_lines`).

To compare the core at any git ref with the working tree — both built with
today's workloads, runs alternating, medians compared:

```sh
docker run --rm -v "$PWD:/muxi" -w /muxi muxi-e2e:latest Scripts/bench-compare.sh <ref> 9
```

Run benchmarks with:

```sh
Scripts/check.sh --bench
```

If the benchmark harness is not available yet, the script should report an actionable failure in benchmark mode.

## Before and after the end-to-end fixes

The core as it was before the end-to-end bench (`2cfd9c4`) against the core
with every fix the bench prompted, 2026-11-08, Linux x86_64 container, Swift
6.1.3, release build, median of 9 alternating runs of `Scripts/bench-compare.sh`.
Lower is faster; every workload is faster.

| Scenario | Before (us/iter) | After (us/iter) | Change |
| --- | ---: | ---: | ---: |
| plain_log_output | 2673.028 | 360.379 | −86.5% |
| tui_full_repaint | 116.994 | 9.233 | −92.1% |
| utf8_mixed_scalars | 1095.028 | 627.677 | −42.7% |
| csi_osc_mixed_stream | 231.895 | 110.343 | −52.4% |
| dirty_snapshot_small_update | 0.996 | 0.508 | −49.0% |
| dirty_snapshot_large_update | 115.334 | 8.986 | −92.2% |
| scrollback_pressure | 1574.328 | 237.985 | −84.9% |
| visible_cow_after_snapshot | 1.093 | 0.602 | −44.9% |
| scrollback_cow_after_snapshot | 14.352 | 2.402 | −83.3% |
| scrollback_overflow | 1874048.090 | 9211.062 | −99.5% |
| editor_region_scroll | 1987.844 | 459.883 | −76.9% |
| syntax_highlight_repaint | 123.491 | 80.100 | −35.1% |
| insert_delete_lines | 2945.338 | 562.324 | −80.9% |
| cjk_text_lines | 1009.850 | 757.781 | −25.0% |

## Baseline Results

These values are local baselines, not final thresholds. Use them for before-and-after comparison until representative device and workload data exists.

Environment:

- Date: 2026-08-08
- Machine: 陈周均的MacBook Air
- Swift: Apple Swift version 6.4 (swiftlang-6.4.0.27.1 clang-2100.3.27.1)
- Command: `Scripts/check.sh --bench`
- Build mode: SwiftPM release benchmark target

After the eight-byte cell. The toolchain also moved from Swift 6.3.3 to 6.4 between the two runs, so these are not a clean single-variable comparison — treat the parse-heavy rows as directional, not attributable in full to the cell change.

| Scenario | Iterations | Elapsed | Per Iteration | Throughput |
| --- | ---: | ---: | ---: | ---: |
| plain_log_output | 20 | 55.100 ms | 2754.981 us | 13611708 bytes/sec |
| tui_full_repaint | 200 | 13.860 ms | 69.300 us | 30043199 bytes/sec |
| utf8_mixed_scalars | 40 | 33.120 ms | 828.008 us | 19927336 bytes/sec |
| csi_osc_mixed_stream | 40 | 5.618 ms | 140.443 us | 57169223 bytes/sec |
| dirty_snapshot_small_update | 10000 | 6.184 ms | 0.618 us | 10000 snapshots |
| dirty_snapshot_large_update | 500 | 28.972 ms | 57.944 us | 35931141 bytes/sec, 500 snapshots |
| scrollback_pressure | 20 | 17.453 ms | 872.638 us | 25783902 bytes/sec |
| visible_cow_after_snapshot | 10000 | 6.226 ms | 0.623 us | 11243024 bytes/sec, 10000 snapshots |
| scrollback_cow_after_snapshot | 200 | 0.921 ms | 4.607 us | 16280758 bytes/sec, 1177 retained scrollback rows |

Previous baseline, 2026-06-30, Swift 6.3.3, same machine and command:

| Scenario | Iterations | Elapsed | Per Iteration | Throughput |
| --- | ---: | ---: | ---: | ---: |
| plain_log_output | 20 | 294.414 ms | 14720.717 us | 2547430 bytes/sec |
| tui_full_repaint | 200 | 53.025 ms | 265.125 us | 7852906 bytes/sec |
| utf8_mixed_scalars | 40 | 493.602 ms | 12340.047 us | 1337110 bytes/sec |
| csi_osc_mixed_stream | 40 | 18.580 ms | 464.496 us | 17285408 bytes/sec |
| dirty_snapshot_small_update | 10000 | 12.921 ms | 1.292 us | 10000 snapshots |
| dirty_snapshot_large_update | 500 | 143.255 ms | 286.510 us | 7266773 bytes/sec, 500 snapshots |
| scrollback_pressure | 20 | 187.948 ms | 9397.423 us | 2394273 bytes/sec |
| visible_cow_after_snapshot | 10000 | 11.116 ms | 1.112 us | 6297158 bytes/sec, 10000 snapshots |
| scrollback_cow_after_snapshot | 200 | 9.819 ms | 49.094 us | 1527676 bytes/sec, 1177 retained scrollback rows |
