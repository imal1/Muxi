import Foundation

/// What the terminal view draws from: the visible grid and the scrollback, kept
/// up to date by merging the engine's snapshots, most of which are deltas that
/// carry only the rows that changed.
///
/// It lived inside `TerminalView`, where nothing outside UIKit could reach it.
/// The end-to-end bench needs to check the screen the user actually sees — the
/// grid after every delta has been merged, in order — not just the buffer the
/// deltas were cut from, so the merge is here and the view holds one of these.
struct TerminalGridCache {
    private(set) var visibleCells: [TerminalCell] = []
    private(set) var visibleRows = 24
    private(set) var visibleCols = 80
    /// History, oldest first, from `scrollbackStart` on. Rows the engine drops
    /// off the front are skipped by moving the start; the storage is compacted
    /// once in a while. A `removeFirst` per snapshot moved the whole history on
    /// the main thread for every frame of a long log.
    private var scrollbackStorage: [TerminalCell] = []
    private var scrollbackStart = 0
    private(set) var scrollbackRows = 0
    private(set) var scrollbackCols = 80

    /// The history as one array. A copy: for tests, not for drawing.
    var scrollbackCells: [TerminalCell] {
        Array(scrollbackStorage[scrollbackStart...])
    }

    /// One history row, oldest row 0, without copying.
    func scrollbackRowCells(_ row: Int) -> ArraySlice<TerminalCell>? {
        guard row >= 0, row < scrollbackRows else { return nil }
        let start = scrollbackStart + row * scrollbackCols
        let end = start + scrollbackCols
        guard end <= scrollbackStorage.count else { return nil }
        return scrollbackStorage[start..<end]
    }

    func scrollbackCell(row: Int, col: Int) -> TerminalCell {
        scrollbackStorage[scrollbackStart + row * scrollbackCols + col]
    }

    mutating func apply(_ snapshot: TerminalSnapshot) {
        applyVisible(snapshot)
        applyScrollback(snapshot)
    }

    mutating func applyVisible(_ snapshot: TerminalSnapshot) {
        let expectedCells = snapshot.cols * snapshot.rows
        let cacheMatchesSnapshot = visibleCols == snapshot.cols &&
            visibleRows == snapshot.rows &&
            visibleCells.count == expectedCells
        let deltaContainsCompleteGrid = snapshot.cellMode == .delta && snapshot.cells.count == expectedCells

        if snapshot.cellMode == .full || deltaContainsCompleteGrid {
            visibleCells = snapshot.cells
            visibleRows = snapshot.rows
            visibleCols = snapshot.cols
            return
        }

        guard cacheMatchesSnapshot else {
            visibleCells = Array(repeating: TerminalCell(), count: expectedCells)
            visibleRows = snapshot.rows
            visibleCols = snapshot.cols
            mergeVisibleDelta(snapshot)
            return
        }

        mergeVisibleDelta(snapshot)
    }

    private mutating func mergeVisibleDelta(_ snapshot: TerminalSnapshot) {
        var sourceRow = 0
        for row in snapshot.dirtyRows {
            guard row >= 0, row < snapshot.rows else { continue }
            let sourceStart = sourceRow * snapshot.cols
            let sourceEnd = sourceStart + snapshot.cols
            guard sourceEnd <= snapshot.cells.count else { break }
            let destinationStart = row * visibleCols
            visibleCells.replaceSubrange(
                destinationStart..<(destinationStart + visibleCols),
                with: snapshot.cells[sourceStart..<sourceEnd]
            )
            sourceRow += 1
        }
    }

    mutating func applyScrollback(_ snapshot: TerminalSnapshot) {
        guard !snapshot.usesAlternateScreen, snapshot.scrollbackRows > 0 else {
            clearScrollback(cols: snapshot.cols)
            return
        }

        let expectedCells = snapshot.scrollbackRows * snapshot.cols
        let deltaContainsCompleteHistory = snapshot.scrollbackMode == .delta && snapshot.scrollbackCells.count == expectedCells
        if snapshot.scrollbackMode == .full || deltaContainsCompleteHistory {
            scrollbackStorage = snapshot.scrollbackCells
            scrollbackStart = 0
            scrollbackRows = snapshot.scrollbackRows
            scrollbackCols = snapshot.cols
            return
        }

        guard scrollbackCols == snapshot.cols else {
            clearScrollback(cols: snapshot.cols)
            return
        }

        var liveCells = scrollbackStorage.count - scrollbackStart
        let droppedCells = min(snapshot.scrollbackDroppedRows * snapshot.cols, liveCells)
        scrollbackStart += droppedCells
        liveCells -= droppedCells
        if !snapshot.scrollbackCells.isEmpty {
            scrollbackStorage.append(contentsOf: snapshot.scrollbackCells)
            liveCells += snapshot.scrollbackCells.count
        }
        if liveCells > expectedCells {
            scrollbackStart += liveCells - expectedCells
            liveCells = expectedCells
        }
        // Compact when the skipped front outgrows what is kept, so the slack
        // never exceeds the history itself and the move happens rarely.
        if scrollbackStart > 0, scrollbackStart >= max(liveCells, 64 * snapshot.cols) {
            scrollbackStorage.removeFirst(scrollbackStart)
            scrollbackStart = 0
        }

        scrollbackRows = liveCells / snapshot.cols
        scrollbackCols = snapshot.cols
    }

    private mutating func clearScrollback(cols: Int) {
        scrollbackStorage.removeAll(keepingCapacity: true)
        scrollbackStart = 0
        scrollbackRows = 0
        scrollbackCols = cols
    }
}
