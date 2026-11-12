import Foundation
@testable import Muxi

/// Muxi's side of every comparison: the app's own engine, fed the way the session
/// feeds it, with its snapshots merged into the same `TerminalGridCache` the view
/// draws from.
///
/// A second, synchronous parser and buffer run alongside as the model. When the
/// view's grid and the oracle disagree, comparing the model says where the fault
/// is: a model that also disagrees is the parser or the buffer; a model that
/// agrees is the delta path between the engine and the view.
public final class MuxiTerminal {
    public let cols: Int
    public let rows: Int
    let engine: TerminalEngine
    let modelParser = VTParser()
    let model: TerminalBuffer
    private let lock = NSLock()
    private var grid = TerminalGridCache()
    private var last: TerminalSnapshot?
    private var snapshotCount = 0
    /// Every byte fed so far — what a failing test hands to the oracle again.
    public private(set) var transcript: [UInt8] = []
    /// What Muxi wrote back to the host on its own (answers to queries).
    public private(set) var replies: [UInt8] = []
    private var random: SeededRandom

    public init(cols: Int = 80, rows: Int = 24, scrollback: Int = 5000, seed: UInt64 = 0x5eed) {
        self.cols = cols
        self.rows = rows
        engine = TerminalEngine(scrollbackRows: scrollback)
        model = TerminalBuffer(cols: cols, rows: rows, maxScrollbackRows: scrollback)
        random = SeededRandom(seed: seed)
        engine.resize(cols: cols, rows: rows) { [weak self] snapshot in self?.receive(snapshot) }
        settle()
    }

    /// How a byte stream is cut up on its way in. A host's output reaches the app
    /// in whatever pieces the network delivered, so the parser has to carry every
    /// half-finished sequence across a cut.
    public enum Chunking {
        case whole
        case bytewise
        case random(maxChunk: Int)
        case fixed(Int)
    }

    public func feed(_ bytes: [UInt8], chunking: Chunking = .random(maxChunk: 64)) {
        guard !bytes.isEmpty else { return }
        transcript += bytes
        modelParser.parse(bytes, into: model)
        for chunk in split(bytes, chunking) {
            engine.feed(chunk) { [weak self] snapshot in self?.receive(snapshot) }
        }
        settle()
    }

    public func feed(_ text: String, chunking: Chunking = .random(maxChunk: 64)) {
        feed(Array(text.utf8), chunking: chunking)
    }

    public func resize(cols: Int, rows: Int) {
        model.resize(cols: cols, rows: rows)
        engine.resize(cols: cols, rows: rows) { [weak self] snapshot in self?.receive(snapshot) }
        settle()
    }

    /// Waits until the engine has delivered everything it was given. A large feed
    /// schedules its render as a second job on the engine's queue, so one barrier
    /// is not enough: the second is queued from inside the first, behind it.
    public func settle() {
        let done = DispatchSemaphore(value: 0)
        engine.tail(rows: 1) { [engine] _ in
            engine.tail(rows: 1) { _ in done.signal() }
        }
        _ = done.wait(timeout: .now() + 10)
    }

    private func receive(_ snapshot: TerminalSnapshot) {
        lock.lock()
        defer { lock.unlock() }
        grid.apply(snapshot)
        last = snapshot
        snapshotCount += 1
        replies += snapshot.replies
    }

    private func split(_ bytes: [UInt8], _ chunking: Chunking) -> [[UInt8]] {
        switch chunking {
        case .whole:
            return [bytes]
        case .bytewise:
            return bytes.map { [$0] }
        case .fixed(let size):
            return stride(from: 0, to: bytes.count, by: max(1, size)).map {
                Array(bytes[$0..<min($0 + max(1, size), bytes.count)])
            }
        case .random(let maxChunk):
            var chunks: [[UInt8]] = []
            var index = 0
            while index < bytes.count {
                let size = 1 + Int(random.next() % UInt64(max(1, maxChunk)))
                chunks.append(Array(bytes[index..<min(index + size, bytes.count)]))
                index += size
            }
            return chunks
        }
    }

    // MARK: Screens

    /// The screen the user would see: the view's grid, cursor and modes as of the
    /// last snapshot the engine delivered.
    public var screen: Screen {
        lock.lock()
        let grid = self.grid
        let last = self.last
        lock.unlock()
        let snapshotCols = last?.cols ?? cols
        let snapshotRows = last?.rows ?? rows
        var screen = Screen(
            cols: snapshotCols,
            rows: snapshotRows,
            lines: Self.lines(grid.visibleCells, cols: grid.visibleCols, rows: grid.visibleRows),
            cursorRow: last?.cursorRow ?? 0,
            cursorCol: last?.cursorCol ?? 0
        )
        if let last {
            screen.modes = Self.modes(of: last)
            screen.title = last.title
        }
        screen.history = Self.textRows(grid.scrollbackCells, cols: grid.scrollbackCols, rows: grid.scrollbackRows)
        return screen
    }

    /// The view's grid itself, for reading it the way `TerminalView` does.
    var viewGrid: TerminalGridCache {
        lock.lock()
        defer { lock.unlock() }
        return grid
    }

    /// The buffer the deltas were cut from, read directly.
    public var modelScreen: Screen {
        let snapshot = model.takeDirtySnapshot()
        var screen = Screen(
            cols: snapshot.cols,
            rows: snapshot.rows,
            lines: Self.lines(snapshot.cells, cols: snapshot.cols, rows: snapshot.rows),
            cursorRow: snapshot.cursorRow,
            cursorCol: snapshot.cursorCol
        )
        screen.modes = Self.modes(of: snapshot)
        screen.title = snapshot.title
        screen.history = Self.textRows(snapshot.scrollbackCells, cols: snapshot.cols, rows: snapshot.scrollbackRows)
        return screen
    }

    static func modes(of snapshot: TerminalSnapshot) -> ScreenModes {
        var modes = ScreenModes()
        modes.alternateScreen = snapshot.usesAlternateScreen
        modes.bracketedPaste = snapshot.bracketedPasteEnabled
        modes.mouseTracking = snapshot.mouseTrackingMode != .off
        modes.sgrMouse = snapshot.sgrMouseEnabled
        modes.applicationCursorKeys = snapshot.applicationCursorKeys
        modes.insertMode = snapshot.insertMode
        modes.autowrap = snapshot.autowrap
        modes.cursorVisible = snapshot.cursorVisible
        return modes
    }

    static func lines(_ cells: [TerminalCell], cols: Int, rows: Int) -> [[ScreenCell]] {
        guard cols > 0, cells.count >= cols * rows else {
            return Array(repeating: Array(repeating: .blank, count: max(cols, 0)), count: rows)
        }
        return (0..<rows).map { row in
            var line: [ScreenCell] = []
            line.reserveCapacity(cols)
            var col = 0
            while col < cols {
                let cell = cells[row * cols + col]
                let style = Self.style(of: cell)
                line.append(ScreenCell(text: String(cell.unicodeScalar), style: style))
                if TerminalBuffer.displayWidth(of: cell.unicodeScalar) == 2, col + 1 < cols {
                    line.append(ScreenCell(text: "", style: style, continuation: true))
                    col += 2
                } else {
                    col += 1
                }
            }
            return line
        }
    }

    static func textRows(_ cells: [TerminalCell], cols: Int, rows: Int) -> [String] {
        Screen(cols: cols, rows: rows, lines: lines(cells, cols: cols, rows: rows), cursorRow: 0, cursorCol: 0).textLines
    }

    static func style(of cell: TerminalCell) -> ScreenStyle {
        var style = ScreenStyle()
        style.foreground = color(cell.foregroundColor)
        style.background = color(cell.backgroundColor)
        style.bold = cell.flags.contains(.bold)
        style.dim = cell.flags.contains(.dim)
        style.reverse = cell.flags.contains(.inverse)
        style.underline = cell.flags.contains(.underline)
        style.italic = cell.flags.contains(.italic)
        return style
    }

    static func color(_ color: TerminalColor) -> ScreenColor {
        switch color {
        case .ansi(let index): return .palette(index)
        default: return .default
        }
    }
}

/// SplitMix64: the same cuts every run, so a failure can be reproduced.
struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9e3779b97f4a7c15
        var z = state
        z = (z ^ (z >> 30)) &* 0xbf58476d1ce4e5b9
        z = (z ^ (z >> 27)) &* 0x94d049bb133111eb
        return z ^ (z >> 31)
    }
}
