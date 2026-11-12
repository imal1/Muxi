import Foundation
@testable import Muxi

/// A real program in a real terminal, typed at through Muxi's keyboard path.
///
/// tmux supplies the pseudo-terminal: the program runs in one of its panes, every
/// byte it writes is copied out raw through `pipe-pane`, and keys go in as raw
/// bytes through `send-keys -H` — exactly the bytes Muxi's encoder produced. The
/// raw output is fed to a `MuxiTerminal` as it arrives, cut into random pieces the
/// way a network cuts it, while tmux renders the same output itself. At any point
/// the two screens can be compared, and the files the program wrote can be read.
final class EditorSession {
    let tmux: Tmux
    let name: String
    let pane: String
    private(set) var cols: Int
    private(set) var rows: Int
    let muxi: MuxiTerminal
    let directory: URL
    private let rawFile: URL
    private var offset = 0
    private let chunking: MuxiTerminal.Chunking
    /// Every byte typed, in order — printed with a failure so it can be replayed.
    private(set) var typed: [UInt8] = []

    init(
        _ command: String,
        cols: Int = 80,
        rows: Int = 24,
        environment: [String: String] = [:],
        files: [String: String] = [:],
        chunking: MuxiTerminal.Chunking = .random(maxChunk: 48),
        startupText: String? = nil
    ) throws {
        guard let tmux = Tmux.shared else { throw Command.Failure(arguments: ["tmux"], result: .init(status: 127, stdout: Data(), stderr: Data("tmux unavailable".utf8))) }
        self.tmux = tmux
        self.cols = cols
        self.rows = rows
        self.chunking = chunking
        name = tmux.nextName("edit")
        directory = tmux.scratchFile(name)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for (path, contents) in files {
            let url = directory.appendingPathComponent(path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(contents.utf8).write(to: url)
        }
        rawFile = tmux.scratchFile("\(name).raw")
        FileManager.default.createFile(atPath: rawFile.path, contents: nil)
        muxi = MuxiTerminal(cols: cols, rows: rows)

        // The program waits on a tmux channel until the output copy is attached,
        // so not one byte of its startup is missed.
        let gate = "\(name)-go"
        let shellCommand = "tmux -L \(tmux.socket) wait-for \(gate); exec \(command)"
        var arguments = ["new-session", "-d", "-s", name, "-x", "\(cols)", "-y", "\(rows)", "-c", directory.path]
        let env = ["TERM": "xterm-256color", "LANG": "en_US.UTF-8", "LC_ALL": "en_US.UTF-8", "HOME": directory.path]
            .merging(environment) { _, new in new }
        for (key, value) in env.sorted(by: { $0.key < $1.key }) {
            arguments += ["-e", "\(key)=\(value)"]
        }
        arguments += ["-P", "-F", "#{pane_id}", shellCommand]
        pane = try tmux.raw(arguments).text.trimmingCharacters(in: .whitespacesAndNewlines)
        try tmux.raw(["pipe-pane", "-O", "-t", pane, "cat >> '\(rawFile.path)'"])
        try tmux.raw(["wait-for", "-S", gate])
        pump(quiet: 0.3, timeout: 5)
        if let startupText {
            try waitFor(startupText)
        }
    }

    deinit {
        _ = try? tmux.raw(["kill-session", "-t", name], check: false)
    }

    // MARK: Typing

    func send(_ strokes: Keystroke..., quiet: TimeInterval = 0.12) {
        send(strokes, quiet: quiet)
    }

    func send(_ strokes: [Keystroke], quiet: TimeInterval = 0.12) {
        for stroke in strokes {
            if case .pause(let seconds) = stroke {
                pump(quiet: 0.02, timeout: 1)
                Thread.sleep(forTimeInterval: seconds)
                continue
            }
            // The keyboard reads the modes Muxi has, not the oracle's: it is
            // Muxi deciding what an arrow key sends.
            pump(quiet: 0.01, timeout: 0.2)
            let bytes = VirtualKeyboard.bytes(for: stroke, modes: muxi.screen.modes)
            write(bytes)
            if VirtualKeyboard.needsGap(after: stroke) {
                Thread.sleep(forTimeInterval: 0.06)
            }
        }
        pump(quiet: quiet, timeout: 5)
    }

    /// Types a command line and presses return.
    func run(_ command: String, quiet: TimeInterval = 0.2) {
        send(.type(command), .softReturn, quiet: quiet)
    }

    /// The window changes size, as when the keyboard appears or the phone turns:
    /// the program is told (SIGWINCH) and Muxi's grid follows.
    func resize(cols: Int, rows: Int) throws {
        try tmux.raw(["resize-window", "-t", name, "-x", "\(cols)", "-y", "\(rows)"])
        self.cols = cols
        self.rows = rows
        muxi.resize(cols: cols, rows: rows)
        pump(quiet: 0.3)
    }

    /// Appends to a file the program is watching, from outside it.
    func append(_ text: String, to path: String) throws {
        let url = directory.appendingPathComponent(path)
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(text.utf8))
    }

    func write(_ bytes: [UInt8]) {
        guard !bytes.isEmpty else { return }
        typed += bytes
        for start in stride(from: 0, to: bytes.count, by: 128) {
            let chunk = bytes[start..<min(start + 128, bytes.count)]
            _ = try? tmux.raw(["send-keys", "-t", pane, "-H"] + chunk.map { String(format: "%02x", $0) })
        }
    }

    // MARK: Output

    /// Feeds Muxi whatever the program has written since last time, and keeps
    /// doing so until it has been quiet for a while.
    @discardableResult
    func pump(quiet: TimeInterval = 0.12, timeout: TimeInterval = 5) -> Int {
        let start = Date()
        var lastGrowth = Date()
        var total = 0
        while Date().timeIntervalSince(start) < timeout {
            let fresh = readFresh()
            if !fresh.isEmpty {
                muxi.feed(fresh, chunking: chunking)
                answerQueries()
                total += fresh.count
                lastGrowth = Date()
            } else if Date().timeIntervalSince(lastGrowth) >= quiet {
                break
            }
            Thread.sleep(forTimeInterval: 0.01)
        }
        return total
    }

    private func readFresh() -> [UInt8] {
        guard let handle = try? FileHandle(forReadingFrom: rawFile) else { return [] }
        defer { try? handle.close() }
        try? handle.seek(toOffset: UInt64(offset))
        let data = handle.readDataToEndOfFile()
        offset += data.count
        return Array(data)
    }

    /// tmux answers the program's queries itself, so Muxi's own answers are not
    /// sent here; they are checked by the SSH tests, where Muxi is the terminal.
    private func answerQueries() {}

    // MARK: Checking

    var oracle: Screen {
        (try? tmux.capture(pane: pane, cols: cols, rows: rows, includeHistory: true))
            ?? Screen(cols: cols, rows: rows, lines: [], cursorRow: 0, cursorCol: 0)
    }

    /// Compares Muxi's screen with tmux's, retrying briefly: the two are read a
    /// moment apart and a program may still have been mid-repaint.
    func difference(_ options: CompareOptions = CompareOptions()) -> ScreenDifference {
        var diff = ScreenDiff.compare(expected: oracle, actual: muxi.screen, options: options)
        var attempts = 0
        while !diff.isEmpty, attempts < 4 {
            attempts += 1
            Thread.sleep(forTimeInterval: 0.15)
            pump(quiet: 0.1, timeout: 2)
            diff = ScreenDiff.compare(expected: oracle, actual: muxi.screen, options: options)
        }
        return diff
    }

    /// The fault's location, for a failure message: the model buffer against the
    /// oracle, and the view's grid against the model.
    func diagnosis(_ options: CompareOptions = CompareOptions()) -> String {
        let oracle = self.oracle
        let model = ScreenDiff.compare(expected: oracle, actual: muxi.modelScreen, options: options)
        let view = ScreenDiff.compare(expected: muxi.modelScreen, actual: muxi.screen, options: options)
        var lines = [
            "— oracle (tmux) —", oracle.text,
            "— muxi (view) —", muxi.screen.text,
        ]
        lines.append(model.isEmpty ? "model buffer agrees with the oracle: the fault is in the delta path" : "model buffer also differs: the fault is in the parser or buffer")
        if !view.isEmpty { lines += ["view vs model:", view.description] }
        lines.append("typed: \(Self.escaped(typed.suffix(200)))")
        return lines.joined(separator: "\n")
    }

    /// Waits until the oracle's screen shows the text — the program reached the
    /// state the next keystroke assumes.
    func waitFor(_ text: String, timeout: TimeInterval = 5) throws {
        let start = Date()
        while Date().timeIntervalSince(start) < timeout {
            pump(quiet: 0.05, timeout: 0.5)
            if oracle.text.contains(text) { return }
        }
        throw Command.Failure(arguments: ["waitFor", text], result: .init(status: 1, stdout: Data(oracle.text.utf8), stderr: Data("timed out waiting for \(text)".utf8)))
    }

    func file(_ path: String) -> String? {
        (try? Data(contentsOf: directory.appendingPathComponent(path))).map { String(decoding: $0, as: UTF8.self) }
    }

    var exited: Bool {
        (try? tmux.raw(["display", "-p", "-t", pane, "#{pane_dead}"]).text.trimmingCharacters(in: .whitespacesAndNewlines)) == "1"
    }

    static func escaped<S: Sequence>(_ bytes: S) -> String where S.Element == UInt8 {
        bytes.map { byte -> String in
            switch byte {
            case 0x1b: return "\\e"
            case 0x0d: return "\\r"
            case 0x0a: return "\\n"
            case 0x09: return "\\t"
            case 0x20...0x7e: return String(UnicodeScalar(byte))
            default: return String(format: "\\x%02x", byte)
            }
        }.joined()
    }
}
