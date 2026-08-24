import UIKit

final class TerminalView: UIView, UIKeyInput {
    var inputSink: (([UInt8]) -> Void)?
    var resizeSink: ((Int, Int) -> Void)?
    var titleSink: ((String) -> Void)?
    var modifiersConsumed: (() -> Void)?
    var latchedControl = false
    var latchedAlt = false
    /// Off means Option composes a character the way the system keyboard does.
    var optionAsMeta = true
    /// The last snapshot the session delivered. Readable so a test can take what
    /// the transport produced, flag it, and hand it back.
    private(set) var snapshot = TerminalSnapshot(cols: 80, rows: 24, cells: [], dirtyRows: [], cursorRow: 0, cursorCol: 0)
    /// The colour caches below are keyed on cell attributes, which do not include
    /// the theme, so both are dropped whenever the theme changes.
    var theme = TerminalTheme.paper {
        didSet {
            guard theme != oldValue else { return }
            colorCache.removeAll(keepingCapacity: true)
            textAttributesCache.removeAll(keepingCapacity: true)
            backgroundColor = theme.background
            setNeedsDisplay()
        }
    }
    /// A disconnected session keeps its last screen, greyed, so the user does not
    /// lose sight of what they were doing.
    var isDimmed = false {
        didSet {
            guard isDimmed != oldValue else { return }
            setNeedsDisplay()
        }
    }
    /// Setting either recomputes the cell metrics, which the existing
    /// metrics-to-columns path then propagates through to the host as a resize.
    var fontFace = TerminalFontFace.system {
        didSet {
            guard fontFace != oldValue else { return }
            applyFont()
        }
    }
    var fontSize: CGFloat = 14 {
        didSet {
            guard fontSize != oldValue else { return }
            applyFont()
        }
    }
    private var font = TerminalFontFace.system.font(size: 14, bold: false)
    private var boldFont = TerminalFontFace.system.font(size: 14, bold: true)
    private var cellSize = CGSize(width: 8.4, height: 17)
    private var colorCache: [TerminalColor: UIColor] = [:]
    private var textAttributesCache: [TextAttributesKey: [NSAttributedString.Key: Any]] = [:]
    private var cachedVisibleCells: [TerminalCell] = []
    private var cachedVisibleRows = 24
    private var cachedVisibleCols = 80
    private var cachedScrollbackCells: [TerminalCell] = []
    private var cachedScrollbackRows = 0
    private var cachedScrollbackCols = 80
    private var lastReportedSize = TerminalWindowSize(cols: 0, rows: 0)
    private var activeTouch: UITouch?
    private var viewportOffsetRows = 0
    private var selectionAnchor: CellPosition?
    private var selectionFocus: CellPosition?
    private var isSelecting = false
    private var focusReported = false
    private var previousTitle: String?
    private var cursorOn = true
    private var blinkTimer: Timer?
    /// UIMenuController does nothing from iOS 18 on, which left copy and paste
    /// unreachable however long the terminal was pressed.
    private lazy var editMenu = UIEditMenuInteraction(delegate: nil)

    /// `padding:9px 10px 12px` on the design's scroll area. Glyphs sat against the
    /// bezel without it. It has to reach the hit-testing and the size reported to
    /// the host as well as the drawing, or a tap lands one cell off and the host
    /// writes into a column that is not on screen.
    private let contentInset = UIEdgeInsets(top: 9, left: 10, bottom: 12, right: 10)

    var visibleColumns: Int {
        max(1, Int((bounds.width - contentInset.left - contentInset.right) / cellSize.width))
    }

    var visibleRows: Int {
        max(1, Int((bounds.height - contentInset.top - contentInset.bottom) / cellSize.height))
    }

    private func originX(col: Int) -> CGFloat { contentInset.left + CGFloat(col) * cellSize.width }
    private func originY(row: Int) -> CGFloat { contentInset.top + CGFloat(row) * cellSize.height }

    private func col(atX x: CGFloat) -> Int {
        min(max(Int((x - contentInset.left) / cellSize.width), 0), max(snapshot.cols - 1, 0))
    }

    private func row(atY y: CGFloat) -> Int {
        min(max(Int((y - contentInset.top) / cellSize.height), 0), max(snapshot.rows - 1, 0))
    }
    var hasText: Bool { true }
    override var canBecomeFirstResponder: Bool { true }
    var keyboardAppearance: UIKeyboardAppearance {
        theme == .night ? .dark : .light
    }
    var autocorrectionType: UITextAutocorrectionType {
        get { .no }
        set {}
    }
    var autocapitalizationType: UITextAutocapitalizationType {
        get { .none }
        set {}
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = true
        backgroundColor = theme.background
        contentMode = .redraw
        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.cancelsTouchesInView = false
        addGestureRecognizer(pan)
        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
        longPress.minimumPressDuration = 0.35
        addGestureRecognizer(longPress)
        addInteraction(editMenu)
        NotificationCenter.default.addObserver(self, selector: #selector(applicationDidBecomeActive), name: UIApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(applicationWillResignActive), name: UIApplication.willResignActiveNotification, object: nil)
        recalculateMetrics()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        blinkTimer?.invalidate()
    }


    func apply(_ snapshot: TerminalSnapshot) {
        let signpost = TerminalSignposts.begin("TerminalView.apply")
        defer { TerminalSignposts.end("TerminalView.apply", signpost) }

        let wasAtBottom = viewportOffsetRows == 0
        let previousCursorRow = self.snapshot.cursorRow
        let previousCursorCol = self.snapshot.cursorCol
        let focusWasEnabled = self.snapshot.focusReportingEnabled
        applyVisibleSnapshot(snapshot)
        applyScrollbackSnapshot(snapshot)
        self.snapshot = snapshot
        if let clipboardWrite = snapshot.clipboardWrite {
            UIPasteboard.general.string = clipboardWrite
        }
        if let title = snapshot.title, title != previousTitle {
            previousTitle = title
            titleSink?(title)
        }
        if !focusWasEnabled, snapshot.focusReportingEnabled, window != nil {
            sendFocusIfNeeded(true)
        } else if focusWasEnabled, !snapshot.focusReportingEnabled {
            focusReported = false
        }
        if snapshot.usesAlternateScreen || cachedScrollbackRows == 0 {
            viewportOffsetRows = 0
        } else {
            viewportOffsetRows = min(viewportOffsetRows, cachedScrollbackRows)
        }
        clampSelectionToSnapshot()

        if !wasAtBottom || viewportOffsetRows > 0 {
            setNeedsDisplay()
        } else if snapshot.dirtyRows.isEmpty {
            setNeedsDisplayForCursorMove(
                fromRow: previousCursorRow,
                fromCol: previousCursorCol,
                toRow: snapshot.cursorRow,
                toCol: snapshot.cursorCol
            )
        } else {
            for row in snapshot.dirtyRows {
                setNeedsDisplay(rowRect(row))
            }
        }
    }

    func insertText(_ text: String) {
        let signpost = TerminalSignposts.begin("TerminalView.insertText")
        defer { TerminalSignposts.end("TerminalView.insertText", signpost) }

        // A modifier latched in the toolbar composes with the next key, wherever
        // that key comes from.
        if let character = text.first, latchedControl || latchedAlt {
            let bytes = latchedControl
                ? TerminalInputEncoder.bytes(for: .control(character))
                : TerminalInputEncoder.bytes(for: .meta(character))
            modifiersConsumed?()
            if !bytes.isEmpty {
                inputSink?(bytes)
                return
            }
        }

        inputSink?(Array(text.utf8))
    }

    func deleteBackward() {
        let signpost = TerminalSignposts.begin("TerminalView.deleteBackward")
        defer { TerminalSignposts.end("TerminalView.deleteBackward", signpost) }

        inputSink?(TerminalInputEncoder.deleteBackwardBytes)
    }

    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        if action == #selector(paste(_:)) {
            return UIPasteboard.general.hasStrings
        }
        if action == #selector(copy(_:)) {
            return selectedText() != nil
        }
        return super.canPerformAction(action, withSender: sender)
    }

    override func copy(_ sender: Any?) {
        guard let text = selectedText() else { return }
        let oldSelection = selectionRange()
        UIPasteboard.general.string = text
        selectionAnchor = nil
        selectionFocus = nil
        isSelecting = false
        editMenu.dismissMenu()
        invalidateSelectionChange(from: oldSelection, to: nil)
    }

    override func paste(_ sender: Any?) {
        let signpost = TerminalSignposts.begin("TerminalView.paste")
        defer { TerminalSignposts.end("TerminalView.paste", signpost) }

        guard let text = UIPasteboard.general.string, !text.isEmpty else { return }
        let bytes = TerminalInputEncoder.bracketedPasteBytes(for: text, enabled: snapshot.bracketedPasteEnabled)
        inputSink?(bytes)
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        let signpost = TerminalSignposts.begin("TerminalView.pressesBegan")
        defer { TerminalSignposts.end("TerminalView.pressesBegan", signpost) }

        var handled = false
        for press in presses {
            guard let bytes = TerminalInputEncoder.bytes(for: press, optionAsMeta: optionAsMeta) else { continue }
            inputSink?(bytes)
            handled = true
        }
        if !handled {
            super.pressesBegan(presses, with: event)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        recalculateMetrics()
        reportResizeIfNeeded()
        setNeedsDisplay()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        becomeFirstResponder()
        if window == nil {
            sendFocusIfNeeded(false)
            // The blink is a timer; it stops rather than ticking behind a screen
            // nobody is looking at.
            stopBlinking()
        } else {
            sendFocusIfNeeded(true)
            startBlinking()
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        // Anything else on screen that takes the keyboard — the toolbar, the
        // drawer, a sheet — leaves the terminal deaf until it is touched again,
        // and a terminal nobody can type into is not worth showing.
        if !isFirstResponder {
            becomeFirstResponder()
        }
        guard snapshot.mouseTrackingMode != .off,
              snapshot.sgrMouseEnabled,
              let touch = touches.first else {
            super.touchesBegan(touches, with: event)
            return
        }
        activeTouch = touch
        sendMouse(.press, at: touch.location(in: self))
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard snapshot.sgrMouseEnabled,
              let touch = activeTouch,
              touches.contains(where: { $0 === touch }) else {
            super.touchesMoved(touches, with: event)
            return
        }

        switch snapshot.mouseTrackingMode {
        case .drag:
            sendMouse(.drag, at: touch.location(in: self))
        case .any:
            sendMouse(.move, at: touch.location(in: self))
        case .normal, .off:
            break
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard snapshot.sgrMouseEnabled,
              let touch = activeTouch,
              touches.contains(where: { $0 === touch }) else {
            super.touchesEnded(touches, with: event)
            return
        }
        sendMouse(.release, at: touch.location(in: self))
        activeTouch = nil
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        activeTouch = nil
        super.touchesCancelled(touches, with: event)
    }

    override func draw(_ rect: CGRect) {
        let signpost = TerminalSignposts.begin("TerminalView.draw")
        defer { TerminalSignposts.end("TerminalView.draw", signpost) }

        guard let context = UIGraphicsGetCurrentContext(), !cachedVisibleCells.isEmpty else { return }
        context.setFillColor(theme.background.cgColor)
        context.fill(rect)

        let startRow = max(0, Int((rect.minY - contentInset.top) / cellSize.height))
        let endRow = min(snapshot.rows - 1, Int((rect.maxY.nextDown - contentInset.top) / cellSize.height))
        guard startRow <= endRow else { return }
        let selection = selectionRange()
        for row in startRow...endRow where row < snapshot.rows {
            drawRow(row, selection: selection, context: context)
        }
        if viewportOffsetRows == 0, !isDimmed {
            drawCursor(context)
        }
        if isDimmed {
            context.setFillColor(theme.background.withAlphaComponent(0.55).cgColor)
            context.fill(rect)
        }
    }

    private func drawRow(_ row: Int, selection: CellRange?, context: CGContext) {
        let y = originY(row: row)
        let globalRow = globalRow(forVisibleRow: row)
        guard let rowCells = cachedCellsForGlobalRow(globalRow) else { return }
        let rowStartIndex = rowCells.startIndex
        let selectedColumns = selectedColumns(globalRow: globalRow, in: selection)
        var col = 0
        while col < snapshot.cols {
            let cell = rowCells[rowStartIndex + col]
            let selected = selectedColumns?.contains(col) ?? false
            let backgroundKey = BackgroundFillKey(color: cell.backgroundColor, selected: selected)
            let startCol = col
            col += 1
            while col < snapshot.cols {
                let nextCell = rowCells[rowStartIndex + col]
                let nextSelected = selectedColumns?.contains(col) ?? false
                let nextKey = BackgroundFillKey(color: nextCell.backgroundColor, selected: nextSelected)
                guard nextKey == backgroundKey else { break }
                col += 1
            }
            fillBackground(rowY: y, startCol: startCol, endCol: col, key: backgroundKey, context: context)
        }

        col = 0
        while col < snapshot.cols {
            let cell = rowCells[rowStartIndex + col]
            guard !cell.isBlank else {
                col += 1
                continue
            }

            let selected = selectedColumns?.contains(col) ?? false
            let key = textAttributesKey(for: cell, selected: selected)
            let startCol = col
            var text = ""
            text.unicodeScalars.append(cell.unicodeScalar)
            col += 1
            while col < snapshot.cols {
                let nextCell = rowCells[rowStartIndex + col]
                guard !nextCell.isBlank else { break }
                let nextSelected = selectedColumns?.contains(col) ?? false
                guard textAttributesKey(for: nextCell, selected: nextSelected) == key else { break }
                text.unicodeScalars.append(nextCell.unicodeScalar)
                col += 1
            }

            text.draw(
                at: CGPoint(x: originX(col: startCol), y: y),
                withAttributes: textAttributes(for: key)
            )
        }
    }

    private func fillBackground(rowY: CGFloat, startCol: Int, endCol: Int, key: BackgroundFillKey, context: CGContext) {
        guard key.selected || key.color != .defaultBackground else { return }
        let rect = CGRect(
            x: originX(col: startCol),
            y: rowY,
            width: CGFloat(endCol - startCol) * cellSize.width,
            height: cellSize.height
        )
        context.setFillColor(backgroundColor(for: key).cgColor)
        context.fill(rect)
    }

    private func backgroundColor(for key: BackgroundFillKey) -> UIColor {
        key.selected ? theme.selection : cachedColor(key.color)
    }

    private func textAttributesKey(for cell: TerminalCell, selected: Bool) -> TextAttributesKey {
        TextAttributesKey(
            foreground: selected ? .defaultForeground : cell.foregroundColor,
            bold: cell.bold,
            selected: selected,
            unconfirmed: cell.unconfirmed
        )
    }

    private func textAttributes(for key: TextAttributesKey) -> [NSAttributedString.Key: Any] {
        if let cached = textAttributesCache[key] {
            return cached
        }

        // Selection wins over prediction: a highlighted run has to stay legible
        // against the selection fill whatever the Host has confirmed.
        let foreground: UIColor
        if key.selected {
            foreground = theme.selectedForeground
        } else if key.unconfirmed {
            foreground = theme.predict
        } else {
            foreground = cachedColor(key.foreground)
        }

        let attrs: [NSAttributedString.Key: Any] = [
            .font: key.bold ? boldFont : font,
            .foregroundColor: foreground
        ]
        textAttributesCache[key] = attrs
        return attrs
    }

    private func drawCursor(_ context: CGContext) {
        // It was white at 22% alpha, which on the day theme's #FBFAF5 paper is
        // white on near-white — the cursor was very nearly invisible.
        context.setFillColor(theme.accent.withAlphaComponent(cursorOn ? 1 : 0.05).cgColor)
        context.fill(cursorRect)
    }

    private var cursorRect: CGRect {
        CGRect(
            x: originX(col: snapshot.cursorCol),
            y: originY(row: snapshot.cursorRow),
            width: min(Self.cursorWidth, cellSize.width),
            height: cellSize.height
        )
    }

    /// `animation:mxCaret 1.1s steps(1)` — on for the first 48% of the cycle, then
    /// `.05` for the rest. Stepped, so it is a timer flipping a flag rather than an
    /// animation interpolating an alpha.
    private static let cursorWidth: CGFloat = 7
    private static let blinkPeriod: TimeInterval = 1.1
    private static let blinkOnFraction = 0.48

    private func startBlinking() {
        blinkTimer?.invalidate()
        cursorOn = true
        scheduleBlink()
    }

    private func scheduleBlink() {
        let interval = Self.blinkPeriod * (cursorOn ? Self.blinkOnFraction : 1 - Self.blinkOnFraction)
        blinkTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.cursorOn.toggle()
                self.setNeedsDisplay(self.cursorRect)
                self.scheduleBlink()
            }
        }
    }

    private func stopBlinking() {
        blinkTimer?.invalidate()
        blinkTimer = nil
    }

    private func setNeedsDisplayForCursorMove(fromRow: Int, fromCol: Int, toRow: Int, toCol: Int) {
        guard fromRow != toRow || fromCol != toCol else { return }
        setNeedsDisplay(rowRect(fromRow))
        if toRow != fromRow {
            setNeedsDisplay(rowRect(toRow))
        }
    }

    private func rowRect(_ row: Int) -> CGRect {
        CGRect(x: 0, y: originY(row: row), width: bounds.width, height: cellSize.height)
    }

    private func applyFont() {
        font = fontFace.font(size: fontSize, bold: false)
        boldFont = fontFace.font(size: fontSize, bold: true)
        colorCache.removeAll(keepingCapacity: true)
        textAttributesCache.removeAll(keepingCapacity: true)
        recalculateMetrics()
        reportResizeIfNeeded()
        setNeedsDisplay()
    }

    /// The design's line height is 1.42 — 19.9pt at a 14pt font. Deriving it from
    /// `font.lineHeight` gave about 1.36, which is the font's own leading rather
    /// than the design's.
    static let lineHeightRatio: CGFloat = 1.42

    private func recalculateMetrics() {
        let sample = "M" as NSString
        let size = sample.size(withAttributes: [.font: font])
        cellSize = CGSize(width: ceil(size.width), height: ceil(font.pointSize * Self.lineHeightRatio))
        textAttributesCache.removeAll(keepingCapacity: true)
    }

    private func cachedColor(_ color: TerminalColor) -> UIColor {
        if let cached = colorCache[color] {
            return cached
        }

        let uiColor = theme.color(color)
        colorCache[color] = uiColor
        return uiColor
    }

    private func reportResizeIfNeeded() {
        let next = TerminalWindowSize(cols: visibleColumns, rows: visibleRows)
        guard next != lastReportedSize else { return }
        lastReportedSize = next
        resizeSink?(next.cols, next.rows)
    }

    private func applyVisibleSnapshot(_ snapshot: TerminalSnapshot) {
        let expectedCells = snapshot.cols * snapshot.rows
        let cacheMatchesSnapshot = cachedVisibleCols == snapshot.cols &&
            cachedVisibleRows == snapshot.rows &&
            cachedVisibleCells.count == expectedCells
        let deltaContainsCompleteGrid = snapshot.cellMode == .delta && snapshot.cells.count == expectedCells

        if snapshot.cellMode == .full || deltaContainsCompleteGrid {
            cachedVisibleCells = snapshot.cells
            cachedVisibleRows = snapshot.rows
            cachedVisibleCols = snapshot.cols
            return
        }

        guard cacheMatchesSnapshot else {
            cachedVisibleCells = Array(repeating: TerminalCell(), count: expectedCells)
            cachedVisibleRows = snapshot.rows
            cachedVisibleCols = snapshot.cols
            mergeVisibleDelta(snapshot)
            return
        }

        mergeVisibleDelta(snapshot)
    }

    private func mergeVisibleDelta(_ snapshot: TerminalSnapshot) {
        var sourceRow = 0
        for row in snapshot.dirtyRows {
            guard row >= 0, row < snapshot.rows else { continue }
            let sourceStart = sourceRow * snapshot.cols
            let sourceEnd = sourceStart + snapshot.cols
            guard sourceEnd <= snapshot.cells.count else { break }
            let destinationStart = row * cachedVisibleCols
            cachedVisibleCells.replaceSubrange(
                destinationStart..<(destinationStart + cachedVisibleCols),
                with: snapshot.cells[sourceStart..<sourceEnd]
            )
            sourceRow += 1
        }
    }

    private func applyScrollbackSnapshot(_ snapshot: TerminalSnapshot) {
        guard !snapshot.usesAlternateScreen, snapshot.scrollbackRows > 0 else {
            cachedScrollbackCells.removeAll(keepingCapacity: true)
            cachedScrollbackRows = 0
            cachedScrollbackCols = snapshot.cols
            return
        }

        let expectedCells = snapshot.scrollbackRows * snapshot.cols
        let deltaContainsCompleteHistory = snapshot.scrollbackMode == .delta && snapshot.scrollbackCells.count == expectedCells
        if snapshot.scrollbackMode == .full || deltaContainsCompleteHistory {
            cachedScrollbackCells = snapshot.scrollbackCells
            cachedScrollbackRows = snapshot.scrollbackRows
            cachedScrollbackCols = snapshot.cols
            return
        }

        guard cachedScrollbackCols == snapshot.cols else {
            cachedScrollbackCells.removeAll(keepingCapacity: true)
            cachedScrollbackRows = 0
            cachedScrollbackCols = snapshot.cols
            return
        }

        let droppedCells = min(snapshot.scrollbackDroppedRows * snapshot.cols, cachedScrollbackCells.count)
        if droppedCells > 0 {
            cachedScrollbackCells.removeFirst(droppedCells)
        }
        if !snapshot.scrollbackCells.isEmpty {
            cachedScrollbackCells.append(contentsOf: snapshot.scrollbackCells)
        }

        if cachedScrollbackCells.count > expectedCells {
            cachedScrollbackCells.removeFirst(cachedScrollbackCells.count - expectedCells)
        }

        cachedScrollbackRows = cachedScrollbackCells.count / snapshot.cols
        cachedScrollbackCols = snapshot.cols
    }

    @objc private func handlePan(_ recognizer: UIPanGestureRecognizer) {
        guard !isSelecting else { return }
        guard snapshot.mouseTrackingMode == .off,
              !snapshot.usesAlternateScreen,
              cachedScrollbackRows > 0 else {
            return
        }

        let translation = recognizer.translation(in: self)
        let rowDelta = Int(translation.y / cellSize.height)
        guard rowDelta != 0 else { return }
        viewportOffsetRows = min(max(viewportOffsetRows + rowDelta, 0), cachedScrollbackRows)
        recognizer.setTranslation(.zero, in: self)
        setNeedsDisplay()
    }

    @objc private func handleLongPress(_ recognizer: UILongPressGestureRecognizer) {
        guard snapshot.mouseTrackingMode == .off else { return }
        let point = recognizer.location(in: self)
        let position = cellPosition(at: point)

        switch recognizer.state {
        case .began:
            let oldSelection = selectionRange()
            becomeFirstResponder()
            isSelecting = true
            selectionAnchor = position
            selectionFocus = position
            invalidateSelectionChange(from: oldSelection, to: selectionRange())
        case .changed:
            guard isSelecting else { return }
            let oldSelection = selectionRange()
            selectionFocus = position
            invalidateSelectionChange(from: oldSelection, to: selectionRange())
        case .ended, .cancelled, .failed:
            guard isSelecting else { return }
            let oldSelection = selectionRange()
            selectionFocus = position
            showCopyMenu(at: point)
            invalidateSelectionChange(from: oldSelection, to: selectionRange())
        default:
            break
        }
    }

    private func sendMouse(_ action: TerminalInputEncoder.MouseAction, at point: CGPoint) {
        let signpost = TerminalSignposts.begin("TerminalView.sendMouse")
        defer { TerminalSignposts.end("TerminalView.sendMouse", signpost) }

        let col = col(atX: point.x)
        let row = row(atY: point.y)
        let bytes = TerminalInputEncoder.sgrMouseBytes(action: action, col: col, row: row)
        inputSink?(bytes)
    }

    private func globalRow(forVisibleRow row: Int) -> Int {
        cachedScrollbackRows - viewportOffsetRows + row
    }

    private func cellPosition(at point: CGPoint) -> CellPosition {
        let col = col(atX: point.x)
        let visibleRow = row(atY: point.y)
        return CellPosition(row: globalRow(forVisibleRow: visibleRow), col: col)
    }

    private func isSelected(globalRow: Int, col: Int, in range: CellRange?) -> Bool {
        guard let range else { return false }
        let position = CellPosition(row: globalRow, col: col)
        return range.contains(position)
    }

    private func selectedColumns(globalRow: Int, in range: CellRange?) -> ClosedRange<Int>? {
        guard let range, globalRow >= range.start.row, globalRow <= range.end.row else { return nil }
        let startCol: Int
        let endCol: Int
        if range.start.row == range.end.row {
            startCol = range.start.col
            endCol = range.end.col
        } else if globalRow == range.start.row {
            startCol = range.start.col
            endCol = snapshot.cols - 1
        } else if globalRow == range.end.row {
            startCol = 0
            endCol = range.end.col
        } else {
            startCol = 0
            endCol = snapshot.cols - 1
        }
        let clampedStart = min(max(startCol, 0), max(snapshot.cols - 1, 0))
        let clampedEnd = min(max(endCol, 0), max(snapshot.cols - 1, 0))
        return clampedStart <= clampedEnd ? clampedStart...clampedEnd : nil
    }

    private func selectionRange() -> CellRange? {
        guard let anchor = selectionAnchor, let focus = selectionFocus else { return nil }
        return CellRange(anchor, focus, cols: snapshot.cols)
    }

    private func invalidateSelectionChange(from oldRange: CellRange?, to newRange: CellRange?) {
        var rows = IndexSet()
        addVisibleRows(for: oldRange, to: &rows)
        addVisibleRows(for: newRange, to: &rows)
        guard !rows.isEmpty else { return }
        for row in rows {
            setNeedsDisplay(rowRect(row))
        }
    }

    private func addVisibleRows(for range: CellRange?, to rows: inout IndexSet) {
        guard let range else { return }
        let firstVisibleGlobalRow = globalRow(forVisibleRow: 0)
        let lastVisibleGlobalRow = globalRow(forVisibleRow: max(snapshot.rows - 1, 0))
        let firstInvalidRow = max(range.start.row, firstVisibleGlobalRow)
        let lastInvalidRow = min(range.end.row, lastVisibleGlobalRow)
        guard firstInvalidRow <= lastInvalidRow else { return }
        rows.insert(integersIn: (firstInvalidRow - firstVisibleGlobalRow)...(lastInvalidRow - firstVisibleGlobalRow))
    }

    private func selectedText() -> String? {
        guard let range = selectionRange(), !cachedVisibleCells.isEmpty else { return nil }
        var lines: [String] = []
        for row in range.start.row...range.end.row {
            var scalars = ""
            for col in 0..<snapshot.cols where range.contains(CellPosition(row: row, col: col)) {
                scalars.unicodeScalars.append(cellForGlobalRow(row, col: col).unicodeScalar)
            }
            lines.append(scalars.trimmingTrailingSpaces())
        }
        let text = lines.joined(separator: "\n")
        return text.isEmpty ? nil : text
    }

    private func cellForGlobalRow(_ row: Int, col: Int) -> TerminalCell {
        if row < cachedScrollbackRows {
            return historyCell(row: row, col: col)
        }
        return visibleCell(row: row - cachedScrollbackRows, col: col)
    }

    private func cachedCellsForGlobalRow(_ row: Int) -> ArraySlice<TerminalCell>? {
        let sourceCells: [TerminalCell]
        let sourceCols: Int
        let sourceRow: Int
        if row < cachedScrollbackRows {
            sourceCells = cachedScrollbackCells
            sourceCols = cachedScrollbackCols
            sourceRow = row
        } else {
            sourceCells = cachedVisibleCells
            sourceCols = cachedVisibleCols
            sourceRow = row - cachedScrollbackRows
        }
        guard sourceCols == snapshot.cols, sourceRow >= 0 else { return nil }
        let start = sourceRow * sourceCols
        let end = start + sourceCols
        guard end <= sourceCells.count else { return nil }
        return sourceCells[start..<end]
    }

    private func visibleCell(row: Int, col: Int) -> TerminalCell {
        cachedVisibleCells[row * cachedVisibleCols + col]
    }

    private func historyCell(row: Int, col: Int) -> TerminalCell {
        cachedScrollbackCells[row * cachedScrollbackCols + col]
    }

    /// Presented whether or not anything is selected: with no selection there is
    /// still Paste, and canPerformAction decides what the menu actually offers.
    private func showCopyMenu(at point: CGPoint) {
        editMenu.presentEditMenu(with: UIEditMenuConfiguration(identifier: nil, sourcePoint: point))
    }

    private func clampSelectionToSnapshot() {
        let maxRow = max(cachedScrollbackRows + snapshot.rows - 1, 0)
        let maxCol = max(snapshot.cols - 1, 0)
        selectionAnchor = selectionAnchor?.clamped(maxRow: maxRow, maxCol: maxCol)
        selectionFocus = selectionFocus?.clamped(maxRow: maxRow, maxCol: maxCol)
    }

    @objc private func applicationDidBecomeActive() {
        sendFocusIfNeeded(true)
    }

    @objc private func applicationWillResignActive() {
        sendFocusIfNeeded(false)
    }

    private func sendFocusIfNeeded(_ focused: Bool) {
        guard snapshot.focusReportingEnabled, focusReported != focused else { return }
        let signpost = TerminalSignposts.begin("TerminalView.sendFocus")
        defer { TerminalSignposts.end("TerminalView.sendFocus", signpost) }

        let bytes = TerminalInputEncoder.focusBytes(focused: focused)
        inputSink?(bytes)
        focusReported = focused
    }
}

private struct CellPosition: Comparable {
    var row: Int
    var col: Int

    static func < (lhs: CellPosition, rhs: CellPosition) -> Bool {
        lhs.row == rhs.row ? lhs.col < rhs.col : lhs.row < rhs.row
    }

    func clamped(maxRow: Int, maxCol: Int) -> CellPosition {
        CellPosition(row: min(max(row, 0), maxRow), col: min(max(col, 0), maxCol))
    }
}

private struct CellRange {
    let start: CellPosition
    let end: CellPosition
    let cols: Int

    init(_ a: CellPosition, _ b: CellPosition, cols: Int) {
        self.start = min(a, b)
        self.end = max(a, b)
        self.cols = cols
    }

    func contains(_ position: CellPosition) -> Bool {
        guard position.row >= start.row, position.row <= end.row else { return false }
        if start.row == end.row {
            return position.col >= start.col && position.col <= end.col
        }
        if position.row == start.row {
            return position.col >= start.col
        }
        if position.row == end.row {
            return position.col <= end.col
        }
        return true
    }
}

private struct TextAttributesKey: Hashable {
    var foreground: TerminalColor
    var bold: Bool
    var selected: Bool
    /// Part of the key, not a lookup made after it. The flag is buffer state the
    /// Host's acknowledgement rewrites, so a cached colour that ignored it would
    /// outlive the reason it was chosen.
    var unconfirmed: Bool
}

private struct BackgroundFillKey: Hashable {
    var color: TerminalColor
    var selected: Bool
}

private extension String {
    func trimmingTrailingSpaces() -> String {
        var result = self
        while result.last == " " {
            result.removeLast()
        }
        return result
    }
}
