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
    private(set) var scrollbackCells: [TerminalCell] = []
    private(set) var scrollbackRows = 0
    private(set) var scrollbackCols = 80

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
            scrollbackCells.removeAll(keepingCapacity: true)
            scrollbackRows = 0
            scrollbackCols = snapshot.cols
            return
        }

        let expectedCells = snapshot.scrollbackRows * snapshot.cols
        let deltaContainsCompleteHistory = snapshot.scrollbackMode == .delta && snapshot.scrollbackCells.count == expectedCells
        if snapshot.scrollbackMode == .full || deltaContainsCompleteHistory {
            scrollbackCells = snapshot.scrollbackCells
            scrollbackRows = snapshot.scrollbackRows
            scrollbackCols = snapshot.cols
            return
        }

        guard scrollbackCols == snapshot.cols else {
            scrollbackCells.removeAll(keepingCapacity: true)
            scrollbackRows = 0
            scrollbackCols = snapshot.cols
            return
        }

        let droppedCells = min(snapshot.scrollbackDroppedRows * snapshot.cols, scrollbackCells.count)
        if droppedCells > 0 {
            scrollbackCells.removeFirst(droppedCells)
        }
        if !snapshot.scrollbackCells.isEmpty {
            scrollbackCells.append(contentsOf: snapshot.scrollbackCells)
        }

        if scrollbackCells.count > expectedCells {
            scrollbackCells.removeFirst(scrollbackCells.count - expectedCells)
        }

        scrollbackRows = scrollbackCells.count / snapshot.cols
        scrollbackCols = snapshot.cols
    }
}
