import Foundation

/// Which glyphs the printable ASCII range shows. DEC line drawing is how
/// ncurses draws boxes on a terminal that declares `acsc`, as xterm does.
enum TerminalCharset: Equatable, Sendable {
    case ascii
    case decSpecialGraphics
}

final class TerminalBuffer {
    private(set) var cols: Int
    private(set) var rows: Int
    private(set) var cursorCol = 0
    private(set) var cursorRow = 0
    private let maxScrollbackRows: Int
    private var cells: [TerminalCell]
    /// History rows, oldest first, from `scrollbackStartRow` on. Rows past the
    /// limit are dropped by moving the start rather than the storage, and the
    /// storage is compacted once in a while: a `removeFirst` on every line of a
    /// long log moved the whole history — megabytes — for each line.
    private var scrollbackCells: [TerminalCell] = []
    private var scrollbackStartRow = 0
    /// The newest rows the view has not been sent yet — always a suffix of the
    /// history, so a count is all that needs keeping.
    private var pendingScrollbackRows = 0
    private var pendingScrollbackDroppedRows = 0
    private var mainCells: [TerminalCell]?

    /// What DECSC keeps. xterm keeps one per screen, so a program that saves the
    /// cursor inside the alternate screen cannot move the shell's cursor.
    private struct SavedCursor {
        var row: Int
        var col: Int
        var style: TerminalCell
        var pendingWrap: Bool
        var originMode: Bool
        var charsets: [TerminalCharset]
        var activeCharset: Int
    }

    private var savedCursorMain: SavedCursor?
    private var savedCursorAlternate: SavedCursor?
    /// One flag per row. Set on every write, so a store rather than an
    /// `IndexSet` insertion; the set the snapshot carries is built from it.
    private var dirtyFlags: [Bool]
    private var pendingWrap = false
    private(set) var usesAlternateScreen = false
    private(set) var bracketedPasteEnabled = false
    private(set) var focusReportingEnabled = false
    private(set) var mouseTrackingMode: MouseTrackingMode = .off
    private(set) var sgrMouseEnabled = false
    /// DECCKM. When set, the cursor keys are sent as `ESC O A` rather than
    /// `ESC [ A` — what a full-screen program that turned it on is listening for.
    private(set) var applicationCursorKeys = false
    /// IRM: printed characters push the rest of the line right.
    private(set) var insertMode = false
    /// DECAWM. Off, a character written in the last column overwrites it.
    private(set) var autowrap = true
    /// DECTCEM. Full-screen programs hide the cursor while they repaint.
    private(set) var cursorVisible = true
    /// DECOM: cursor addressing is relative to the scroll region.
    private(set) var originMode = false
    /// Bytes the terminal owes the host — answers to its queries. Collected here
    /// and handed out with the next snapshot for the session to write back.
    private var pendingReplies: [UInt8] = []
    private var pendingClipboardWrite: String?
    /// What the remote program last set as the window title — the terminal top
    /// bar shows it as the path, rather than guessing one.
    private(set) var title: String?
    private var scrollTop = 0
    private var scrollBottom: Int
    private var tabStops: [Bool]
    private var charsets: [TerminalCharset] = [.ascii, .ascii, .ascii, .ascii] {
        didSet { lineDrawingActive = charsets[activeCharset] == .decSpecialGraphics }
    }
    private var activeCharset = 0 {
        didSet { lineDrawingActive = charsets[activeCharset] == .decSpecialGraphics }
    }
    /// Read for every character printed, so kept rather than looked up.
    private var lineDrawingActive = false
    /// For REP: the last graphic character printed.
    private var lastPrinted: UnicodeScalar?
    var currentStyle = TerminalCell()

    init(cols: Int = 80, rows: Int = 24, maxScrollbackRows: Int = 5000) {
        self.cols = cols
        self.rows = rows
        self.maxScrollbackRows = max(0, maxScrollbackRows)
        self.cells = Array(repeating: TerminalCell(), count: cols * rows)
        self.scrollBottom = max(0, rows - 1)
        self.tabStops = Self.defaultTabStops(cols: cols)
        self.dirtyFlags = Array(repeating: true, count: max(rows, 0))
    }

    private static func defaultTabStops(cols: Int) -> [Bool] {
        (0..<max(cols, 0)).map { $0 > 0 && $0 % 8 == 0 }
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
        if cols > oldCols {
            tabStops += (oldCols..<cols).map { $0 % 8 == 0 }
        } else {
            tabStops = Array(tabStops.prefix(cols))
        }
        cursorCol = min(cursorCol, cols - 1)
        cursorRow = min(cursorRow, rows - 1)
        pendingWrap = false
        resetScrollRegion()
        dirtyFlags = Array(repeating: true, count: rows)
    }

    // MARK: Printing

    /// Convenience for callers holding a `Character`. A CR LF pair is one
    /// `Character` in Swift, so it is taken apart here.
    func put(_ char: Character) {
        let scalars = Array(char.unicodeScalars)
        if scalars.count == 2, scalars[0].value == 0x0d, scalars[1].value == 0x0a {
            carriageReturn()
            lineFeed()
            return
        }
        for scalar in scalars {
            put(scalar: scalar)
        }
    }

    /// Kept for callers that write controls and text through one door; the parser
    /// calls the operations directly.
    func put(scalar: UnicodeScalar) {
        switch scalar.value {
        case 0x0a:
            lineFeed()
        case 0x0d:
            carriageReturn()
        case 0x08:
            backspace()
        default:
            print(scalar)
        }
    }

    /// A run of printable ASCII — most of what a terminal is ever sent — written
    /// in one pass: the style copied once, the cells stored through a pointer,
    /// the row marked dirty once per row rather than once per character. The
    /// modes that change what a character does take the general path.
    func printASCII(_ bytes: UnsafeBufferPointer<UInt8>) {
        guard rows > 0, cols > 0, let last = bytes.last else { return }
        guard !lineDrawingActive, !insertMode, autowrap else {
            for byte in bytes {
                print(UnicodeScalar(byte))
            }
            return
        }
        var cell = currentStyle
        var offset = 0
        let total = bytes.count
        while offset < total {
            if pendingWrap {
                cursorCol = 0
                lineFeed()
            }
            detachWideCharacter(row: cursorRow, col: cursorCol)
            let run = min(cols - cursorCol, total - offset)
            let start = cursorRow * cols + cursorCol
            cells.withUnsafeMutableBufferPointer { storage in
                for k in 0..<run {
                    cell.scalar = UInt32(bytes[offset + k])
                    storage[start + k] = cell
                }
            }
            markDirty(cursorRow)
            offset += run
            cursorCol += run
            if cursorCol >= cols {
                cursorCol = cols - 1
                pendingWrap = true
            }
        }
        lastPrinted = UnicodeScalar(last)
    }

    /// Writes one graphic character at the cursor and advances it.
    func print(_ incoming: UnicodeScalar) {
        guard rows > 0, cols > 0 else { return }
        var scalar = incoming
        if lineDrawingActive, let mapped = Self.decSpecialGraphics(scalar) {
            scalar = mapped
        }
        let width = scalar.value < 0x300 ? 1 : Self.displayWidth(of: scalar)
        if width == 0 {
            combine(scalar)
            return
        }
        lastPrinted = scalar

        if pendingWrap {
            if autowrap {
                cursorCol = 0
                lineFeed()
            }
            pendingWrap = false
        }
        // A wide character that does not fit in the last column goes to the next
        // line whole, as it does on the host that measured it.
        if width == 2, cursorCol == cols - 1 {
            guard autowrap, cols > 1 else { return }
            setCell(row: cursorRow, col: cursorCol, TerminalCell())
            cursorCol = 0
            lineFeed()
        }
        if insertMode {
            shiftRight(row: cursorRow, from: cursorCol, by: width)
        }
        detachWideCharacter(row: cursorRow, col: cursorCol)
        let start = cursorRow * cols + cursorCol
        var cell = currentStyle
        cell.scalar = scalar.value
        if width == 2 {
            detachWideCharacter(row: cursorRow, col: cursorCol + 1)
            var continuation = TerminalCell()
            continuation.backgroundColor = currentStyle.backgroundColor
            continuation.flags.formUnion(currentStyle.flags.intersection([.inverse, .underline]))
            let hasRoom = cursorCol + 1 < cols
            let orphan = cursorCol + 2 < cols && isContinuation(row: cursorRow, col: cursorCol + 2)
            let blank = orphan ? blankCell() : continuation
            cells.withUnsafeMutableBufferPointer { storage in
                storage[start] = cell
                if hasRoom { storage[start + 1] = continuation }
                if orphan { storage[start + 2] = blank }
            }
        } else {
            cells.withUnsafeMutableBufferPointer { storage in
                storage[start] = cell
            }
        }
        markDirty(cursorRow)
        cursorCol += width
        if cursorCol >= cols {
            cursorCol = cols - 1
            pendingWrap = autowrap
        }
    }

    /// A combining mark or other zero-width character belongs to the character
    /// before it and takes no column. A cell holds one scalar, so the pair is
    /// composed when Unicode has a single character for it, and otherwise the
    /// mark is dropped — the line keeps its geometry either way.
    private func combine(_ mark: UnicodeScalar) {
        var col = pendingWrap ? cursorCol : cursorCol - 1
        guard col >= 0 else { return }
        if isContinuation(row: cursorRow, col: col) {
            col -= 1
        }
        let base = cells[index(row: cursorRow, col: col)]
        guard base.scalar != 0x20 else { return }
        let composed = (String(base.unicodeScalar) + String(mark)).precomposedStringWithCanonicalMapping.unicodeScalars
        guard composed.count == 1, let scalar = composed.first else { return }
        cells[index(row: cursorRow, col: col)].scalar = scalar.value
        markDirty(cursorRow)
    }

    func repeatLastCharacter(_ count: Int) {
        guard let lastPrinted else { return }
        for _ in 0..<min(count, cols * rows) {
            print(lastPrinted)
        }
    }

    // MARK: Controls

    func carriageReturn() {
        pendingWrap = false
        cursorCol = 0
    }

    func backspace() {
        pendingWrap = false
        cursorCol = max(0, cursorCol - 1)
    }

    /// LF, VT and FF. At the bottom of the scroll region the region scrolls;
    /// below the region, at the bottom of the screen, nothing moves at all.
    func lineFeed() {
        pendingWrap = false
        if cursorRow == scrollBottom {
            scrollRegionUp(1)
        } else if cursorRow < rows - 1 {
            cursorRow += 1
        }
    }

    func index() {
        lineFeed()
    }

    func nextLine() {
        lineFeed()
        cursorCol = 0
    }

    /// ESC M. Steps up a line, and scrolls the region down when the cursor is
    /// already at its top — which is how a pager moves backwards.
    func reverseIndex() {
        pendingWrap = false
        if cursorRow == scrollTop {
            scrollRegionDown(1)
        } else if cursorRow > 0 {
            cursorRow -= 1
        }
    }

    /// Tabs move the cursor and paint nothing. ncurses uses them as cursor
    /// motion, so a tab that wrote spaces wiped what it moved over.
    func tab(count: Int = 1) {
        pendingWrap = false
        for _ in 0..<count {
            var col = cursorCol + 1
            while col < cols - 1, !tabStops[col] {
                col += 1
            }
            cursorCol = min(col, cols - 1)
        }
    }

    func backTab(count: Int = 1) {
        pendingWrap = false
        for _ in 0..<count {
            var col = cursorCol - 1
            while col > 0, !tabStops[col] {
                col -= 1
            }
            cursorCol = max(col, 0)
        }
    }

    func setTabStop() {
        guard cursorCol < tabStops.count else { return }
        tabStops[cursorCol] = true
    }

    func clearTabStops(mode: Int) {
        switch mode {
        case 0:
            if cursorCol < tabStops.count { tabStops[cursorCol] = false }
        case 3:
            tabStops = Array(repeating: false, count: cols)
        default:
            break
        }
    }

    func shiftOut() { activeCharset = 1 }
    func shiftIn() { activeCharset = 0 }

    func designateCharset(_ slot: Int, _ charset: TerminalCharset) {
        guard charsets.indices.contains(slot) else { return }
        charsets[slot] = charset
    }

    // MARK: Cursor

    func moveCursor(row: Int, col: Int) {
        cursorRow = min(max(row, 0), rows - 1)
        cursorCol = min(max(col, 0), cols - 1)
        pendingWrap = false
    }

    func moveCursorBy(rows rowDelta: Int, cols colDelta: Int) {
        moveCursor(row: cursorRow + rowDelta, col: cursorCol + colDelta)
    }

    /// CUP. In origin mode the row counts from the top of the scroll region and
    /// cannot leave it.
    func setCursorPosition(row: Int, col: Int) {
        if originMode {
            moveCursor(row: min(scrollTop + max(row, 0), scrollBottom), col: col)
        } else {
            moveCursor(row: row, col: col)
        }
    }

    func setCursorRow(_ row: Int) {
        setCursorPosition(row: row, col: cursorCol)
    }

    func setCursorColumn(_ col: Int) {
        moveCursor(row: cursorRow, col: col)
    }

    /// CUU and CUD stop at the scroll region's edge when they start inside it.
    func cursorUp(_ count: Int) {
        let limit = cursorRow >= scrollTop ? scrollTop : 0
        moveCursor(row: max(cursorRow - count, limit), col: cursorCol)
    }

    func cursorDown(_ count: Int) {
        let limit = cursorRow <= scrollBottom ? scrollBottom : rows - 1
        moveCursor(row: min(cursorRow + count, limit), col: cursorCol)
    }

    func cursorForward(_ count: Int) {
        moveCursor(row: cursorRow, col: cursorCol + count)
    }

    func cursorBackward(_ count: Int) {
        moveCursor(row: cursorRow, col: cursorCol - count)
    }

    func saveCursor() {
        let saved = SavedCursor(
            row: cursorRow,
            col: cursorCol,
            style: currentStyle,
            pendingWrap: pendingWrap,
            originMode: originMode,
            charsets: charsets,
            activeCharset: activeCharset
        )
        if usesAlternateScreen {
            savedCursorAlternate = saved
        } else {
            savedCursorMain = saved
        }
    }

    /// With nothing saved, xterm restores the power-on state: home, plain.
    func restoreCursor() {
        let saved = usesAlternateScreen ? savedCursorAlternate : savedCursorMain
        guard let saved else {
            moveCursor(row: 0, col: 0)
            currentStyle = TerminalCell()
            originMode = false
            charsets = [.ascii, .ascii, .ascii, .ascii]
            activeCharset = 0
            return
        }
        moveCursor(row: saved.row, col: saved.col)
        currentStyle = saved.style
        originMode = saved.originMode
        charsets = saved.charsets
        activeCharset = saved.activeCharset
        pendingWrap = saved.pendingWrap && cursorCol == cols - 1
    }

    // MARK: Erasing

    func eraseDisplay() {
        eraseDisplay(mode: 2)
    }

    func eraseDisplay(mode: Int) {
        switch mode {
        case 0:
            eraseLine(mode: 0)
            if cursorRow + 1 < rows {
                for row in (cursorRow + 1)..<rows {
                    fillRow(row, with: blankCell())
                }
            }
        case 1:
            if cursorRow > 0 {
                for row in 0..<cursorRow {
                    fillRow(row, with: blankCell())
                }
            }
            eraseLine(mode: 1)
        case 2:
            for row in 0..<rows {
                fillRow(row, with: blankCell())
            }
        case 3:
            // The scrollback only; what is on screen stays. `clear` sends this
            // after erasing the screen itself.
            clearScrollback()
        default:
            break
        }
    }

    func eraseLineFromCursor() {
        eraseLine(mode: 0)
    }

    func eraseLine(mode: Int) {
        guard cursorRow < rows else { return }
        switch mode {
        case 1:
            fill(row: cursorRow, from: 0, to: cursorCol + 1)
        case 2:
            fill(row: cursorRow, from: 0, to: cols)
        default:
            // With a wrap pending the cursor is past the last character, not on
            // it: tmux, VTE and xterm.js erase nothing. top writes its reverse
            // header to the full width and then erases to the end of the line,
            // and erasing the last cell cut its bar short.
            guard !pendingWrap else { return }
            fill(row: cursorRow, from: cursorCol, to: cols)
        }
        pendingWrap = false
    }

    func eraseLineToCursor() {
        eraseLine(mode: 1)
    }

    /// Blanks cells in place, leaving everything after them where it is.
    func eraseCharacters(_ count: Int) {
        guard cursorRow < rows, !pendingWrap else { return }
        fill(row: cursorRow, from: cursorCol, to: min(cols, cursorCol + count))
        pendingWrap = false
    }

    // MARK: Inserting and deleting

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
            fillRow(row, with: blankCell())
        }
        pendingWrap = false
        markDirty(cursorRow...scrollBottom)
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
            fillRow(row, with: blankCell())
        }
        pendingWrap = false
        markDirty(cursorRow...scrollBottom)
    }

    /// The same idea within a line: shift the tail rather than rewrite it.
    func insertCharacters(_ count: Int) {
        guard cursorRow < rows else { return }
        detachWideCharacter(row: cursorRow, col: cursorCol)
        shiftRight(row: cursorRow, from: cursorCol, by: count)
        pendingWrap = false
    }

    func deleteCharacters(_ count: Int) {
        guard cursorRow < rows else { return }
        let moved = min(count, cols - cursorCol)
        guard moved > 0 else { return }
        detachWideCharacter(row: cursorRow, col: cursorCol)
        detachWideCharacter(row: cursorRow, col: cursorCol + moved)
        let rowStart = cursorRow * cols
        var col = cursorCol
        while col + moved < cols {
            cells[rowStart + col] = cells[rowStart + col + moved]
            col += 1
        }
        let blank = blankCell()
        for col in (cols - moved)..<cols {
            cells[rowStart + col] = blank
        }
        pendingWrap = false
        markDirty(cursorRow)
    }

    private func shiftRight(row: Int, from start: Int, by count: Int) {
        let moved = min(count, cols - start)
        guard moved > 0 else { return }
        let rowStart = row * cols
        var col = cols - 1
        while col >= start + moved {
            cells[rowStart + col] = cells[rowStart + col - moved]
            col -= 1
        }
        let blank = blankCell()
        for col in start..<(start + moved) {
            cells[rowStart + col] = blank
        }
        // A wide character pushed into the last column has lost its other half.
        if Self.isWide(cells[rowStart + cols - 1].scalar) {
            cells[rowStart + cols - 1] = blank
        }
        markDirty(row)
    }

    // MARK: Scrolling

    func scrollUp(_ count: Int) {
        scrollRegionUp(count)
    }

    func scrollDown(_ count: Int) {
        scrollRegionDown(count)
    }

    func setScrollRegion(top: Int, bottom: Int) {
        let clampedTop = max(top, 0)
        let clampedBottom = min(bottom, rows - 1)
        // A region must be at least two lines; anything else is ignored.
        guard clampedTop < clampedBottom else { return }
        scrollTop = clampedTop
        scrollBottom = clampedBottom
        setCursorPosition(row: 0, col: 0)
    }

    func resetScrollRegion() {
        scrollTop = 0
        scrollBottom = max(0, rows - 1)
    }

    private func scrollRegionUp(_ count: Int) {
        for _ in 0..<min(count, scrollBottom - scrollTop + 1) {
            scrollUp(top: scrollTop, bottom: scrollBottom)
        }
    }

    private func scrollRegionDown(_ count: Int) {
        for _ in 0..<min(count, scrollBottom - scrollTop + 1) {
            scrollDown(top: scrollTop, bottom: scrollBottom)
        }
    }

    // MARK: Screens and modes

    func useAlternateScreen(_ enabled: Bool, clear: Bool) {
        guard enabled != usesAlternateScreen else {
            if clear {
                for row in 0..<rows { fillRow(row, with: TerminalCell()) }
            }
            return
        }

        if enabled {
            mainCells = cells
            cells = Array(repeating: TerminalCell(), count: cols * rows)
            usesAlternateScreen = true
            savedCursorAlternate = nil
        } else {
            if let mainCells {
                cells = mainCells
            }
            mainCells = nil
            usesAlternateScreen = false
            // The view drops the scrollback while the alternate screen is up and
            // deltas only carry new rows, so without this the history the user
            // had before opening an editor was gone from the view for good.
            pendingScrollbackRows = liveScrollbackRows
            pendingScrollbackDroppedRows = 0
        }
        pendingWrap = false
        markAllDirty()
    }

    func setApplicationCursorKeys(_ enabled: Bool) { applicationCursorKeys = enabled }
    func setInsertMode(_ enabled: Bool) { insertMode = enabled }
    func setCursorVisible(_ enabled: Bool) { cursorVisible = enabled }

    func setAutowrap(_ enabled: Bool) {
        autowrap = enabled
        if !enabled { pendingWrap = false }
    }

    func setOriginMode(_ enabled: Bool) {
        originMode = enabled
        setCursorPosition(row: 0, col: 0)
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

    /// DECSTR: the modes and attributes back to their defaults, the screen left
    /// as it is.
    func softReset() {
        insertMode = false
        originMode = false
        autowrap = true
        cursorVisible = true
        applicationCursorKeys = false
        resetScrollRegion()
        currentStyle = TerminalCell()
        charsets = [.ascii, .ascii, .ascii, .ascii]
        activeCharset = 0
        savedCursorMain = nil
        savedCursorAlternate = nil
        pendingWrap = false
    }

    /// RIS: everything back to power-on, the scrollback excepted.
    func fullReset() {
        if usesAlternateScreen {
            useAlternateScreen(false, clear: false)
        }
        softReset()
        bracketedPasteEnabled = false
        focusReportingEnabled = false
        mouseTrackingMode = .off
        sgrMouseEnabled = false
        tabStops = Self.defaultTabStops(cols: cols)
        lastPrinted = nil
        for row in 0..<rows { fillRow(row, with: TerminalCell()) }
        moveCursor(row: 0, col: 0)
    }

    /// DECCOLM. Switching between 80 and 132 columns clears the screen, resets
    /// the margins and homes the cursor; the width itself is the app's to
    /// choose, so only that part is honoured. `reset` and `tput init` send it,
    /// and rely on it to clear.
    func columnModeChanged() {
        resetScrollRegion()
        for row in 0..<rows { fillRow(row, with: blankCell()) }
        setCursorPosition(row: 0, col: 0)
    }

    /// DECALN: the screen filled with E, the test pattern for alignment.
    func screenAlignment() {
        resetScrollRegion()
        var cell = TerminalCell()
        cell.scalar = UInt32(UInt8(ascii: "E"))
        for row in 0..<rows { fillRow(row, with: cell) }
        moveCursor(row: 0, col: 0)
    }

    // MARK: Reports

    func deviceStatusReport(_ request: Int) {
        switch request {
        case 5:
            reply("\u{1b}[0n")
        case 6:
            let row = originMode ? cursorRow - scrollTop : cursorRow
            reply("\u{1b}[\(row + 1);\(cursorCol + 1)R")
        default:
            break
        }
    }

    /// DA1. A VT220 with ANSI colour — what a program asking needs to know.
    func reportPrimaryAttributes() {
        reply("\u{1b}[?62;22c")
    }

    private func reply(_ text: String) {
        pendingReplies.append(contentsOf: text.utf8)
    }

    // MARK: Attributes

    /// The plain form, for callers with no colon sub-parameters.
    func setSGR(_ params: [Int]) {
        setSGR(params, subParameterMask: 0)
    }

    /// Bit `i` of the mask is set when `params[i]` followed a colon and so
    /// belongs to the parameter before it: `38:5:196` is one colour, and `4:3`
    /// is a curly underline rather than underline-then-yellow.
    func setSGR(_ params: [Int], subParameterMask: UInt32) {
        guard !params.isEmpty else {
            currentStyle = TerminalCell()
            return
        }
        var index = 0
        while index < params.count {
            let value = params[index]
            var groupEnd = index + 1
            while groupEnd < params.count, groupEnd < 32, subParameterMask & (1 << UInt32(groupEnd)) != 0 {
                groupEnd += 1
            }
            let hasSubParameters = groupEnd > index + 1
            switch value {
            case 0:
                currentStyle = TerminalCell()
            case 1:
                currentStyle.flags.insert(.bold)
            case 2:
                currentStyle.flags.insert(.dim)
            case 3:
                currentStyle.flags.insert(.italic)
            case 4:
                if hasSubParameters, params[index + 1] == 0 {
                    currentStyle.flags.remove(.underline)
                } else {
                    currentStyle.flags.insert(.underline)
                }
            case 7:
                currentStyle.flags.insert(.inverse)
            case 21:
                currentStyle.flags.insert(.underline)
            case 22:
                currentStyle.flags.remove(.bold)
                currentStyle.flags.remove(.dim)
            case 23:
                currentStyle.flags.remove(.italic)
            case 24:
                currentStyle.flags.remove(.underline)
            case 27:
                currentStyle.flags.remove(.inverse)
            case 30...37:
                currentStyle.foregroundColor = .ansi(value - 30)
            case 40...47:
                currentStyle.backgroundColor = .ansi(value - 40)
            case 90...97:
                currentStyle.foregroundColor = .ansi(value - 90 + 8)
            case 100...107:
                currentStyle.backgroundColor = .ansi(value - 100 + 8)
            case 38, 48, 58:
                let color: TerminalColor?
                if hasSubParameters {
                    color = Self.extendedColor(Array(params[(index + 1)..<groupEnd]), colonForm: true)
                } else {
                    let (parsed, consumed) = Self.extendedColor(params, after: index)
                    color = parsed
                    groupEnd = index + 1 + consumed
                }
                if let color {
                    if value == 38 {
                        currentStyle.foregroundColor = color
                    } else if value == 48 {
                        currentStyle.backgroundColor = color
                    }
                    // 58 is the underline colour, which this cell does not hold.
                }
            case 39:
                currentStyle.foregroundColor = .defaultForeground
            case 49:
                currentStyle.backgroundColor = .defaultBackground
            default:
                break
            }
            index = groupEnd
        }
    }

    /// `38;5;n` and `38;2;r;g;b`, read from the semicolon form. Returns the colour
    /// and how many parameters after the selector it used.
    private static func extendedColor(_ values: [Int], after index: Int) -> (TerminalColor?, Int) {
        guard index + 1 < values.count else { return (nil, 0) }
        switch values[index + 1] {
        case 5:
            guard index + 2 < values.count else { return (nil, 1) }
            return (.ansi(min(max(values[index + 2], 0), 255)), 2)
        case 2:
            guard index + 4 < values.count else { return (nil, values.count - index - 1) }
            return (.ansi(nearestPaletteIndex(red: values[index + 2], green: values[index + 3], blue: values[index + 4])), 4)
        default:
            return (nil, 1)
        }
    }

    /// The colon form: `5:n`, `2:r:g:b` or `2:space:r:g:b`.
    private static func extendedColor(_ sub: [Int], colonForm: Bool) -> TerminalColor? {
        guard let kind = sub.first else { return nil }
        switch kind {
        case 5 where sub.count >= 2:
            return .ansi(min(max(sub[1], 0), 255))
        case 2 where sub.count >= 4:
            let rgb = Array(sub.suffix(3))
            return .ansi(nearestPaletteIndex(red: rgb[0], green: rgb[1], blue: rgb[2]))
        default:
            return nil
        }
    }

    /// A cell holds a palette index, so 24-bit colour becomes the nearest entry
    /// of the xterm 256-colour cube or grey ramp. An editor scheme written for
    /// `termguicolors` keeps its look instead of losing every colour.
    static func nearestPaletteIndex(red: Int, green: Int, blue: Int) -> Int {
        let levels = [0, 95, 135, 175, 215, 255]
        func cubeIndex(_ v: Int) -> Int {
            var best = 0
            for (i, level) in levels.enumerated() where abs(level - v) < abs(levels[best] - v) { best = i }
            return best
        }
        func distance(_ r: Int, _ g: Int, _ b: Int) -> Int {
            (red - r) * (red - r) + (green - g) * (green - g) + (blue - b) * (blue - b)
        }
        let r = cubeIndex(red), g = cubeIndex(green), b = cubeIndex(blue)
        let cube = 16 + 36 * r + 6 * g + b
        let cubeDistance = distance(levels[r], levels[g], levels[b])
        let greyIndex = min(23, max(0, ((red + green + blue) / 3 - 3) / 10))
        let grey = 8 + greyIndex * 10
        return distance(grey, grey, grey) < cubeDistance ? 232 + greyIndex : cube
    }

    func takeDirtySnapshot(
        cellMode: CellSnapshotMode = .full,
        scrollbackMode: ScrollbackSnapshotMode = .full
    ) -> TerminalSnapshot {
        let rowsToCopy = takeDirtyRows()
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
            scrollbackSnapshotCells = scrollbackStartRow == 0
                ? scrollbackCells
                : Array(scrollbackCells[(scrollbackStartRow * cols)...])
            scrollbackDroppedRows = 0
        case .delta:
            scrollbackSnapshotCells = pendingScrollbackRows == 0
                ? []
                : Array(scrollbackCells.suffix(pendingScrollbackRows * cols))
            scrollbackDroppedRows = pendingScrollbackDroppedRows
        }
        let replies = pendingReplies
        pendingClipboardWrite = nil
        if !pendingReplies.isEmpty {
            pendingReplies.removeAll(keepingCapacity: true)
        }
        pendingScrollbackRows = 0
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
            scrollbackRows: liveScrollbackRows,
            scrollbackDroppedRows: scrollbackDroppedRows,
            scrollbackMode: scrollbackMode,
            usesAlternateScreen: usesAlternateScreen,
            bracketedPasteEnabled: bracketedPasteEnabled,
            focusReportingEnabled: focusReportingEnabled,
            mouseTrackingMode: mouseTrackingMode,
            sgrMouseEnabled: sgrMouseEnabled,
            clipboardWrite: clipboardWrite,
            title: title,
            applicationCursorKeys: applicationCursorKeys,
            insertMode: insertMode,
            autowrap: autowrap,
            cursorVisible: cursorVisible,
            replies: replies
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

    private func scrollUp(top: Int, bottom: Int) {
        guard top <= bottom else { return }
        if top == 0, bottom == rows - 1, !usesAlternateScreen {
            appendScrollbackRow()
        }
        if top < bottom {
            // In place. `replaceSubrange(with: cells[...])` held a slice of the
            // same storage while writing to it, which copied the whole screen on
            // every line feed.
            moveCells(from: (top + 1) * cols, to: top * cols, count: (bottom - top) * cols)
        }
        fillRow(bottom, with: blankCell())
        markDirty(top...bottom)
    }

    private func moveCells(from source: Int, to destination: Int, count: Int) {
        guard count > 0 else { return }
        cells.withUnsafeMutableBufferPointer { storage in
            guard let base = storage.baseAddress else { return }
            memmove(base + destination, base + source, count * MemoryLayout<TerminalCell>.stride)
        }
    }

    private func scrollDown(top: Int, bottom: Int) {
        guard top <= bottom else { return }
        var row = bottom
        while row > top {
            copyRow(from: row - 1, to: row)
            row -= 1
        }
        fillRow(top, with: blankCell())
        markDirty(top...bottom)
    }

    private func copyRow(from source: Int, to destination: Int) {
        moveCells(from: source * cols, to: destination * cols, count: cols)
    }

    private var liveScrollbackRows: Int {
        cols > 0 ? scrollbackCells.count / cols - scrollbackStartRow : 0
    }

    /// The top row of the screen, into the history.
    private func appendScrollbackRow() {
        guard maxScrollbackRows > 0 else { return }
        scrollbackCells.append(contentsOf: cells[0..<cols])
        pendingScrollbackRows += 1
        let overflow = liveScrollbackRows - maxScrollbackRows
        guard overflow > 0 else { return }
        scrollbackStartRow += overflow
        pendingScrollbackDroppedRows += overflow
        pendingScrollbackRows = min(pendingScrollbackRows, maxScrollbackRows)
        // Compacting a quarter of the limit at a time keeps the cost of a line
        // constant and the slack bounded.
        if scrollbackStartRow >= max(64, maxScrollbackRows / 4) {
            scrollbackCells.removeFirst(scrollbackStartRow * cols)
            scrollbackStartRow = 0
        }
    }

    private func resizeScrollback(from oldCols: Int, to newCols: Int) {
        let oldRows = oldCols > 0 ? scrollbackCells.count / oldCols - scrollbackStartRow : 0
        guard oldCols > 0, newCols > 0, oldCols != newCols, oldRows > 0 else { return }
        let first = scrollbackStartRow
        var resized = Array(repeating: TerminalCell(), count: oldRows * newCols)
        for row in 0..<oldRows {
            for col in 0..<min(oldCols, newCols) {
                resized[row * newCols + col] = scrollbackCells[(first + row) * oldCols + col]
            }
        }
        scrollbackCells = resized
        scrollbackStartRow = 0
        pendingScrollbackRows = oldRows
        pendingScrollbackDroppedRows = oldRows
    }

    /// ED 3. The view learns of it as every row it holds being dropped.
    private func clearScrollback() {
        guard cols > 0 else { return }
        pendingScrollbackDroppedRows += liveScrollbackRows
        scrollbackCells.removeAll(keepingCapacity: true)
        scrollbackStartRow = 0
        pendingScrollbackRows = 0
    }

    private func markDirty(_ row: Int) {
        dirtyFlags[row] = true
    }

    private func markDirty(_ range: ClosedRange<Int>) {
        dirtyFlags.withUnsafeMutableBufferPointer { flags in
            for row in range { flags[row] = true }
        }
    }

    private func markAllDirty() {
        guard rows > 0 else { return }
        markDirty(0...(rows - 1))
    }

    /// The dirty rows as the snapshot carries them, cleared as they are read.
    private func takeDirtyRows() -> IndexSet {
        var set = IndexSet()
        dirtyFlags.withUnsafeMutableBufferPointer { flags in
            var row = 0
            let count = flags.count
            while row < count {
                guard flags[row] else {
                    row += 1
                    continue
                }
                var end = row
                while end < count, flags[end] {
                    flags[end] = false
                    end += 1
                }
                set.insert(integersIn: row..<end)
                row = end
            }
        }
        return set
    }

    /// What erasing leaves behind. xterm-256color declares `bce`, so a program
    /// paints a coloured background by erasing with that colour set, and the
    /// erased cells must keep it.
    private func blankCell() -> TerminalCell {
        var cell = TerminalCell()
        cell.backgroundColor = currentStyle.backgroundColor
        return cell
    }

    private func fillRow(_ row: Int, with cell: TerminalCell) {
        let start = row * cols
        let count = cols
        cells.withUnsafeMutableBufferPointer { storage in
            guard let base = storage.baseAddress else { return }
            (base + start).update(repeating: cell, count: count)
        }
        markDirty(row)
    }

    private func fill(row: Int, from start: Int, to end: Int) {
        let start = max(0, start)
        let end = min(cols, end)
        guard start < end else { return }
        detachWideCharacter(row: row, col: start)
        detachWideCharacter(row: row, col: end)
        let blank = blankCell()
        let rowStart = row * cols
        for col in start..<end {
            cells[rowStart + col] = blank
        }
        markDirty(row)
    }

    private func setCell(row: Int, col: Int, _ cell: TerminalCell) {
        cells[index(row: row, col: col)] = cell
        markDirty(row)
    }

    private func isContinuation(row: Int, col: Int) -> Bool {
        guard col > 0, col < cols else { return false }
        return Self.isWide(cells[index(row: row, col: col - 1)].scalar)
    }

    /// Writing into either half of a wide character destroys the whole of it,
    /// as on the host: the half that is not overwritten becomes a blank.
    private func detachWideCharacter(row: Int, col: Int) {
        guard col > 0, col < cols, isContinuation(row: row, col: col) else { return }
        cells[index(row: row, col: col - 1)] = blankCell()
        markDirty(row)
    }

    private func styledCell(_ scalar: UnicodeScalar) -> TerminalCell {
        var cell = currentStyle
        cell.scalar = scalar.value
        return cell
    }

    private static func decSpecialGraphics(_ scalar: UnicodeScalar) -> UnicodeScalar? {
        switch scalar {
        case "`": return "◆"
        case "a": return "▒"
        case "b": return "␉"
        case "c": return "␌"
        case "d": return "␍"
        case "e": return "␊"
        case "f": return "°"
        case "g": return "±"
        case "h": return "␤"
        case "i": return "␋"
        case "j": return "┘"
        case "k": return "┐"
        case "l": return "┌"
        case "m": return "└"
        case "n": return "┼"
        case "o": return "⎺"
        case "p": return "⎻"
        case "q": return "─"
        case "r": return "⎼"
        case "s": return "⎽"
        case "t": return "├"
        case "u": return "┤"
        case "v": return "┴"
        case "w": return "┬"
        case "x": return "│"
        case "y": return "≤"
        case "z": return "≥"
        case "{": return "π"
        case "|": return "≠"
        case "}": return "£"
        case "~": return "·"
        default: return nil
        }
    }

    /// Columns a scalar occupies, as the host's `wcwidth` counts them: what
    /// every program there used to lay out the line. Not private: the
    /// end-to-end bench lays Muxi's cells out in columns with it.
    static func displayWidth(of scalar: UnicodeScalar) -> Int {
        let value = scalar.value
        if value < 0x300 {
            return 1
        }
        // The wide ranges are a short binary search; most non-ASCII text a
        // terminal sees is CJK, so they are tried before the category lookup.
        if isWide(value) {
            return 2
        }
        if (0x300...0x36f).contains(value) || (0x1160...0x11ff).contains(value)
            || (0x200b...0x200f).contains(value) || (0xfe00...0xfe0f).contains(value) {
            return 0
        }
        if value < 0x483 || value == 0xfffd {
            return 1
        }
        switch scalar.properties.generalCategory {
        case .nonspacingMark, .enclosingMark, .format:
            return 0
        default:
            return 1
        }
    }

    private static let wideRanges: [ClosedRange<UInt32>] = [
        0x1100...0x115f, 0x231a...0x231b, 0x2329...0x232a, 0x23e9...0x23ec, 0x23f0...0x23f0,
        0x23f3...0x23f3, 0x25fd...0x25fe, 0x2614...0x2615, 0x2648...0x2653, 0x267f...0x267f,
        0x2693...0x2693, 0x26a1...0x26a1, 0x26aa...0x26ab, 0x26bd...0x26be, 0x26c4...0x26c5,
        0x26ce...0x26ce, 0x26d4...0x26d4, 0x26ea...0x26ea, 0x26f2...0x26f3, 0x26f5...0x26f5,
        0x26fa...0x26fa, 0x26fd...0x26fd, 0x2705...0x2705, 0x270a...0x270b, 0x2728...0x2728,
        0x274c...0x274c, 0x274e...0x274e, 0x2753...0x2755, 0x2757...0x2757, 0x2795...0x2797,
        0x27b0...0x27b0, 0x27bf...0x27bf, 0x2b1b...0x2b1c, 0x2b50...0x2b50, 0x2b55...0x2b55,
        0x2e80...0x303e, 0x3041...0x33ff, 0x3400...0x4dbf, 0x4e00...0x9fff, 0xa000...0xa4cf,
        0xa960...0xa97f, 0xac00...0xd7a3, 0xf900...0xfaff, 0xfe10...0xfe19, 0xfe30...0xfe6f,
        0xff00...0xff60, 0xffe0...0xffe6, 0x16fe0...0x16fe4, 0x17000...0x18aff, 0x1b000...0x1b2ff,
        0x1f004...0x1f004, 0x1f0cf...0x1f0cf, 0x1f18e...0x1f18e, 0x1f191...0x1f19a, 0x1f200...0x1f202,
        0x1f210...0x1f23b, 0x1f240...0x1f248, 0x1f250...0x1f251, 0x1f260...0x1f265, 0x1f300...0x1f320,
        0x1f32d...0x1f335, 0x1f337...0x1f37c, 0x1f37e...0x1f393, 0x1f3a0...0x1f3ca, 0x1f3cf...0x1f3d3,
        0x1f3e0...0x1f3f0, 0x1f3f4...0x1f3f4, 0x1f3f8...0x1f43e, 0x1f440...0x1f440, 0x1f442...0x1f4fc,
        0x1f4ff...0x1f53d, 0x1f54b...0x1f54e, 0x1f550...0x1f567, 0x1f57a...0x1f57a, 0x1f595...0x1f596,
        0x1f5a4...0x1f5a4, 0x1f5fb...0x1f64f, 0x1f680...0x1f6c5, 0x1f6cc...0x1f6cc, 0x1f6d0...0x1f6d2,
        0x1f6d5...0x1f6d7, 0x1f6dc...0x1f6df, 0x1f6eb...0x1f6ec, 0x1f6f4...0x1f6fc, 0x1f7e0...0x1f7eb,
        0x1f7f0...0x1f7f0, 0x1f90c...0x1f93a, 0x1f93c...0x1f945, 0x1f947...0x1f9ff, 0x1fa70...0x1faff,
        0x20000...0x2fffd, 0x30000...0x3fffd,
    ]

    static func isWide(_ value: UInt32) -> Bool {
        guard value >= 0x1100 else { return false }
        // Kana, CJK ideographs and Hangul syllables: most of the wide text there
        // is, answered without the search.
        if (0x3041...0x9fff).contains(value) || (0xac00...0xd7a3).contains(value) {
            return true
        }
        var low = 0
        var high = wideRanges.count - 1
        while low <= high {
            let mid = (low + high) / 2
            if value < wideRanges[mid].lowerBound {
                high = mid - 1
            } else if value > wideRanges[mid].upperBound {
                low = mid + 1
            } else {
                return true
            }
        }
        return false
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
    var applicationCursorKeys = false
    var insertMode = false
    var autowrap = true
    var cursorVisible = true
    /// Answers to the host's queries, to be written back to it in order.
    var replies: [UInt8] = []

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
