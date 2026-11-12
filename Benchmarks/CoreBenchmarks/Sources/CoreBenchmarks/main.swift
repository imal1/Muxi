import Foundation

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

/// A pager or editor scrolling its text inside a region while the status line
/// stays put: line feed at the region's bottom, a highlighted line, the status
/// line repainted.
func makeEditorScrollBytes(lines: Int) -> [UInt8] {
    var text = "\u{1b}[?1049h\u{1b}[1;23r"
    for line in 0..<lines {
        text += "\u{1b}[23;1H\n\u{1b}[38;5;\(130 + line % 20)m\(line)\u{1b}[0m  let value = compute(\(line)) // note\u{1b}[K"
        text += "\u{1b}[24;1H\u{1b}[7m notes.swift  \(line),1  \u{1b}[0m\u{1b}[K"
    }
    return Array(text.utf8)
}

/// Syntax highlighting: a colour change every word, as vim, `ls --color` and
/// `git diff` write.
func makeHighlightBytes(rows: Int) -> [UInt8] {
    var text = ""
    let words = ["func", "let", "value", "=", "compute", "(", "x", ")", "return", "self"]
    for row in 0..<rows {
        text += "\u{1b}[\(row + 1);1H"
        for (index, word) in words.enumerated() {
            text += "\u{1b}[38;5;\((row * 7 + index * 13) % 256)m\(word)\u{1b}[39m "
        }
        text += "\u{1b}[K"
    }
    return Array(text.utf8)
}

/// An editor shifting lines rather than repainting them.
func makeLineShiftBytes(repetitions: Int) -> [UInt8] {
    var text = ""
    for index in 0..<repetitions {
        text += "\u{1b}[\(index % 20 + 2);1H\u{1b}[2Linserted \(index)\u{1b}[\(index % 15 + 4);1H\u{1b}[M"
    }
    return Array(text.utf8)
}

func makeCJKBytes(lines: Int) -> [UInt8] {
    let sample = "终端里的中文编辑：光标、宽字符和换行都要对齐。"
    return Array((0..<lines).map { "\($0) \(sample)\r\n" }.joined().utf8)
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

/// A log longer than the scrollback limit: every line past the limit drops the
/// oldest one, which is where a build log or `seq 1 100000` spends its time.
func scrollbackOverflow(iterations: Int) -> BenchResult {
    let bytes = makeLogBytes(lines: 12_000, width: 80)
    return measure("scrollback_overflow", iterations: iterations, bytesPerIteration: bytes.count) {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 80, rows: 24, maxScrollbackRows: 5_000)
        parser.parse(bytes, into: buffer)
        _ = buffer.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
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

let results = [
    parseWorkload(bytes: makeLogBytes(lines: 500, width: 80), iterations: 20, name: "plain_log_output"),
    parseWorkload(bytes: makeTUIRepaintBytes(rows: 24, cols: 80), iterations: 200, name: "tui_full_repaint"),
    parseWorkload(bytes: makeUTF8Bytes(repetitions: 500), iterations: 40, name: "utf8_mixed_scalars"),
    parseWorkload(bytes: makeControlMixedBytes(repetitions: 300), iterations: 40, name: "csi_osc_mixed_stream"),
    snapshotSmallUpdate(iterations: 10_000),
    snapshotLargeUpdate(iterations: 500),
    scrollbackPressure(iterations: 20),
    visibleCOWAfterSnapshot(iterations: 10_000),
    scrollbackCOWAfterSnapshot(iterations: 200),
    scrollbackOverflow(iterations: 3),
    parseWorkload(bytes: makeEditorScrollBytes(lines: 400), iterations: 20, name: "editor_region_scroll"),
    parseWorkload(bytes: makeHighlightBytes(rows: 24), iterations: 300, name: "syntax_highlight_repaint"),
    parseWorkload(bytes: makeLineShiftBytes(repetitions: 500), iterations: 40, name: "insert_delete_lines"),
    parseWorkload(bytes: makeCJKBytes(lines: 400), iterations: 20, name: "cjk_text_lines")
]

print("Muxi CoreBenchmarks")
print("swift=\(swiftVersionSummary())")
print("machine=\(Host.current().localizedName ?? "unknown")")
for result in results {
    printResult(result)
}
