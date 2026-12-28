import Metal
import QuartzCore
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
    /// The colour cache below is keyed on cell colours, which do not include
    /// the theme, so it is dropped whenever the theme changes.
    var theme = TerminalTheme.paper {
        didSet {
            guard theme != oldValue else { return }
            colorCache.removeAll(keepingCapacity: true)
            backgroundColor = theme.background
            scheduleRender()
        }
    }
    /// A disconnected session keeps its last screen, greyed, so the user does not
    /// lose sight of what they were doing.
    var isDimmed = false {
        didSet {
            guard isDimmed != oldValue else { return }
            scheduleRender()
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
    private var cachedVisibleCells: [TerminalCell] = []
    private var cachedVisibleStyles: [Int: TerminalCellStyle] = [:]
    private var cachedVisibleGraphemes: [Int: String] = [:]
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
    private var blinkTask: Task<Void, Never>?
    private lazy var editMenu = UIEditMenuInteraction(delegate: nil)

    private var metalRenderer: MetalTerminalRenderer?
    private let metalLayer = CAMetalLayer()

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

    /// True when the GPU Metal pipeline is active (and reports Metal 4 capability on device).
    var isMetalRenderingActive: Bool { metalRenderer != nil }
    var supportsMetal4: Bool { metalRenderer?.supportsMetal4 ?? false }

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
        configureMetalLayer()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    isolated deinit {
        NotificationCenter.default.removeObserver(self)
        blinkTask?.cancel()
    }

    private var currentScale: CGFloat {
        window?.windowScene?.screen.scale ?? traitCollection.displayScale.nonZero ?? 2.0
    }

    private func configureMetalLayer() {
        metalRenderer = MetalTerminalRenderer(
            regularFont: font,
            boldFont: boldFont,
            cellSize: cellSize,
            scale: currentScale
        )
        guard let metalRenderer else { return }
        metalLayer.device = metalRenderer.device
        metalLayer.pixelFormat = .bgra8Unorm
        metalLayer.framebufferOnly = false
        metalLayer.isOpaque = true
        metalLayer.contentsScale = currentScale
        metalLayer.frame = bounds
        layer.addSublayer(metalLayer)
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

        guard !snapshot.renderHeld else { return }

        if !wasAtBottom || viewportOffsetRows > 0 {
            scheduleRender()
        } else if snapshot.dirtyRows.isEmpty {
            if previousCursorRow != snapshot.cursorRow || previousCursorCol != snapshot.cursorCol {
                scheduleRender(in: [rowRect(previousCursorRow), rowRect(snapshot.cursorRow)])
            }
        } else {
            scheduleRender(in: snapshot.dirtyRows.map { rowRect($0) })
        }
    }

    func insertText(_ text: String) {
        let signpost = TerminalSignposts.begin("TerminalView.insertText")
        defer { TerminalSignposts.end("TerminalView.insertText", signpost) }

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
            guard let bytes = TerminalInputEncoder.bytes(
                for: press,
                optionAsMeta: optionAsMeta,
                kittyFlags: snapshot.kittyKeyboardFlags
            ) else { continue }
            inputSink?(bytes)
            handled = true
        }
        if !handled {
            super.pressesBegan(presses, with: event)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        metalLayer.frame = bounds
        metalLayer.contentsScale = currentScale
        CATransaction.commit()
        recalculateMetrics()
        reportResizeIfNeeded()
        scheduleRender()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        becomeFirstResponder()
        if window == nil {
            sendFocusIfNeeded(false)
            stopBlinking()
        } else {
            metalLayer.contentsScale = currentScale
            metalRenderer?.atlas.reconfigure(
                regularFont: font,
                boldFont: boldFont,
                cellSize: cellSize,
                scale: currentScale
            )
            sendFocusIfNeeded(true)
            startBlinking()
            scheduleRender()
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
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

    // MARK: - GPU Metal Rendering

    private func scheduleRender(in dirtyRects: [CGRect]? = nil) {
        if let frame = buildRenderFrame() {
            if window != nil {
                metalLayer.isHidden = false
                metalRenderer?.render(frame, to: metalLayer)
            }
        }
        if let dirtyRects, !dirtyRects.isEmpty {
            for rect in dirtyRects {
                setNeedsDisplay(rect)
            }
        } else {
            setNeedsDisplay()
        }
    }

    override func draw(_ rect: CGRect) {
        let signpost = TerminalSignposts.begin("TerminalView.draw")
        defer { TerminalSignposts.end("TerminalView.draw", signpost) }

        guard let context = UIGraphicsGetCurrentContext() else { return }
        context.setFillColor(theme.background.cgColor)
        context.fill(rect)

        guard let metalRenderer, let frame = buildRenderFrame(),
              let image = metalRenderer.renderOffscreen(frame) else {
            return
        }
        // `CGContext.draw(image, in:)` flips vertically in UIKit's top-left context.
        context.saveGState()
        context.translateBy(x: 0, y: bounds.height)
        context.scaleBy(x: 1, y: -1)
        context.draw(image, in: bounds)
        context.restoreGState()
    }

    private func buildRenderFrame() -> MetalTerminalRenderer.Frame? {
        guard let metalRenderer,
              bounds.width > 0, bounds.height > 0,
              !cachedVisibleCells.isEmpty else {
            return nil
        }

        let scale = currentScale
        metalRenderer.atlas.reconfigure(
            regularFont: font,
            boldFont: boldFont,
            cellSize: cellSize,
            scale: scale
        )

        var quads: [MetalTerminalRenderer.QuadInstance] = []
        var glyphs: [MetalTerminalRenderer.GlyphInstance] = []
        let selection = selectionRange()

        for row in 0..<snapshot.rows {
            let y = originY(row: row)
            let globalRow = globalRow(forVisibleRow: row)
            guard let rowCells = cachedCellsForGlobalRow(globalRow) else { continue }
            let rowStartIndex = rowCells.startIndex
            let selectedColumns = selectedColumns(globalRow: globalRow, in: selection)
            let isVisibleRow = globalRow >= cachedScrollbackRows

            // 1. Coalesced background runs.
            var col = 0
            while col < snapshot.cols {
                let cell = rowCells[rowStartIndex + col]
                let selected = selectedColumns?.contains(col) ?? false
                let extended = isVisibleRow ? cachedVisibleStyles[row * snapshot.cols + col] : nil
                let bgColor = resolvedBackgroundColor(cell: cell, style: extended, selected: selected)
                let startCol = col
                col += 1
                while col < snapshot.cols {
                    let nextCell = rowCells[rowStartIndex + col]
                    let nextSelected = selectedColumns?.contains(col) ?? false
                    let nextExtended = isVisibleRow ? cachedVisibleStyles[row * snapshot.cols + col] : nil
                    guard resolvedBackgroundColor(cell: nextCell, style: nextExtended, selected: nextSelected) == bgColor else {
                        break
                    }
                    col += 1
                }
                if let bgColor {
                    quads.append(
                        MetalTerminalRenderer.QuadInstance(
                            rect: SIMD4<Float>(
                                Float(originX(col: startCol)),
                                Float(y),
                                Float(CGFloat(col - startCol) * cellSize.width),
                                Float(cellSize.height)
                            ),
                            color: MetalTerminalRenderer.rgba(bgColor),
                            style: 0
                        )
                    )
                }
            }

            // 2. Glyphs and text decorations (underline / curly / strikethrough / overline).
            for col in 0..<snapshot.cols {
                let cell = rowCells[rowStartIndex + col]
                let visibleIndex = row * snapshot.cols + col
                let extended = isVisibleRow ? cachedVisibleStyles[visibleIndex] : nil
                let grapheme = isVisibleRow ? cachedVisibleGraphemes[visibleIndex] : nil
                let selected = selectedColumns?.contains(col) ?? false
                let fgColor = resolvedForegroundColor(cell: cell, style: extended, selected: selected)
                let fgRGBA = MetalTerminalRenderer.rgba(fgColor)
                let x = originX(col: col)

                if let grapheme, !grapheme.isEmpty {
                    let span = displaySpan(for: grapheme)
                    if let entry = metalRenderer.atlas.entry(
                        for: grapheme,
                        bold: extended?.bold ?? cell.bold,
                        italic: extended?.italic ?? false,
                        cellSpan: span
                    ) {
                        var flags: UInt32 = entry.isColor ? 1 : 0
                        if (extended?.faint ?? cell.flags.contains(.dim)) { flags |= 2 }
                        glyphs.append(
                            MetalTerminalRenderer.GlyphInstance(
                                rect: SIMD4<Float>(
                                    Float(x),
                                    Float(y),
                                    Float(entry.sizePoints.width),
                                    Float(entry.sizePoints.height)
                                ),
                                uvRect: entry.uvRect,
                                color: fgRGBA,
                                flags: flags
                            )
                        )
                    }
                } else if !cell.isBlank {
                    let text = String(cell.unicodeScalar)
                    let span = displaySpan(for: cell.unicodeScalar)
                    if let entry = metalRenderer.atlas.entry(
                        for: text,
                        bold: extended?.bold ?? cell.bold,
                        italic: extended?.italic ?? false,
                        cellSpan: span
                    ) {
                        var flags: UInt32 = entry.isColor ? 1 : 0
                        if (extended?.faint ?? cell.flags.contains(.dim)) { flags |= 2 }
                        glyphs.append(
                            MetalTerminalRenderer.GlyphInstance(
                                rect: SIMD4<Float>(
                                    Float(x),
                                    Float(y),
                                    Float(entry.sizePoints.width),
                                    Float(entry.sizePoints.height)
                                ),
                                uvRect: entry.uvRect,
                                color: fgRGBA,
                                flags: flags
                            )
                        )
                    }
                }

                if let extended {
                    appendDecorations(
                        for: extended,
                        defaultColor: fgRGBA,
                        x: x,
                        y: y,
                        into: &quads
                    )
                }
            }
        }

        // 3. Cursor block.
        if viewportOffsetRows == 0, !isDimmed {
            let cursorColor = theme.accent.withAlphaComponent(cursorOn ? 1 : 0.05)
            let rect = cursorRect
            quads.append(
                MetalTerminalRenderer.QuadInstance(
                    rect: SIMD4<Float>(Float(rect.minX), Float(rect.minY), Float(rect.width), Float(rect.height)),
                    color: MetalTerminalRenderer.rgba(cursorColor),
                    style: 0
                )
            )
        }

        return MetalTerminalRenderer.Frame(
            viewportSize: bounds.size,
            scale: scale,
            clearColor: MetalTerminalRenderer.rgba(theme.background),
            quads: quads,
            glyphs: glyphs,
            dimOverlayAlpha: isDimmed ? 0.55 : 0,
            dimOverlayColor: MetalTerminalRenderer.rgba(theme.background)
        )
    }

    private func resolvedBackgroundColor(
        cell: TerminalCell,
        style: TerminalCellStyle?,
        selected: Bool
    ) -> UIColor? {
        if selected { return theme.selection }
        let color = style?.background ?? cell.backgroundColor
        if color == .defaultBackground { return nil }
        return cachedColor(color)
    }

    private func resolvedForegroundColor(
        cell: TerminalCell,
        style: TerminalCellStyle?,
        selected: Bool
    ) -> UIColor {
        if selected { return theme.selectedForeground }
        if cell.unconfirmed { return theme.predict }
        let color = style?.foreground ?? cell.foregroundColor
        return cachedColor(color)
    }

    private func appendDecorations(
        for style: TerminalCellStyle,
        defaultColor: SIMD4<Float>,
        x: CGFloat,
        y: CGFloat,
        into quads: inout [MetalTerminalRenderer.QuadInstance]
    ) {
        let decorColor = style.underlineColor.map { MetalTerminalRenderer.rgba(cachedColor($0)) } ?? defaultColor
        let width = Float(cellSize.width)
        let fx = Float(x)
        let fy = Float(y)

        switch style.underline {
        case .none:
            break
        case .single:
            quads.append(.init(rect: SIMD4(fx, fy + Float(cellSize.height) - 2, width, 1), color: decorColor, style: 0))
        case .double:
            quads.append(.init(rect: SIMD4(fx, fy + Float(cellSize.height) - 3, width, 1), color: decorColor, style: 0))
            quads.append(.init(rect: SIMD4(fx, fy + Float(cellSize.height) - 1, width, 1), color: decorColor, style: 0))
        case .curly:
            quads.append(.init(rect: SIMD4(fx, fy + Float(cellSize.height) - 3.5, width, 3), color: decorColor, style: 3))
        case .dotted:
            quads.append(.init(rect: SIMD4(fx, fy + Float(cellSize.height) - 2, width, 1.5), color: decorColor, style: 4))
        case .dashed:
            quads.append(.init(rect: SIMD4(fx, fy + Float(cellSize.height) - 2, width, 1.5), color: decorColor, style: 5))
        }

        if style.strikethrough {
            quads.append(.init(rect: SIMD4(fx, fy + Float(cellSize.height * 0.5), width, 1), color: defaultColor, style: 0))
        }
        if style.overline {
            quads.append(.init(rect: SIMD4(fx, fy + 1, width, 1), color: defaultColor, style: 0))
        }
    }

    private func displaySpan(for scalar: UnicodeScalar) -> Int {
        switch scalar.value {
        case 0x1100...0x115F, 0x2E80...0xA4CF, 0xAC00...0xD7A3,
             0xF900...0xFAFF, 0xFE10...0xFE19, 0xFE30...0xFE6F,
             0xFF00...0xFF60, 0xFFE0...0xFFE6, 0x1F300...0x1FAFF:
            return 2
        default:
            return 1
        }
    }

    private func displaySpan(for grapheme: String) -> Int {
        guard let first = grapheme.unicodeScalars.first else { return 1 }
        return first.properties.isEmojiPresentation ? 2 : displaySpan(for: first)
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
    /// `.05` for the rest.
    private static let cursorWidth: CGFloat = 7
    private static let blinkPeriod: TimeInterval = 1.1
    private static let blinkOnFraction = 0.48

    private func startBlinking() {
        blinkTask?.cancel()
        cursorOn = true
        blinkTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let interval = Self.blinkPeriod * (self.cursorOn ? Self.blinkOnFraction : 1 - Self.blinkOnFraction)
                try? await Task.sleep(for: .seconds(interval))
                guard !Task.isCancelled else { return }
                self.cursorOn.toggle()
                self.scheduleRender(in: [self.cursorRect])
            }
        }
    }

    private func stopBlinking() {
        blinkTask?.cancel()
        blinkTask = nil
    }

    private func rowRect(_ row: Int) -> CGRect {
        CGRect(x: 0, y: originY(row: row), width: bounds.width, height: cellSize.height)
    }

    private func applyFont() {
        font = fontFace.font(size: fontSize, bold: false)
        boldFont = fontFace.font(size: fontSize, bold: true)
        colorCache.removeAll(keepingCapacity: true)
        recalculateMetrics()
        metalRenderer?.atlas.reconfigure(
            regularFont: font,
            boldFont: boldFont,
            cellSize: cellSize,
            scale: currentScale
        )
        reportResizeIfNeeded()
        scheduleRender()
    }

    /// The design's line height is 1.42 — 19.9pt at a 14pt font.
    static let lineHeightRatio: CGFloat = 1.42

    private func recalculateMetrics() {
        let sample = "M" as NSString
        let size = sample.size(withAttributes: [.font: font])
        cellSize = CGSize(width: ceil(size.width), height: ceil(font.pointSize * Self.lineHeightRatio))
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
            cachedVisibleStyles = snapshot.styles
            cachedVisibleGraphemes = snapshot.graphemes
            cachedVisibleRows = snapshot.rows
            cachedVisibleCols = snapshot.cols
            return
        }

        guard cacheMatchesSnapshot else {
            cachedVisibleCells = Array(repeating: TerminalCell(), count: expectedCells)
            cachedVisibleStyles = snapshot.styles
            cachedVisibleGraphemes = snapshot.graphemes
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
            for col in 0..<cachedVisibleCols {
                let idx = destinationStart + col
                cachedVisibleStyles[idx] = snapshot.styles[idx]
                cachedVisibleGraphemes[idx] = snapshot.graphemes[idx]
            }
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
        scheduleRender()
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
        scheduleRender(in: rows.map { rowRect($0) })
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

private extension CGFloat {
    var nonZero: CGFloat? { self > 0 ? self : nil }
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

private extension String {
    func trimmingTrailingSpaces() -> String {
        var result = self
        while result.last == " " {
            result.removeLast()
        }
        return result
    }
}
