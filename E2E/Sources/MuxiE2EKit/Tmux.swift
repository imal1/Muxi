import Foundation

/// The reference terminal. tmux is a full, well-exercised xterm-compatible
/// emulator that will say what it has on screen — text, colours, cursor and
/// modes — so it serves as the oracle for every comparison, and as the PTY and
/// keyboard for the editor scenarios.
///
/// One private server (its own socket, no user config) serves the whole test
/// process. Each test gets its own session, killed when the test ends.
public final class Tmux {
    public static let shared: Tmux? = try? Tmux()

    public let socket: String
    private let scratch: URL
    private var counter = 0
    private let lock = NSLock()

    public static var isAvailable: Bool { Command.exists("tmux") }

    init() throws {
        guard Tmux.isAvailable else { throw Command.Failure(arguments: ["tmux"], result: .init(status: 127, stdout: Data(), stderr: Data("tmux not installed".utf8))) }
        socket = "muxi-e2e-\(getpid())"
        scratch = FileManager.default.temporaryDirectory.appendingPathComponent("muxi-e2e-\(getpid())", isDirectory: true)
        try FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)
        // A session that holds the server up, then the options every pane needs:
        // no status line (the pane is the whole window), panes that stay after
        // their program exits so the last screen can still be read, no escape
        // delay, and the terminal type Muxi itself advertises.
        try Command.runDetached(["tmux", "-L", socket, "-f", "/dev/null", "new-session", "-d", "-s", "_keep", "sleep 86400"])
        for option in [
            ["set", "-g", "status", "off"],
            ["set", "-g", "remain-on-exit", "on"],
            ["set", "-g", "history-limit", "10000"],
            ["set", "-g", "escape-time", "0"],
            ["set", "-g", "default-terminal", "xterm-256color"],
            ["set", "-g", "focus-events", "off"],
            ["set", "-g", "allow-rename", "on"],
            ["set", "-g", "allow-passthrough", "off"],
        ] {
            try raw(option)
        }
        atexit {
            if let tmux = Tmux.shared {
                _ = try? Command.run(["tmux", "-L", tmux.socket, "kill-server"], check: false)
            }
        }
    }

    @discardableResult
    func raw(_ arguments: [String], check: Bool = true) throws -> Command.Result {
        try Command.run(["tmux", "-L", socket] + arguments, check: check)
    }

    func nextName(_ prefix: String) -> String {
        lock.lock()
        defer { lock.unlock() }
        counter += 1
        return "\(prefix)\(counter)"
    }

    func scratchFile(_ name: String) -> URL {
        scratch.appendingPathComponent(name)
    }

    // MARK: Replay

    /// What tmux shows after a program writes exactly these bytes into a fresh
    /// terminal of this size. The pane's line discipline is put in raw mode first
    /// so the bytes arrive unaltered — no LF-to-CRLF translation on the way.
    public func render(_ bytes: [UInt8], cols: Int, rows: Int) throws -> Screen {
        let name = nextName("replay")
        let file = scratchFile("\(name).bin")
        try Data(bytes).write(to: file)
        let done = "\(name)-done"
        let command = "stty raw -echo; cat '\(file.path)'; tmux -L \(socket) wait-for -S \(done); exec sleep 86400"
        let pane = try raw([
            "new-session", "-d", "-s", name, "-x", "\(cols)", "-y", "\(rows)",
            "-e", "TERM=xterm-256color", "-P", "-F", "#{pane_id}", command,
        ]).text.trimmingCharacters(in: .whitespacesAndNewlines)
        defer {
            _ = try? raw(["kill-session", "-t", name], check: false)
            try? FileManager.default.removeItem(at: file)
        }
        try raw(["wait-for", done])
        return try capture(pane: pane, cols: cols, rows: rows, includeHistory: true)
    }

    // MARK: Capture

    public func capture(pane: String, cols: Int, rows: Int, includeHistory: Bool = false) throws -> Screen {
        let captured = try raw(["capture-pane", "-p", "-e", "-N", "-t", pane]).text
        let format = [
            "#{cursor_x}", "#{cursor_y}", "#{alternate_on}", "#{keypad_cursor_flag}", "#{insert_flag}",
            "#{wrap_flag}", "#{cursor_flag}", "#{mouse_standard_flag}", "#{mouse_button_flag}",
            "#{mouse_any_flag}", "#{mouse_sgr_flag}", "#{history_size}", "#{pane_title}",
        ].joined(separator: "\t")
        let fields = try raw(["display", "-p", "-t", pane, format]).text
            .trimmingCharacters(in: .newlines)
            .components(separatedBy: "\t")
        func flag(_ i: Int) -> Bool { i < fields.count && fields[i] == "1" }
        let cursorX = Int(fields.first ?? "0") ?? 0
        let cursorY = fields.count > 1 ? Int(fields[1]) ?? 0 : 0

        var screen = Screen(
            cols: cols,
            rows: rows,
            lines: OracleCapture.parse(captured, cols: cols, rows: rows),
            // tmux parks the cursor one past the last column while a wrap is
            // pending; Muxi, like xterm, keeps it on the last column.
            cursorRow: cursorY,
            cursorCol: min(cursorX, cols - 1)
        )
        screen.modes.alternateScreen = flag(2)
        screen.modes.applicationCursorKeys = flag(3)
        screen.modes.insertMode = flag(4)
        screen.modes.autowrap = flag(5)
        screen.modes.cursorVisible = flag(6)
        screen.modes.mouseTracking = flag(7) || flag(8) || flag(9)
        screen.modes.sgrMouse = flag(10)
        screen.title = fields.count > 12 ? fields[12] : nil

        let historySize = fields.count > 11 ? Int(fields[11]) ?? 0 : 0
        if includeHistory, historySize > 0 {
            let history = try raw(["capture-pane", "-p", "-N", "-S", "-\(historySize)", "-E", "-1", "-t", pane]).text
            screen.history = history.split(separator: "\n", omittingEmptySubsequences: false)
                .prefix(historySize)
                .map { line in
                    var text = String(line)
                    while text.last == " " { text.removeLast() }
                    return text
                }
        }
        return screen
    }
}
