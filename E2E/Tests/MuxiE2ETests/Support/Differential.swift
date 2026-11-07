import Foundation
import XCTest
@testable import Muxi
@testable import MuxiE2EKit

let ESC = "\u{1b}"
let CSI = "\u{1b}["
let OSC = "\u{1b}]"
let ST = "\u{1b}\\"
let BEL = "\u{07}"

func requireTmux() throws -> Tmux {
    guard let tmux = Tmux.shared else {
        throw XCTSkip("tmux is not installed; the differential suites need it as the oracle")
    }
    return tmux
}

/// The bench's core assertion: these bytes, written into a fresh terminal, leave
/// Muxi's screen exactly as they leave tmux's. Checked whole, a byte at a time,
/// and in random pieces, because the host's output reaches the app in whatever
/// pieces the network chose.
func assertRendersLikeOracle(
    _ text: String,
    cols: Int = 24,
    rows: Int = 8,
    options: CompareOptions = CompareOptions(),
    chunkings: [MuxiTerminal.Chunking] = [.whole, .bytewise, .random(maxChunk: 7)],
    file: StaticString = #filePath,
    line: UInt = #line
) throws {
    try assertRendersLikeOracle(Array(text.utf8), cols: cols, rows: rows, options: options, chunkings: chunkings, file: file, line: line)
}

func assertRendersLikeOracle(
    _ bytes: [UInt8],
    cols: Int = 24,
    rows: Int = 8,
    options: CompareOptions = CompareOptions(),
    chunkings: [MuxiTerminal.Chunking] = [.whole, .bytewise, .random(maxChunk: 7)],
    file: StaticString = #filePath,
    line: UInt = #line
) throws {
    let tmux = try requireTmux()
    let oracle = try tmux.render(bytes, cols: cols, rows: rows)
    for chunking in chunkings {
        let muxi = MuxiTerminal(cols: cols, rows: rows)
        muxi.feed(bytes, chunking: chunking)
        let diff = ScreenDiff.compare(expected: oracle, actual: muxi.screen, options: options)
        if !diff.isEmpty {
            let model = ScreenDiff.compare(expected: oracle, actual: muxi.modelScreen, options: options)
            XCTFail("""
            Muxi differs from tmux (\(chunking)) for \(EditorSession.escaped(bytes.prefix(300)))
            \(diff)
            — oracle —
            \(oracle.text)
            — muxi —
            \(muxi.screen.text)
            \(model.isEmpty ? "(model buffer agrees: delta path)" : "")
            """, file: file, line: line)
            return
        }
    }
}

/// For an editor scenario: the screens agree now, and if not, says where.
func assertScreensMatch(
    _ session: EditorSession,
    _ options: CompareOptions = CompareOptions(),
    _ context: String = "",
    file: StaticString = #filePath,
    line: UInt = #line
) {
    let diff = session.difference(options)
    if !diff.isEmpty {
        XCTFail("""
        \(context.isEmpty ? "" : context + ": ")Muxi's screen differs from tmux's
        \(diff)
        \(session.diagnosis(options))
        """, file: file, line: line)
    }
}
