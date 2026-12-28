import Foundation

final class TerminalBuffer {
    private(set) var cols: Int
    private(set) var rows: Int
    private(set) var cursorCol = 0
    private(set) var cursorRow = 0
    private let maxScrollbackRows: Int
    private var cells: [TerminalCell]
    private var scrollbackCells: [TerminalCell] = []
    private var pendingScrollbackCells: [TerminalCell] = []
    private var pendingScrollbackDroppedRows = 0
    private var mainCells: [TerminalCell]?
    private var savedCursor: (row: Int, col: Int)?
    private var dirtyRows = IndexSet()
    private var pendingWrap = false
    private(set) var usesAlternateScreen = false
    private(set) var bracketedPasteEnabled = false
    private(set) var focusReportingEnabled = false
    private(set) var mouseTrackingMode: MouseTrackingMode = .off
    private(set) var sgrMouseEnabled = false
    private var pendingClipboardWrite: String?
    /// What the remote program last set as the window title — the terminal top
    /// bar shows it as the path, rather than guessing one.
    private(set) var title: String?
    private var scrollTop = 0
    private var scrollBottom: Int
    var currentStyle = TerminalCell()

    init(cols: Int = 80, rows: Int = 24, maxScrollbackRows: Int = 5000) {
        self.cols = cols
        self.rows = rows
        self.maxScrollbackRows = max(0, maxScrollbackRows)
        self.cells = Array(repeating: TerminalCell(), count: cols * rows)
        self.scrollBottom = max(0, rows - 1)
        dirtyRows.insert(integersIn: 0..<rows)
    }

    func resize(cols: Int, rows: Int) {
        guard cols > 0, rows > 0, (cols != self.cols || rows != self.rows) else { return }
        let oldCols = self.cols
        let oldRows = self.rows
        var next = Array(repeating: TerminalCell(), count: cols * rows)
        for row in 0..<min(rows, oldRows) {
            for col in 0..<min(cols, oldCols) {
                next[row * cols + col] = cells[index(row: row, col: col)]
            }
        }
        self.cols = cols
        self.rows = rows
        cells = next
        if let mainCells {
            var resizedMain = Array(repeating: TerminalCell(), count: cols * rows)
            let mainOldRows = mainCells.count / oldCols
            for row in 0..<min(rows, oldRows) {
                guard row < mainOldRows else { break }
                for col in 0..<min(cols, oldCols) {
                    resizedMain[row * cols + col] = mainCells[row * oldCols + col]
                }
            }
            self.mainCells = resizedMain
        }
        resizeScrollback(from: oldCols, to: cols)
        cursorCol = min(cursorCol, cols - 1)
        cursorRow = min(cursorRow, rows - 1)
        resetScrollRegion()
        dirtyRows.insert(integersIn: 0..<rows)
    }

    /// Convenience for callers holding a `Character`; the parser writes scalars
    /// directly. A multi-scalar grapheme lands one cell per scalar — combining
    /// mark handling is a separate piece of work.
    func put(_ char: Character) {
        let scalars = Array(char.unicodeScalars)
        if scalars.count == 2, scalars[0].value == 0x0d, scalars[1].value == 0x0a {
            pendingWrap = false
            cursorCol = 0
            lineFeed()
            return
        }
        for scalar in scalars {
            put(scalar: scalar)
        }
    }

    func put(scalar: UnicodeScalar) {
        switch scalar.value {
        case 0x0a:
            pendingWrap = false
            lineFeed()
            return
        case 0x0d:
            pendingWrap = false
            cursorCol = 0
            return
        case 0x08:
            pendingWrap = false
            cursorCol = max(0, cursorCol - 1)
            return
        default:
            break
        }
        guard rows > 0, cols > 0 else { return }
        if pendingWrap {
            cursorCol = 0
            lineFeed()
            pendingWrap = false
        }
        cells[index(row: cursorRow, col: cursorCol)] = styledCell(scalar)
        dirtyRows.insert(cursorRow)
        let width = displayWidth(of: scalar)
        if width == 2, cursorCol + 1 < cols {
            cells[index(row: cursorRow, col: cursorCol + 1)] = TerminalCell()
        }
        cursorCol += width
        if cursorCol >= cols {
            cursorCol = cols - 1
            pendingWrap = true
        }
    }

    func moveCursor(row: Int, col: Int) {
        cursorRow = min(max(row, 0), rows - 1)
        cursorCol = min(max(col, 0), cols - 1)
        pendingWrap = false
    }

    func moveCursorBy(rows rowDelta: Int, cols colDelta: Int) {
        moveCursor(row: cursorRow + rowDelta, col: cursorCol + colDelta)
    }

    func eraseDisplay() {
        eraseDisplay(mode: 2)
    }

    func eraseDisplay(mode: Int) {
        switch mode {
        case 0:
            eraseLineFromCursor()
            if cursorRow + 1 < rows {
                for row in (cursorRow + 1)..<rows {
                    eraseRow(row)
                }
            }
        case 1:
            if cursorRow > 0 {
                for row in 0..<cursorRow {
                    eraseRow(row)
                }
            }
            eraseLineToCursor()
        case 2, 3:
            for row in 0..<rows {
                eraseRow(row)
            }
        default:
            break
        }
    }

    func eraseLineFromCursor() {
        eraseLine(mode: 0)
    }

    func eraseLine(mode: Int) {
        guard cursorRow < rows else { return }
        let range: Range<Int>
        switch mode {
        case 1:
            range = 0..<(cursorCol + 1)
        case 2:
            range = 0..<cols
        default:
            range = cursorCol..<cols
        }
        for col in range {
            cells[index(row: cursorRow, col: col)] = TerminalCell()
        }
        pendingWrap = false
        dirtyRows.insert(cursorRow)
    }

    func eraseLineToCursor() {
        eraseLine(mode: 1)
    }

    /// Insert and delete lines inside the scroll region. A full-screen program
    /// repaints one changed line by shifting the rest rather than rewriting the
    /// screen, so without these the old text stays where it was.
    func insertLines(_ count: Int) {
        guard cursorRow >= scrollTop, cursorRow <= scrollBottom else { return }
        let moved = min(count, scrollBottom - cursorRow + 1)
        guard moved > 0 else { return }
        var row = scrollBottom
        while row >= cursorRow + moved {
            copyRow(from: row - moved, to: row)
            row -= 1
        }
        for row in cursorRow..<(cursorRow + moved) {
            clearRowCells(row)
        }
        pendingWrap = false
        dirtyRows.insert(integersIn: cursorRow...scrollBottom)
    }

    func deleteLines(_ count: Int) {
        guard cursorRow >= scrollTop, cursorRow <= scrollBottom else { return }
        let moved = min(count, scrollBottom - cursorRow + 1)
        guard moved > 0 else { return }
        var row = cursorRow
        while row + moved <= scrollBottom {
            copyRow(from: row + moved, to: row)
            row += 1
        }
        for row in (scrollBottom - moved + 1)...scrollBottom {
            clearRowCells(row)
        }
        pendingWrap = false
        dirtyRows.insert(integersIn: cursorRow...scrollBottom)
    }

    /// The same idea within a line: shift the tail rather than rewrite it.
    func insertCharacters(_ count: Int) {
        guard cursorRow < rows else { return }
        let moved = min(count, cols - cursorCol)
        guard moved > 0 else { return }
        let rowStart = cursorRow * cols
        var col = cols - 1
        while col >= cursorCol + moved {
            cells[rowStart + col] = cells[rowStart + col - moved]
            col -= 1
        }
        for col in cursorCol..<(cursorCol + moved) {
            cells[rowStart + col] = TerminalCell()
        }
        pendingWrap = false
        dirtyRows.insert(cursorRow)
    }

    func deleteCharacters(_ count: Int) {
        guard cursorRow < rows else { return }
        let moved = min(count, cols - cursorCol)
        guard moved > 0 else { return }
        let rowStart = cursorRow * cols
        var col = cursorCol
        while col + moved < cols {
            cells[rowStart + col] = cells[rowStart + col + moved]
            col += 1
        }
        for col in (cols - moved)..<cols {
            cells[rowStart + col] = TerminalCell()
        }
        pendingWrap = false
        dirtyRows.insert(cursorRow)
    }

    /// Blanks cells in place, leaving everything after them where it is.
    func eraseCharacters(_ count: Int) {
        guard cursorRow < rows else { return }
        let erased = min(count, cols - cursorCol)
        guard erased > 0 else { return }
        let rowStart = cursorRow * cols
        for col in cursorCol..<(cursorCol + erased) {
            cells[rowStart + col] = TerminalCell()
        }
        pendingWrap = false
        dirtyRows.insert(cursorRow)
    }

    /// ESC M. Steps up a line, and scrolls the region down when the cursor is
    /// already at its top — which is how a pager moves backwards.
    func reverseIndex() {
        if cursorRow == scrollTop {
            scrollDown(top: scrollTop, bottom: scrollBottom)
        } else if cursorRow > 0 {
            cursorRow -= 1
        }
        pendingWrap = false
    }

    func setScrollRegion(top: Int, bottom: Int) {
        let clampedTop = min(max(top, 0), rows - 1)
        let clampedBottom = min(max(bottom, clampedTop), rows - 1)
        scrollTop = clampedTop
        scrollBottom = clampedBottom
        moveCursor(row: 0, col: 0)
    }

    func resetScrollRegion() {
        scrollTop = 0
        scrollBottom = max(0, rows - 1)
    }

    func useAlternateScreen(_ enabled: Bool, clear: Bool) {
        guard enabled != usesAlternateScreen else {
            if clear {
                eraseDisplay(mode: 2)
                moveCursor(row: 0, col: 0)
            }
            return
        }

        if enabled {
            mainCells = cells
            savedCursor = (cursorRow, cursorCol)
            cells = Array(repeating: TerminalCell(), count: cols * rows)
            usesAlternateScreen = true
            resetScrollRegion()
            moveCursor(row: 0, col: 0)
        } else {
            if let mainCells {
                cells = mainCells
            }
            mainCells = nil
            usesAlternateScreen = false
            resetScrollRegion()
            if let savedCursor {
                moveCursor(row: savedCursor.row, col: savedCursor.col)
            } else {
                moveCursor(row: 0, col: 0)
            }
            savedCursor = nil
        }
        dirtyRows.insert(integersIn: 0..<rows)
    }

    func saveCursor() {
        savedCursor = (cursorRow, cursorCol)
    }

    func restoreCursor() {
        guard let savedCursor else { return }
        moveCursor(row: savedCursor.row, col: savedCursor.col)
    }

    func setBracketedPaste(_ enabled: Bool) {
        bracketedPasteEnabled = enabled
    }

    func setFocusReporting(_ enabled: Bool) {
        focusReportingEnabled = enabled
    }

    func setMouseTrackingMode(_ mode: MouseTrackingMode) {
        mouseTrackingMode = mode
    }

    func setSGRMouse(_ enabled: Bool) {
        sgrMouseEnabled = enabled
    }

    func requestClipboardWrite(_ text: String) {
        pendingClipboardWrite = text
    }

    func setTitle(_ text: String) {
        title = text
    }

    func setSGR(_ params: [Int]) {
        let values = params.isEmpty ? [0] : params
        var index = 0
        while index < values.count {
            let value = values[index]
            switch value {
            case 0:
                currentStyle = TerminalCell()
            case 1:
                currentStyle.bold = true
            case 22:
                currentStyle.bold = false
            case 30...37:
                currentStyle.foregroundColor = .ansi(value - 30)
            case 40...47:
                currentStyle.backgroundColor = .ansi(value - 40)
            case 90...97:
                currentStyle.foregroundColor = .ansi(value - 90 + 8)
            case 100...107:
                currentStyle.backgroundColor = .ansi(value - 100 + 8)
            case 38, 48:
                let consumed = applyExtendedColor(values, from: index, isForeground: value == 38)
                index += consumed
            case 39:
                currentStyle.foregroundColor = .defaultForeground
            case 49:
                currentStyle.backgroundColor = .defaultBackground
            default:
                break
            }
            index += 1
        }
    }

    /// Handles `38;5;n` / `48;5;n` and skips over `38;2;r;g;b`, which the
    /// palette-indexed cell cannot represent. Returns how many parameters past
    /// the selector were consumed.
    private func applyExtendedColor(_ values: [Int], from index: Int, isForeground: Bool) -> Int {
        guard index + 1 < values.count else { return 0 }
        switch values[index + 1] {
        case 5:
            guard index + 2 < values.count else { return 1 }
            let color = TerminalColor.ansi(values[index + 2])
            if isForeground {
                currentStyle.foregroundColor = color
            } else {
                currentStyle.backgroundColor = color
            }
            return 2
        case 2:
            return min(4, values.count - index - 1)
        default:
            return 1
        }
    }

    func takeDirtySnapshot(
        cellMode: CellSnapshotMode = .full,
        scrollbackMode: ScrollbackSnapshotMode = .full
    ) -> TerminalSnapshot {
        let rowsToCopy = dirtyRows
        let clipboardWrite = pendingClipboardWrite
        let snapshotCells: [TerminalCell]
        switch cellMode {
        case .full:
            snapshotCells = cells
        case .delta:
            var deltaCells: [TerminalCell] = []
            deltaCells.reserveCapacity(rowsToCopy.count * cols)
            for row in rowsToCopy {
                deltaCells.append(contentsOf: cells[(row * cols)..<((row + 1) * cols)])
            }
            snapshotCells = deltaCells
        }
        let scrollbackSnapshotCells: [TerminalCell]
        let scrollbackDroppedRows: Int
        switch scrollbackMode {
        case .full:
            scrollbackSnapshotCells = scrollbackCells
            scrollbackDroppedRows = 0
        case .delta:
            scrollbackSnapshotCells = pendingScrollbackCells
            scrollbackDroppedRows = pendingScrollbackDroppedRows
        }
        dirtyRows.removeAll()
        pendingClipboardWrite = nil
        pendingScrollbackCells.removeAll(keepingCapacity: true)
        pendingScrollbackDroppedRows = 0
        return TerminalSnapshot(
            cols: cols,
            rows: rows,
            cells: snapshotCells,
            dirtyRows: rowsToCopy,
            cursorRow: cursorRow,
            cursorCol: cursorCol,
            cellMode: cellMode,
            scrollbackCells: scrollbackSnapshotCells,
            scrollbackRows: scrollbackCells.count / cols,
            scrollbackDroppedRows: scrollbackDroppedRows,
            scrollbackMode: scrollbackMode,
            usesAlternateScreen: usesAlternateScreen,
            bracketedPasteEnabled: bracketedPasteEnabled,
            focusReportingEnabled: focusReportingEnabled,
            mouseTrackingMode: mouseTrackingMode,
            sgrMouseEnabled: sgrMouseEnabled,
            clipboardWrite: clipboardWrite,
            title: title
        )
    }

    /// The last rows that carry anything, for the session previews on the home
    /// screen and the grid, each split into runs of one colour.
    ///
    /// The design draws these previews in the session's own ANSI colours rather
    /// than one flat dim, so the colour has to survive the trip out of the buffer.
    /// Reads only; it does not disturb the dirty set.
    func tailRuns(rows limit: Int) -> [PreviewLine] {
        guard cols > 0, rows > 0, limit > 0 else { return [] }
        var lines: [PreviewLine] = []
        for row in stride(from: rows - 1, through: 0, by: -1) {
            var runs: [PreviewRun] = []
            for col in 0..<cols {
                let cell = cells[index(row: row, col: col)]
                if var last = runs.last, last.color == cell.foregroundColor {
                    last.text.unicodeScalars.append(cell.unicodeScalar)
                    runs[runs.count - 1] = last
                } else {
                    runs.append(PreviewRun(text: String(cell.unicodeScalar), color: cell.foregroundColor))
                }
            }
            // Trailing blanks are padding, not output, whatever colour they carry.
            while let last = runs.last, last.text.allSatisfy({ $0 == " " }) {
                runs.removeLast()
            }
            if var last = runs.last {
                while last.text.last == " " {
                    last.text.removeLast()
                }
                runs[runs.count - 1] = last
            }
            if runs.isEmpty, lines.isEmpty {
                continue
            }
            lines.append(PreviewLine(runs: runs))
            if lines.count == limit {
                break
            }
        }
        return lines.reversed()
    }

    private func lineFeed() {
        cursorRow += 1
        if cursorRow > scrollBottom {
            scrollUp(top: scrollTop, bottom: scrollBottom)
            cursorRow = scrollBottom
        }
    }

    private func scrollUp(top: Int, bottom: Int) {
        guard top <= bottom else { return }
        if top == 0, bottom == rows - 1, !usesAlternateScreen {
            appendScrollbackRow(cells[0..<cols])
        }
        if top < bottom {
            let destinationStart = top * cols
            let sourceStart = (top + 1) * cols
            let cellsToMove = (bottom - top) * cols
            cells.replaceSubrange(
                destinationStart..<(destinationStart + cellsToMove),
                with: cells[sourceStart..<(sourceStart + cellsToMove)]
            )
        }
        clearRowCells(bottom)
        dirtyRows.insert(integersIn: top...(bottom))
    }

    private func scrollDown(top: Int, bottom: Int) {
        guard top <= bottom else { return }
        var row = bottom
        while row > top {
            copyRow(from: row - 1, to: row)
            row -= 1
        }
        clearRowCells(top)
        dirtyRows.insert(integersIn: top...bottom)
    }

    private func copyRow(from source: Int, to destination: Int) {
        let sourceStart = source * cols
        let destinationStart = destination * cols
        cells.replaceSubrange(
            destinationStart..<(destinationStart + cols),
            with: cells[sourceStart..<(sourceStart + cols)]
        )
    }

    private func appendScrollbackRow(_ row: ArraySlice<TerminalCell>) {
        guard maxScrollbackRows > 0 else { return }
        scrollbackCells.append(contentsOf: row)
        pendingScrollbackCells.append(contentsOf: row)
        let overflow = (scrollbackCells.count / cols) - maxScrollbackRows
        if overflow > 0 {
            scrollbackCells.removeFirst(overflow * cols)
            pendingScrollbackDroppedRows += overflow
            let maxPendingCells = scrollbackCells.count
            if pendingScrollbackCells.count > maxPendingCells {
                pendingScrollbackCells.removeFirst(pendingScrollbackCells.count - maxPendingCells)
            }
        }
    }

    private func resizeScrollback(from oldCols: Int, to newCols: Int) {
        guard oldCols > 0, newCols > 0, oldCols != newCols, !scrollbackCells.isEmpty else { return }
        let oldRows = scrollbackCells.count / oldCols
        var resized = Array(repeating: TerminalCell(), count: oldRows * newCols)
        for row in 0..<oldRows {
            for col in 0..<min(oldCols, newCols) {
                resized[row * newCols + col] = scrollbackCells[row * oldCols + col]
            }
        }
        scrollbackCells = resized
        pendingScrollbackCells = resized
        pendingScrollbackDroppedRows = oldRows
    }

    private func eraseRow(_ row: Int) {
        clearRowCells(row)
        dirtyRows.insert(row)
    }

    private func clearRowCells(_ row: Int) {
        let start = row * cols
        cells.replaceSubrange(start..<(start + cols), with: Array(repeating: TerminalCell(), count: cols))
    }

    private func styledCell(_ scalar: UnicodeScalar) -> TerminalCell {
        var cell = currentStyle
        cell.scalar = scalar.value
        return cell
    }

    private func displayWidth(of scalar: UnicodeScalar) -> Int {
        if scalar.value == 0xfffd {
            return 1
        }
        switch scalar.value {
        case 0x1100...0x115f,
             0x2329...0x232a,
             0x2e80...0xa4cf,
             0xac00...0xd7a3,
             0xf900...0xfaff,
             0xfe10...0xfe19,
             0xfe30...0xfe6f,
             0xff00...0xff60,
             0xffe0...0xffe6:
            return 2
        default:
            return 1
        }
    }

    private func index(row: Int, col: Int) -> Int {
        row * cols + col
    }
}

enum ScrollbackSnapshotMode: Equatable, Sendable {
    case full
    case delta
}

enum CellSnapshotMode: Equatable, Sendable {
    case full
    case delta
}

struct TerminalSnapshot: Sendable {
    var cols: Int
    var rows: Int
    var cells: [TerminalCell]
    var dirtyRows: IndexSet
    var cursorRow: Int
    var cursorCol: Int
    var cellMode: CellSnapshotMode = .full
    var scrollbackCells: [TerminalCell] = []
    var scrollbackRows = 0
    var scrollbackDroppedRows = 0
    var scrollbackMode: ScrollbackSnapshotMode = .full
    var usesAlternateScreen = false
    var bracketedPasteEnabled = false
    var focusReportingEnabled = false
    var mouseTrackingMode: MouseTrackingMode = .off
    var sgrMouseEnabled = false
    var clipboardWrite: String?
    var title: String?
    /// Sparse extended cell styles (24-bit TrueColor, italic, underline, strikethrough, inverse)
    /// keyed by `row * cols + col` in visible grid coordinates.
    var styles: [Int: TerminalCellStyle] = [:]
    /// Sparse multi-scalar grapheme clusters / complex emoji keyed by `row * cols + col`.
    var graphemes: [Int: String] = [:]
    /// Active Kitty keyboard protocol bitflags reported by the terminal core.
    var kittyKeyboardFlags: UInt8 = 0
    /// OSC 133 semantic shell integration state (prompt, pwd, last command + exit code).
    var semanticPrompt: SemanticPromptState = .empty
    /// Pending terminal replies (DA1/DSR/DECRPM/etc.) to forward back to the remote host.
    var ptyReplies: [[UInt8]] = []
    /// Synchronized output (DEC mode 2026) frame hold state.
    var renderHeld = false

    func cell(row: Int, col: Int) -> TerminalCell {
        switch cellMode {
        case .full:
            return cells[row * cols + col]
        case .delta:
            guard dirtyRows.contains(row) else { return TerminalCell() }
            var rowOffset = 0
            for dirtyRow in dirtyRows {
                if dirtyRow == row {
                    return cells[(rowOffset * cols) + col]
                }
                rowOffset += 1
            }
            return TerminalCell()
        }
    }

    func historyCell(row: Int, col: Int) -> TerminalCell {
        scrollbackCells[row * cols + col]
    }
}
