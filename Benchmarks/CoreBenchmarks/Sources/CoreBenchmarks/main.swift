import Foundation
import GhosttyVt

struct BenchResult {
    let name: String
    let iterations: Int
    let bytes: Int
    let elapsed: TimeInterval
    let detail: String

    var bytesPerSecond: Double {
        guard elapsed > 0 else { return 0 }
        return Double(bytes) / elapsed
    }
}

@discardableResult
func measure(
    _ name: String,
    iterations: Int,
    bytesPerIteration: Int = 0,
    detail: String = "",
    _ body: () -> Void
) -> BenchResult {
    let start = DispatchTime.now().uptimeNanoseconds
    for _ in 0..<iterations {
        body()
    }
    let end = DispatchTime.now().uptimeNanoseconds
    let elapsed = TimeInterval(end - start) / 1_000_000_000
    return BenchResult(
        name: name,
        iterations: iterations,
        bytes: bytesPerIteration * iterations,
        elapsed: elapsed,
        detail: detail
    )
}

func printResult(_ result: BenchResult) {
    let elapsedMS = result.elapsed * 1_000
    let perIterationUS = result.elapsed * 1_000_000 / Double(max(result.iterations, 1))
    var parts = [
        result.name,
        "iterations=\(result.iterations)",
        String(format: "elapsed_ms=%.3f", elapsedMS),
        String(format: "us_per_iteration=%.3f", perIterationUS)
    ]

    if result.bytes > 0 {
        parts.append("bytes=\(result.bytes)")
        parts.append(String(format: "bytes_per_sec=%.0f", result.bytesPerSecond))
    }

    if !result.detail.isEmpty {
        parts.append(result.detail)
    }

    print(parts.joined(separator: " | "))
}

func swiftVersionSummary() -> String {
    let process = Process()
    let pipe = Pipe()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = ["swift", "--version"]
    process.standardOutput = pipe
    process.standardError = Pipe()

    do {
        try process.run()
        process.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        let output = String(decoding: data, as: UTF8.self)
        return output.split(separator: "\n").first.map(String.init) ?? "unknown"
    } catch {
        return "unknown"
    }
}

func makeLogBytes(lines: Int, width: Int) -> [UInt8] {
    var text = ""
    let payload = String(repeating: "x", count: max(width - 12, 1))
    for line in 0..<lines {
        text += String(format: "%04d %@\r\n", line, payload)
    }
    return Array(text.utf8)
}

func makeTUIRepaintBytes(rows: Int, cols: Int) -> [UInt8] {
    var bytes = Array("\u{1b}[H".utf8)
    for row in 0..<rows {
        bytes += Array("\u{1b}[\(row + 1);1H".utf8)
        let label = String(format: "%02d ", row)
        let fill = String(repeating: Character(UnicodeScalar(UInt8(ascii: "A") + UInt8(row % 26))), count: max(cols - label.count, 1))
        bytes += Array((label + fill).utf8)
    }
    return bytes
}

func makeUTF8Bytes(repetitions: Int) -> [UInt8] {
    let sample = "ASCII 中 é 😀 かな 한글\r\n"
    return Array(String(repeating: sample, count: repetitions).utf8)
}

func makeControlMixedBytes(repetitions: Int) -> [UInt8] {
    var bytes: [UInt8] = []
    for index in 0..<repetitions {
        bytes += Array("\u{1b}[1;\((index % 8) + 30)m".utf8)
        bytes += Array("\u{1b}[\((index % 24) + 1);\((index % 80) + 1)H".utf8)
        bytes += Array("cell-\(index)\u{1b}[0m".utf8)
        if index % 25 == 0 {
            bytes += Array("\u{1b}]52;c;aGVsbG8=\u{07}".utf8)
        }
    }
    return bytes
}

func parseWorkload(bytes: [UInt8], iterations: Int, name: String) -> BenchResult {
    measure(name, iterations: iterations, bytesPerIteration: bytes.count) {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 80, rows: 24)
        parser.parse(bytes, into: buffer)
        _ = buffer.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
    }
}

func snapshotSmallUpdate(iterations: Int) -> BenchResult {
    let parser = VTParser()
    let buffer = TerminalBuffer(cols: 80, rows: 24)
    let bytes = Array("x".utf8)
    return measure("dirty_snapshot_small_update", iterations: iterations, detail: "snapshots=\(iterations)") {
        parser.parse(bytes, into: buffer)
        _ = buffer.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
    }
}

func snapshotLargeUpdate(iterations: Int) -> BenchResult {
    let bytes = makeTUIRepaintBytes(rows: 24, cols: 80)
    return measure("dirty_snapshot_large_update", iterations: iterations, bytesPerIteration: bytes.count, detail: "snapshots=\(iterations)") {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 80, rows: 24)
        parser.parse(bytes, into: buffer)
        _ = buffer.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
    }
}

func scrollbackPressure(iterations: Int) -> BenchResult {
    let bytes = makeLogBytes(lines: 300, width: 80)
    return measure("scrollback_pressure", iterations: iterations, bytesPerIteration: bytes.count) {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 80, rows: 24, maxScrollbackRows: 5_000)
        parser.parse(bytes, into: buffer)
        _ = buffer.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
    }
}

func visibleCOWAfterSnapshot(iterations: Int) -> BenchResult {
    let parser = VTParser()
    let buffer = TerminalBuffer(cols: 80, rows: 24)
    let fillBytes = makeTUIRepaintBytes(rows: 24, cols: 80)
    let mutationBytes = Array("\u{1b}[1;1HX".utf8)
    parser.parse(fillBytes, into: buffer)
    var retained = buffer.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)

    return measure("visible_cow_after_snapshot", iterations: iterations, bytesPerIteration: mutationBytes.count, detail: "snapshots=\(iterations)") {
        retained = buffer.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
        parser.parse(mutationBytes, into: buffer)
        _ = retained.cursorCol
    }
}

func scrollbackCOWAfterSnapshot(iterations: Int) -> BenchResult {
    let parser = VTParser()
    let buffer = TerminalBuffer(cols: 80, rows: 24, maxScrollbackRows: 5_000)
    let preloadBytes = makeLogBytes(lines: 1_200, width: 80)
    let mutationBytes = makeLogBytes(lines: 1, width: 80)
    parser.parse(preloadBytes, into: buffer)
    var retained = buffer.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
    let retainedRows = retained.scrollbackRows

    return measure("scrollback_cow_after_snapshot", iterations: iterations, bytesPerIteration: mutationBytes.count, detail: "retained_scrollback_rows=\(retainedRows)") {
        retained = buffer.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
        parser.parse(mutationBytes, into: buffer)
        _ = retained.scrollbackRows
    }
}

func ghosttyWorkload(bytes: [UInt8], iterations: Int, name: String) -> BenchResult {
    measure(name, iterations: iterations, bytesPerIteration: bytes.count) {
        let terminal = GhosttyTerminal(cols: 80, rows: 24)
        terminal.feed(bytes)
        _ = terminal.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
    }
}

let results = [
    parseWorkload(bytes: makeLogBytes(lines: 500, width: 80), iterations: 20, name: "plain_log_output"),
    ghosttyWorkload(bytes: makeLogBytes(lines: 500, width: 80), iterations: 20, name: "ghostty_plain_log_output"),
    parseWorkload(bytes: makeTUIRepaintBytes(rows: 24, cols: 80), iterations: 200, name: "tui_full_repaint"),
    ghosttyWorkload(bytes: makeTUIRepaintBytes(rows: 24, cols: 80), iterations: 200, name: "ghostty_tui_full_repaint"),
    parseWorkload(bytes: makeUTF8Bytes(repetitions: 500), iterations: 40, name: "utf8_mixed_scalars"),
    parseWorkload(bytes: makeControlMixedBytes(repetitions: 300), iterations: 40, name: "csi_osc_mixed_stream"),
    ghosttyWorkload(bytes: makeControlMixedBytes(repetitions: 300), iterations: 40, name: "ghostty_csi_osc_mixed_stream"),
    snapshotSmallUpdate(iterations: 10_000),
    snapshotLargeUpdate(iterations: 500),
    scrollbackPressure(iterations: 20),
    visibleCOWAfterSnapshot(iterations: 10_000),
    scrollbackCOWAfterSnapshot(iterations: 200)
]

print("Muxi CoreBenchmarks")
print("swift=\(swiftVersionSummary())")
print("machine=\(Host.current().localizedName ?? "unknown")")
for result in results {
    printResult(result)
}
