import Foundation
import GhosttyVt

/// Native `libghostty-vt` 1.1.0 terminal state machine and incremental renderer bridge.
///
/// Owns the C handles (`GhosttyTerminal`, `GhosttyRenderState`, row and cell iterators)
/// and surfaces full VT/xterm, 24-bit TrueColor, grapheme clusters, synchronized output
/// (DEC mode 2026), Kitty keyboard flags, and OSC 133 semantic shell prompts.
final class GhosttyTerminal {
    private final class CallbackBox {
        var title: String?
        var pwd: String?
        var pendingClipboardWrite: String?
        var pendingPtyReplies: [[UInt8]] = []
        var renderHeld = false
        var hasSemanticMarkers = false
        var activeCommand: String?
        var lastCommand: SemanticCommandRecord?
        var commandOutputStarted = false
        weak var owner: GhosttyTerminal?
    }

    private let terminal: GhosttyTerminalHandle
    private let renderState: GhosttyRenderState
    private let rowIterator: GhosttyRenderStateRowIterator
    private let rowCells: GhosttyRenderStateRowCells
    private let callbacks = CallbackBox()

    private(set) var cols: Int
    private(set) var rows: Int
    private let maxScrollbackRows: Int
    private var previousRawScrollbackCount = 0
    private var lastCommandStartTotalRow: Int?

    init(cols: Int = 80, rows: Int = 24, maxScrollbackRows: Int = 5000) {
        let clampedCols = max(cols, 1)
        let clampedRows = max(rows, 1)
        self.cols = clampedCols
        self.rows = clampedRows
        self.maxScrollbackRows = max(0, maxScrollbackRows)

        var term: GhosttyTerminalHandle?
        precondition(
            ghostty_terminal_new(nil, &term, UInt16(clampedCols), UInt16(clampedRows)) == GHOSTTY_SUCCESS,
            "Failed to create GhosttyTerminal"
        )
        self.terminal = term!

        var state: GhosttyRenderState?
        precondition(
            ghostty_render_state_new(nil, &state) == GHOSTTY_SUCCESS,
            "Failed to create GhosttyRenderState"
        )
        self.renderState = state!

        var iter: GhosttyRenderStateRowIterator?
        precondition(
            ghostty_render_state_row_iterator_new(nil, &iter) == GHOSTTY_SUCCESS,
            "Failed to create GhosttyRenderStateRowIterator"
        )
        self.rowIterator = iter!

        var cells: GhosttyRenderStateRowCells?
        precondition(
            ghostty_render_state_row_cells_new(nil, &cells) == GHOSTTY_SUCCESS,
            "Failed to create GhosttyRenderStateRowCells"
        )
        self.rowCells = cells!

        callbacks.owner = self
        configureTerminal()
    }

    deinit {
        ghostty_render_state_row_cells_free(rowCells)
        ghostty_render_state_row_iterator_free(rowIterator)
        ghostty_render_state_free(renderState)
        ghostty_terminal_free(terminal)
    }

    private func configureTerminal() {
        var maxBytes = Int.max
        ghostty_terminal_set(terminal, GHOSTTY_TERMINAL_OPT_SCROLLBACK_MAX_BYTES, &maxBytes)
        var maxLines = maxScrollbackRows
        ghostty_terminal_set(terminal, GHOSTTY_TERMINAL_OPT_SCROLLBACK_MAX_LINES, &maxLines)

        let userdata = Unmanaged.passUnretained(callbacks).toOpaque()
        ghostty_terminal_set(terminal, GHOSTTY_TERMINAL_OPT_USERDATA, userdata)

        let titleCallback: GhosttyTerminalTitleChangedFn = { term, rawUserdata in
            guard let rawUserdata else { return }
            let box = Unmanaged<CallbackBox>.fromOpaque(rawUserdata).takeUnretainedValue()
            var value = GhosttyString(ptr: nil, len: 0)
            if ghostty_terminal_get(term, GHOSTTY_TERMINAL_DATA_TITLE, &value) == GHOSTTY_SUCCESS {
                box.title = GhosttyTerminal.decode(value)
            }
        }
        ghostty_terminal_set(terminal, GHOSTTY_TERMINAL_OPT_TITLE_CHANGED, unsafeBitCast(titleCallback, to: UnsafeRawPointer.self))

        let pwdCallback: GhosttyTerminalPwdChangedFn = { term, rawUserdata in
            guard let rawUserdata else { return }
            let box = Unmanaged<CallbackBox>.fromOpaque(rawUserdata).takeUnretainedValue()
            var value = GhosttyString(ptr: nil, len: 0)
            if ghostty_terminal_get(term, GHOSTTY_TERMINAL_DATA_PWD, &value) == GHOSTTY_SUCCESS {
                let decoded = GhosttyTerminal.decode(value)
                box.pwd = decoded.isEmpty ? nil : decoded
            }
        }
        ghostty_terminal_set(terminal, GHOSTTY_TERMINAL_OPT_PWD_CHANGED, unsafeBitCast(pwdCallback, to: UnsafeRawPointer.self))

        let clipboardCallback: GhosttyTerminalClipboardWriteFn = { _, rawUserdata, writePtr in
            guard let rawUserdata, let writePtr else { return }
            let box = Unmanaged<CallbackBox>.fromOpaque(rawUserdata).takeUnretainedValue()
            let request = writePtr.pointee
            if request.contents_len > 0, let contents = request.contents {
                let buffer = UnsafeBufferPointer(start: contents, count: request.contents_len)
                let plain = buffer.first { item in
                    GhosttyTerminal.decode(item.mime).hasPrefix("text/plain")
                } ?? buffer.first
                if let plain {
                    box.pendingClipboardWrite = GhosttyTerminal.decode(plain.data)
                }
            }
            var reply = GhosttyClipboardWriteReply(
                size: MemoryLayout<GhosttyClipboardWriteReply>.size,
                result: GHOSTTY_CLIPBOARD_WRITE_RESULT_SUCCESS,
                remember: false
            )
            request.reply?(writePtr, &reply)
        }
        ghostty_terminal_set(terminal, GHOSTTY_TERMINAL_OPT_CLIPBOARD_WRITE, unsafeBitCast(clipboardCallback, to: UnsafeRawPointer.self))

        let writePtyCallback: GhosttyTerminalWritePtyFn = { _, rawUserdata, data, len in
            guard let rawUserdata, let data, len > 0 else { return }
            let box = Unmanaged<CallbackBox>.fromOpaque(rawUserdata).takeUnretainedValue()
            box.pendingPtyReplies.append(Array(UnsafeBufferPointer(start: data, count: len)))
        }
        ghostty_terminal_set(terminal, GHOSTTY_TERMINAL_OPT_WRITE_PTY, unsafeBitCast(writePtyCallback, to: UnsafeRawPointer.self))

        let renderHoldCallback: GhosttyTerminalRenderHoldFn = { _, rawUserdata, held in
            guard let rawUserdata else { return }
            let box = Unmanaged<CallbackBox>.fromOpaque(rawUserdata).takeUnretainedValue()
            box.renderHeld = held
        }
        ghostty_terminal_set(terminal, GHOSTTY_TERMINAL_OPT_RENDER_HOLD, unsafeBitCast(renderHoldCallback, to: UnsafeRawPointer.self))

        let semanticCallback: GhosttyTerminalSemanticPromptFn = { _, rawUserdata, eventPtr in
            guard let rawUserdata, let eventPtr else { return }
            let box = Unmanaged<CallbackBox>.fromOpaque(rawUserdata).takeUnretainedValue()
            let event = eventPtr.pointee
            box.hasSemanticMarkers = true
            switch event.kind {
            case GHOSTTY_SEMANTIC_PROMPT_PROMPT_START, GHOSTTY_SEMANTIC_PROMPT_INPUT_START:
                box.commandOutputStarted = false
            case GHOSTTY_SEMANTIC_PROMPT_OUTPUT_START:
                let cmd = GhosttyTerminal.decode(event.command)
                box.activeCommand = cmd.isEmpty ? box.owner?.extractCurrentInputLine() : cmd
                box.commandOutputStarted = true
                box.owner?.markCommandOutputStart()
            case GHOSTTY_SEMANTIC_PROMPT_COMMAND_END:
                let exitCode: Int32? = event.has_exit_code ? event.exit_code : nil
                let errorText = GhosttyTerminal.decode(event.error)
                let capturedOutput = box.owner?.extractRecentCommandOutput() ?? ""
                let commandText = box.activeCommand ?? ""
                box.lastCommand = SemanticCommandRecord(
                    command: commandText,
                    output: capturedOutput,
                    exitCode: exitCode,
                    error: errorText.isEmpty ? nil : errorText
                )
                box.activeCommand = nil
                box.commandOutputStarted = false
            default:
                break
            }
        }
        ghostty_terminal_set(terminal, GHOSTTY_TERMINAL_OPT_SEMANTIC_PROMPT, unsafeBitCast(semanticCallback, to: UnsafeRawPointer.self))
        _ = ghostty_render_state_update(renderState, terminal)
        _ = ghostty_render_state_clean(renderState)
    }

    func feed(_ bytes: [UInt8]) {
        guard !bytes.isEmpty else { return }
        bytes.withUnsafeBufferPointer { buffer in
            guard let base = buffer.baseAddress else { return }
            ghostty_terminal_vt_write(terminal, base, buffer.count)
        }
    }

    func resize(cols: Int, rows: Int, cellWidthPx: UInt32 = 8, cellHeightPx: UInt32 = 17) {
        let clampedCols = max(cols, 1)
        let clampedRows = max(rows, 1)
        guard clampedCols != self.cols || clampedRows != self.rows else { return }
        if ghostty_terminal_resize(
            terminal,
            UInt16(clampedCols),
            UInt16(clampedRows),
            cellWidthPx,
            cellHeightPx
        ) == GHOSTTY_SUCCESS {
            self.cols = clampedCols
            self.rows = clampedRows
        }
    }

    func takeDirtySnapshot(
        cellMode: CellSnapshotMode = .full,
        scrollbackMode: ScrollbackSnapshotMode = .full
    ) -> TerminalSnapshot {
        _ = ghostty_render_state_update(renderState, terminal)

        var stateCols: UInt16 = UInt16(cols)
        var stateRows: UInt16 = UInt16(rows)
        _ = ghostty_render_state_get(renderState, GHOSTTY_RENDER_STATE_DATA_COLS, &stateCols)
        _ = ghostty_render_state_get(renderState, GHOSTTY_RENDER_STATE_DATA_ROWS, &stateRows)
        let gridCols = max(Int(stateCols), 1)
        let gridRows = max(Int(stateRows), 1)
        self.cols = gridCols
        self.rows = gridRows

        var dirtyKind = GHOSTTY_RENDER_STATE_DIRTY_FULL
        _ = ghostty_render_state_get(renderState, GHOSTTY_RENDER_STATE_DATA_DIRTY, &dirtyKind)

        var dirtyRows = IndexSet()
        if dirtyKind == GHOSTTY_RENDER_STATE_DIRTY_FULL {
            dirtyRows.insert(integersIn: 0..<gridRows)
        }

        var cells: [TerminalCell] = []
        var styles: [Int: TerminalCellStyle] = [:]
        var graphemes: [Int: String] = [:]

        var iteratorHandle = rowIterator
        _ = ghostty_render_state_get(renderState, GHOSTTY_RENDER_STATE_DATA_ROW_ITERATOR, &iteratorHandle)

        if cellMode == .full || dirtyKind == GHOSTTY_RENDER_STATE_DIRTY_FULL {
            cells.reserveCapacity(gridCols * gridRows)
            var rowIndex = 0
            while ghostty_render_state_row_iterator_next(rowIterator) && rowIndex < gridRows {
                if dirtyKind == GHOSTTY_RENDER_STATE_DIRTY_PARTIAL {
                    var rowDirty = false
                    _ = ghostty_render_state_row_get(rowIterator, GHOSTTY_RENDER_STATE_ROW_DATA_DIRTY, &rowDirty)
                    if rowDirty {
                        dirtyRows.insert(rowIndex)
                    }
                }
                readRowCells(
                    rowIndex: rowIndex,
                    cols: gridCols,
                    into: &cells,
                    styles: &styles,
                    graphemes: &graphemes
                )
                rowIndex += 1
            }
            while cells.count < gridCols * gridRows {
                cells.append(TerminalCell())
            }
        } else if dirtyKind == GHOSTTY_RENDER_STATE_DIRTY_PARTIAL {
            var y: UInt16 = 0
            while ghostty_render_state_row_iterator_next_dirty(rowIterator, &y) {
                let rowIndex = Int(y)
                guard rowIndex >= 0, rowIndex < gridRows else { continue }
                dirtyRows.insert(rowIndex)
                readRowCells(
                    rowIndex: rowIndex,
                    cols: gridCols,
                    into: &cells,
                    styles: &styles,
                    graphemes: &graphemes
                )
            }
        }

        _ = ghostty_render_state_clean(renderState)

        var cursorX: UInt16 = 0
        var cursorY: UInt16 = 0
        _ = ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_CURSOR_X, &cursorX)
        _ = ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_CURSOR_Y, &cursorY)

        var activeScreen = GHOSTTY_TERMINAL_SCREEN_PRIMARY
        _ = ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_ACTIVE_SCREEN, &activeScreen)
        let usesAlternateScreen = activeScreen == GHOSTTY_TERMINAL_SCREEN_ALTERNATE

        let bracketedPaste = readMode(value: 2004, ansi: false)
        let focusReporting = readMode(value: 1004, ansi: false)
        let sgrMouse = readMode(value: 1006, ansi: false)
        let mouseMode: MouseTrackingMode
        if readMode(value: 1003, ansi: false) {
            mouseMode = .any
        } else if readMode(value: 1002, ansi: false) {
            mouseMode = .drag
        } else if readMode(value: 1000, ansi: false) {
            mouseMode = .normal
        } else {
            mouseMode = .off
        }

        var kittyFlags: GhosttyKittyKeyFlags = 0
        _ = ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_KITTY_KEYBOARD_FLAGS, &kittyFlags)

        var cursorAtPrompt = false
        _ = ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_CURSOR_AT_PROMPT, &cursorAtPrompt)

        let clipboardWrite = callbacks.pendingClipboardWrite
        callbacks.pendingClipboardWrite = nil
        let ptyReplies = callbacks.pendingPtyReplies
        callbacks.pendingPtyReplies.removeAll(keepingCapacity: true)

        let (scrollbackCells, scrollbackRows, scrollbackDropped, effectiveScrollbackMode) =
            readScrollback(cols: gridCols, usesAlternateScreen: usesAlternateScreen, requestedMode: scrollbackMode)

        let semanticPrompt = SemanticPromptState(
            hasMarkers: callbacks.hasSemanticMarkers,
            isAtPrompt: cursorAtPrompt,
            pwd: callbacks.pwd,
            activeCommand: callbacks.activeCommand,
            lastCommand: callbacks.lastCommand
        )

        return TerminalSnapshot(
            cols: gridCols,
            rows: gridRows,
            cells: cells,
            dirtyRows: dirtyRows,
            cursorRow: min(Int(cursorY), max(gridRows - 1, 0)),
            cursorCol: min(Int(cursorX), max(gridCols - 1, 0)),
            cellMode: cellMode,
            scrollbackCells: scrollbackCells,
            scrollbackRows: scrollbackRows,
            scrollbackDroppedRows: scrollbackDropped,
            scrollbackMode: effectiveScrollbackMode,
            usesAlternateScreen: usesAlternateScreen,
            bracketedPasteEnabled: bracketedPaste,
            focusReportingEnabled: focusReporting,
            mouseTrackingMode: mouseMode,
            sgrMouseEnabled: sgrMouse,
            clipboardWrite: clipboardWrite,
            title: callbacks.title,
            styles: styles,
            graphemes: graphemes,
            kittyKeyboardFlags: kittyFlags,
            semanticPrompt: semanticPrompt,
            ptyReplies: ptyReplies,
            renderHeld: callbacks.renderHeld
        )
    }

    /// Last `rows` non-blank lines of the active screen for session cards and grid previews.
    func tailRuns(rows count: Int) -> [PreviewLine] {
        guard count > 0 else { return [] }
        var lines: [PreviewLine] = []
        for row in stride(from: rows - 1, through: 0, by: -1) {
            let runs = previewRuns(forActiveRow: row)
            guard !runs.isEmpty else { continue }
            lines.append(PreviewLine(runs: runs))
            if lines.count == count { break }
        }
        return lines.reversed()
    }

    // MARK: - Private extraction helpers

    private func readRowCells(
        rowIndex: Int,
        cols: Int,
        into outCells: inout [TerminalCell],
        styles: inout [Int: TerminalCellStyle],
        graphemes: inout [Int: String]
    ) {
        var cellsHandle = rowCells
        guard ghostty_render_state_row_get(rowIterator, GHOSTTY_RENDER_STATE_ROW_DATA_CELLS, &cellsHandle) == GHOSTTY_SUCCESS else {
            outCells.append(contentsOf: repeatElement(TerminalCell(), count: cols))
            return
        }

        var col = 0
        while ghostty_render_state_row_cells_next(rowCells) && col < cols {
            var rawCell: GhosttyCell = 0
            _ = ghostty_render_state_row_cells_get(rowCells, GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_RAW, &rawCell)

            var wide = GHOSTTY_CELL_WIDE_NARROW
            _ = ghostty_cell_get(rawCell, GHOSTTY_CELL_DATA_WIDE, &wide)

            var contentTag = GHOSTTY_CELL_CONTENT_CODEPOINT
            _ = ghostty_cell_get(rawCell, GHOSTTY_CELL_DATA_CONTENT_TAG, &contentTag)

            var codepoint: UInt32 = 0
            if contentTag == GHOSTTY_CELL_CONTENT_CODEPOINT || contentTag == GHOSTTY_CELL_CONTENT_CODEPOINT_GRAPHEME {
                _ = ghostty_cell_get(rawCell, GHOSTTY_CELL_DATA_CODEPOINT, &codepoint)
            }

            var cell = TerminalCell()
            if wide == GHOSTTY_CELL_WIDE_SPACER_TAIL || wide == GHOSTTY_CELL_WIDE_SPACER_HEAD || codepoint == 0 {
                cell.scalar = 0x20
            } else {
                cell.scalar = codepoint
            }

            if contentTag == GHOSTTY_CELL_CONTENT_CODEPOINT_GRAPHEME {
                if let text = readGraphemeUTF8(rowCells), !text.isEmpty {
                    graphemes[rowIndex * cols + col] = text
                }
            }

            var hasStyling = false
            _ = ghostty_render_state_row_cells_get(rowCells, GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_HAS_STYLING, &hasStyling)

            let hasDirectBg = contentTag == GHOSTTY_CELL_CONTENT_BG_COLOR_PALETTE || contentTag == GHOSTTY_CELL_CONTENT_BG_COLOR_RGB
            if hasStyling || hasDirectBg {
                var style = GhosttyStyle()
                ghostty_style_default(&style)
                _ = ghostty_render_state_row_cells_get(rowCells, GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_STYLE, &style)

                let mappedStyle = mapStyle(style, rawCell: rawCell, contentTag: contentTag)
                cell.bold = mappedStyle.bold
                if mappedStyle.faint {
                    cell.flags.insert(.dim)
                }
                if case .ansi(let fgIndex) = mappedStyle.foreground {
                    cell.foregroundColor = .ansi(fgIndex)
                }
                if case .ansi(let bgIndex) = mappedStyle.background {
                    cell.backgroundColor = .ansi(bgIndex)
                }

                if needsExtendedStyle(mappedStyle) {
                    styles[rowIndex * cols + col] = mappedStyle
                }
            }

            outCells.append(cell)
            col += 1
        }
        while col < cols {
            outCells.append(TerminalCell())
            col += 1
        }
    }

    private func readGraphemeUTF8(_ cells: GhosttyRenderStateRowCells) -> String? {
        var stack = [UInt8](repeating: 0, count: 256)
        var requiredLen = 0
        let status: GhosttyResult = stack.withUnsafeMutableBufferPointer { buf in
            var ghosttyBuf = GhosttyBuffer(ptr: buf.baseAddress, cap: buf.count, len: 0)
            let result = ghostty_render_state_row_cells_get(
                cells,
                GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_GRAPHEMES_UTF8,
                &ghosttyBuf
            )
            requiredLen = ghosttyBuf.len
            return result
        }
        guard status == GHOSTTY_SUCCESS, requiredLen > 0 else { return nil }
        return String(decoding: stack.prefix(requiredLen), as: UTF8.self)
    }

    private func mapStyle(
        _ style: GhosttyStyle,
        rawCell: GhosttyCell,
        contentTag: GhosttyCellContentTag
    ) -> TerminalCellStyle {
        var fg = mapColor(style.fg_color, isBackground: false)
        var bg = mapColor(style.bg_color, isBackground: true)

        if contentTag == GHOSTTY_CELL_CONTENT_BG_COLOR_PALETTE {
            var paletteIndex: GhosttyColorPaletteIndex = 0
            if ghostty_cell_get(rawCell, GHOSTTY_CELL_DATA_COLOR_PALETTE, &paletteIndex) == GHOSTTY_SUCCESS {
                bg = .ansi(Int(paletteIndex))
            }
        } else if contentTag == GHOSTTY_CELL_CONTENT_BG_COLOR_RGB {
            var rgb = GhosttyColorRgb(r: 0, g: 0, b: 0)
            if ghostty_cell_get(rawCell, GHOSTTY_CELL_DATA_COLOR_RGB, &rgb) == GHOSTTY_SUCCESS {
                bg = .rgb(rgb.r, rgb.g, rgb.b)
            }
        }

        let underlineRaw = UInt8((style.flags & (0x7 << 8)) >> 8)
        let underline = TerminalUnderlineStyle(rawValue: underlineRaw) ?? .none
        let underlineColor: TerminalColor? = style.underline_color.tag == UInt8(GHOSTTY_STYLE_COLOR_NONE.rawValue)
            ? nil
            : mapColor(style.underline_color, isBackground: false)

        let inverse = (style.flags & (1 << 4)) != 0
        if inverse {
            let resolvedFg: TerminalColor = (fg == .defaultForeground) ? .defaultForeground : fg
            let resolvedBg: TerminalColor = (bg == .defaultBackground) ? .defaultBackground : bg
            fg = resolvedBg == .defaultBackground ? .defaultBackground : resolvedBg
            bg = resolvedFg == .defaultForeground ? .defaultForeground : resolvedFg
        }

        return TerminalCellStyle(
            foreground: fg,
            background: bg,
            underlineColor: underlineColor,
            bold: (style.flags & (1 << 0)) != 0,
            italic: (style.flags & (1 << 1)) != 0,
            faint: (style.flags & (1 << 2)) != 0,
            inverse: inverse,
            strikethrough: (style.flags & (1 << 6)) != 0,
            overline: (style.flags & (1 << 7)) != 0,
            underline: underline
        )
    }

    private func mapColor(_ color: GhosttyStyleColor, isBackground: Bool) -> TerminalColor {
        switch color.tag {
        case UInt8(GHOSTTY_STYLE_COLOR_PALETTE.rawValue):
            return .ansi(Int(color.value.palette))
        case UInt8(GHOSTTY_STYLE_COLOR_RGB.rawValue):
            let rgb = color.value.rgb
            return .rgb(rgb.r, rgb.g, rgb.b)
        default:
            return isBackground ? .defaultBackground : .defaultForeground
        }
    }

    private func needsExtendedStyle(_ style: TerminalCellStyle) -> Bool {
        if case .rgb = style.foreground { return true }
        if case .rgb = style.background { return true }
        if style.italic || style.inverse || style.strikethrough || style.overline || style.underline != .none || style.underlineColor != nil || style.faint {
            return true
        }
        return false
    }

    private func readScrollback(
        cols: Int,
        usesAlternateScreen: Bool,
        requestedMode: ScrollbackSnapshotMode
    ) -> ([TerminalCell], Int, Int, ScrollbackSnapshotMode) {
        guard !usesAlternateScreen, maxScrollbackRows > 0 else {
            previousRawScrollbackCount = 0
            return ([], 0, 0, requestedMode)
        }

        var rawScrollbackRows: Int = 0
        _ = ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_SCROLLBACK_ROWS, &rawScrollbackRows)
        let boundedRows = min(rawScrollbackRows, maxScrollbackRows)
        guard boundedRows > 0 else {
            previousRawScrollbackCount = 0
            return ([], 0, 0, requestedMode)
        }

        let startHistoryRow = rawScrollbackRows - boundedRows
        if requestedMode == .full {
            let cells = extractHistoryRows(from: startHistoryRow, count: boundedRows, cols: cols)
            previousRawScrollbackCount = rawScrollbackRows
            return (cells, boundedRows, 0, .full)
        }

        if rawScrollbackRows < previousRawScrollbackCount {
            let cells = extractHistoryRows(from: startHistoryRow, count: boundedRows, cols: cols)
            previousRawScrollbackCount = rawScrollbackRows
            return (cells, boundedRows, 0, .delta)
        }

        let added = min(rawScrollbackRows - previousRawScrollbackCount, boundedRows)
        let prevBounded = min(previousRawScrollbackCount, maxScrollbackRows)
        let dropped = max(0, (prevBounded + added) - boundedRows)
        previousRawScrollbackCount = rawScrollbackRows
        guard added > 0 else {
            return ([], boundedRows, 0, .delta)
        }
        let deltaStart = rawScrollbackRows - added
        let cells = extractHistoryRows(from: deltaStart, count: added, cols: cols)
        return (cells, boundedRows, dropped, .delta)
    }

    private func extractHistoryRows(from startRow: Int, count: Int, cols: Int) -> [TerminalCell] {
        var result: [TerminalCell] = []
        result.reserveCapacity(count * cols)
        for rowOffset in 0..<count {
            let historyY = UInt32(startRow + rowOffset)
            for col in 0..<cols {
                let point = GhosttyPoint(
                    tag: GHOSTTY_POINT_TAG_HISTORY,
                    value: GhosttyPointValue(coordinate: GhosttyPointCoordinate(x: UInt16(col), y: historyY))
                )
                var ref = GhosttyGridRef(node: nil, x: 0, y: 0)
                guard ghostty_terminal_grid_ref(terminal, point, &ref) == GHOSTTY_SUCCESS else {
                    result.append(TerminalCell())
                    continue
                }
                result.append(cellFromGridRef(&ref))
            }
        }
        return result
    }

    private func cellFromGridRef(_ ref: inout GhosttyGridRef) -> TerminalCell {
        var rawCell: GhosttyCell = 0
        guard ghostty_grid_ref_cell(&ref, &rawCell) == GHOSTTY_SUCCESS else { return TerminalCell() }

        var codepoint: UInt32 = 0
        _ = ghostty_cell_get(rawCell, GHOSTTY_CELL_DATA_CODEPOINT, &codepoint)
        var wide = GHOSTTY_CELL_WIDE_NARROW
        _ = ghostty_cell_get(rawCell, GHOSTTY_CELL_DATA_WIDE, &wide)

        var cell = TerminalCell()
        if codepoint != 0 && wide != GHOSTTY_CELL_WIDE_SPACER_TAIL && wide != GHOSTTY_CELL_WIDE_SPACER_HEAD {
            cell.scalar = codepoint
        }

        var hasStyling = false
        _ = ghostty_cell_get(rawCell, GHOSTTY_CELL_DATA_HAS_STYLING, &hasStyling)
        if hasStyling {
            var style = GhosttyStyle()
            ghostty_style_default(&style)
            if ghostty_grid_ref_style(&ref, &style) == GHOSTTY_SUCCESS {
                cell.bold = (style.flags & (1 << 0)) != 0
                if style.fg_color.tag == UInt8(GHOSTTY_STYLE_COLOR_PALETTE.rawValue) {
                    cell.foregroundColor = .ansi(Int(style.fg_color.value.palette))
                }
                if style.bg_color.tag == UInt8(GHOSTTY_STYLE_COLOR_PALETTE.rawValue) {
                    cell.backgroundColor = .ansi(Int(style.bg_color.value.palette))
                }
            }
        }
        return cell
    }

    private func previewRuns(forActiveRow row: Int) -> [PreviewRun] {
        var cells: [TerminalCell] = []
        cells.reserveCapacity(cols)
        for col in 0..<cols {
            let point = GhosttyPoint(
                tag: GHOSTTY_POINT_TAG_ACTIVE,
                value: GhosttyPointValue(coordinate: GhosttyPointCoordinate(x: UInt16(col), y: UInt32(row)))
            )
            var ref = GhosttyGridRef(node: nil, x: 0, y: 0)
            if ghostty_terminal_grid_ref(terminal, point, &ref) == GHOSTTY_SUCCESS {
                cells.append(cellFromGridRef(&ref))
            } else {
                cells.append(TerminalCell())
            }
        }

        guard let lastVisible = cells.lastIndex(where: { !$0.isBlank }) else { return [] }
        var runs: [PreviewRun] = []
        var col = 0
        while col <= lastVisible {
            let color = cells[col].foregroundColor
            var text = ""
            while col <= lastVisible && cells[col].foregroundColor == color {
                text.unicodeScalars.append(cells[col].unicodeScalar)
                col += 1
            }
            runs.append(PreviewRun(text: text, color: color))
        }
        return runs
    }

    private func markCommandOutputStart() {
        var totalRows: Int = 0
        _ = ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_TOTAL_ROWS, &totalRows)
        var cursorY: UInt16 = 0
        _ = ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_CURSOR_Y, &cursorY)
        let scrollbackRows = max(0, totalRows - rows)
        lastCommandStartTotalRow = scrollbackRows + Int(cursorY)
    }

    private func extractCurrentInputLine() -> String {
        var cursorY: UInt16 = 0
        _ = ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_CURSOR_Y, &cursorY)
        return plainText(forActiveRow: Int(cursorY)).trimmingCharacters(in: .whitespaces)
    }

    private func extractRecentCommandOutput() -> String {
        var totalRows: Int = 0
        _ = ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_TOTAL_ROWS, &totalRows)
        var cursorY: UInt16 = 0
        _ = ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_CURSOR_Y, &cursorY)
        let scrollbackRows = max(0, totalRows - rows)
        let endRow = scrollbackRows + Int(cursorY)
        let startRow = max(0, min(lastCommandStartTotalRow ?? max(0, endRow - 16), endRow))
        let clampedStart = max(startRow, endRow - 40)

        var collected: [String] = []
        for screenRow in clampedStart...endRow {
            let text = plainText(forScreenRow: screenRow).trimmingCharacters(in: .whitespaces)
            if !text.isEmpty {
                collected.append(text)
            }
        }
        return collected.joined(separator: "\n")
    }

    private func plainText(forActiveRow row: Int) -> String {
        var out = ""
        for col in 0..<cols {
            let point = GhosttyPoint(
                tag: GHOSTTY_POINT_TAG_ACTIVE,
                value: GhosttyPointValue(coordinate: GhosttyPointCoordinate(x: UInt16(col), y: UInt32(row)))
            )
            var ref = GhosttyGridRef(node: nil, x: 0, y: 0)
            if ghostty_terminal_grid_ref(terminal, point, &ref) == GHOSTTY_SUCCESS {
                out.unicodeScalars.append(cellFromGridRef(&ref).unicodeScalar)
            }
        }
        return out
    }

    private func plainText(forScreenRow row: Int) -> String {
        var out = ""
        for col in 0..<cols {
            let point = GhosttyPoint(
                tag: GHOSTTY_POINT_TAG_SCREEN,
                value: GhosttyPointValue(coordinate: GhosttyPointCoordinate(x: UInt16(col), y: UInt32(row)))
            )
            var ref = GhosttyGridRef(node: nil, x: 0, y: 0)
            if ghostty_terminal_grid_ref(terminal, point, &ref) == GHOSTTY_SUCCESS {
                out.unicodeScalars.append(cellFromGridRef(&ref).unicodeScalar)
            }
        }
        return out
    }

    private func readMode(value: UInt16, ansi: Bool) -> Bool {
        var config = GhosttyTerminalModeConfig(mode: ghostty_mode_new(value, ansi), value: false)
        guard ghostty_terminal_get(terminal, GHOSTTY_TERMINAL_DATA_MODE, &config) == GHOSTTY_SUCCESS else {
            return false
        }
        return config.value
    }

    private static func decode(_ string: GhosttyString) -> String {
        guard let ptr = string.ptr, string.len > 0 else { return "" }
        return String(decoding: UnsafeBufferPointer(start: ptr, count: string.len), as: UTF8.self)
    }

    /// Encodes a hardware key event using `libghostty-vt`'s Kitty keyboard protocol encoder.
    static func encodeKittyKey(
        key: GhosttyKey,
        mods: GhosttyMods,
        utf8: String? = nil,
        unshiftedCodepoint: UInt32 = 0,
        kittyFlags: GhosttyKittyKeyFlags = GhosttyKittyKeyFlags(GHOSTTY_KITTY_KEY_DISAMBIGUATE),
        optionAsAlt: Bool = true
    ) -> [UInt8]? {
        var encoder: GhosttyKeyEncoder?
        guard ghostty_key_encoder_new(nil, &encoder) == GHOSTTY_SUCCESS, let encoder else { return nil }
        defer { ghostty_key_encoder_free(encoder) }

        var flags = kittyFlags
        ghostty_key_encoder_set(encoder, GHOSTTY_KEY_ENCODER_OPT_KITTY_FLAGS, &flags)
        var optAlt = optionAsAlt ? GHOSTTY_OPTION_AS_ALT_TRUE : GHOSTTY_OPTION_AS_ALT_FALSE
        ghostty_key_encoder_set(encoder, GHOSTTY_KEY_ENCODER_OPT_MACOS_OPTION_AS_ALT, &optAlt)

        var event: GhosttyKeyEvent?
        guard ghostty_key_event_new(nil, &event) == GHOSTTY_SUCCESS, let event else { return nil }
        defer { ghostty_key_event_free(event) }

        ghostty_key_event_set_action(event, GHOSTTY_KEY_ACTION_PRESS)
        ghostty_key_event_set_key(event, key)
        ghostty_key_event_set_mods(event, mods)
        if unshiftedCodepoint != 0 {
            ghostty_key_event_set_unshifted_codepoint(event, unshiftedCodepoint)
        }

        let encodeWithBuffer: () -> [UInt8]? = {
            var output = [UInt8](repeating: 0, count: 64)
            var written = 0
            let status = output.withUnsafeMutableBufferPointer { buf in
                ghostty_key_encoder_encode(encoder, event, buf.baseAddress, buf.count, &written)
            }
            guard status == GHOSTTY_SUCCESS, written > 0 else { return nil }
            return Array(output.prefix(written))
        }

        if let utf8, !utf8.isEmpty {
            let bytes = Array(utf8.utf8)
            return bytes.withUnsafeBufferPointer { ptr in
                ghostty_key_event_set_utf8(event, GhosttyString(ptr: ptr.baseAddress, len: ptr.count))
                return encodeWithBuffer()
            }
        }
        return encodeWithBuffer()
    }
}

private typealias GhosttyTerminalHandle = GhosttyVt.GhosttyTerminal
