import Foundation

/// Bytes from the host in, buffer operations out. The states follow the DEC
/// parser every xterm-compatible terminal is built on, so a sequence the parser
/// does not act on is still consumed whole: what a terminal must never do is
/// print the body of a sequence it did not understand.
final class VTParser {
    private enum State {
        case ground
        case escape
        case escapeIntermediate
        case csi
        /// A malformed CSI: read to its final byte and dropped.
        case csiIgnore
        case osc
        case oscEscape
        /// DCS, SOS, PM and APC: strings this terminal swallows unread.
        case string
        case stringEscape
    }

    private var state = State.ground
    private var utf8CodePoint: UInt32 = 0
    private var utf8Remaining = 0
    private var utf8MinValue: UInt32 = 0

    /// `?`, `>`, `<` or `=` before the parameters, or zero.
    private var csiPrefix: UInt8 = 0
    /// The last intermediate byte (0x20...0x2f) of a CSI or escape, or zero.
    private var intermediate: UInt8 = 0
    private var csiParams: [Int] = []
    /// Bit `i` set when parameter `i` followed a colon, which makes it a
    /// sub-parameter of the one before (`38:5:196`, `4:3`). A mask rather than a
    /// second array: there are at most `maxParams` parameters, and this is the
    /// parser's hot path.
    private var csiSubParamMask: UInt32 = 0
    private var csiCurrentParam = 0
    private var csiHasCurrentParam = false
    private var csiCurrentIsSub = false
    private var csiLastByteWasSeparator = false
    private var oscBytes: [UInt8] = []
    private let maxOSCBytes = 1 << 20
    /// A parameter is clamped rather than allowed to overflow: the host chooses
    /// these numbers, and an overflow traps.
    private let maxParamValue = 65_535
    private let maxParams = 32

    func parse(_ bytes: [UInt8], into buffer: TerminalBuffer) {
        bytes.withUnsafeBufferPointer { input in
            parse(input, into: buffer)
        }
    }

    func parse(_ input: UnsafeBufferPointer<UInt8>, into buffer: TerminalBuffer) {
        let count = input.count
        var index = 0
        while index < count {
            let byte = input[index]
            // Printable ASCII in the ground state is most of any stream; the
            // whole run goes to the buffer in one call.
            if state == .ground, utf8Remaining == 0, byte >= 0x20, byte < 0x7f {
                var end = index + 1
                while end < count {
                    let next = input[end]
                    guard next >= 0x20, next < 0x7f else { break }
                    end += 1
                }
                buffer.printASCII(UnsafeBufferPointer(rebasing: input[index..<end]))
                index = end
                continue
            }
            // A whole, valid UTF-8 sequence decoded in place. Anything short or
            // malformed falls through to the byte-at-a-time decoder, which owns
            // the replacement-character rules.
            if state == .ground, utf8Remaining == 0, byte >= 0xc2, byte <= 0xf4 {
                let trailing = byte < 0xe0 ? 1 : (byte < 0xf0 ? 2 : 3)
                if index + trailing < count, let scalar = Self.decode(input, at: index, lead: byte, trailing: trailing) {
                    buffer.print(scalar)
                    index += trailing + 1
                    continue
                }
            }
            index += 1
            switch state {
            case .ground:
                consumeGround(byte, buffer)
            case .escape:
                consumeEscape(byte, buffer)
            case .escapeIntermediate:
                consumeEscapeIntermediate(byte, buffer)
            case .csi:
                consumeCSI(byte, buffer)
            case .csiIgnore:
                consumeCSIIgnore(byte, buffer)
            case .osc:
                consumeOSC(byte, buffer)
            case .oscEscape:
                consumeOSCEscape(byte, buffer)
            case .string:
                consumeString(byte, buffer)
            case .stringEscape:
                consumeStringEscape(byte, buffer)
            }
        }
    }

    @inline(__always)
    private static func decode(_ input: UnsafeBufferPointer<UInt8>, at index: Int, lead: UInt8, trailing: Int) -> UnicodeScalar? {
        var value: UInt32
        let minimum: UInt32
        switch trailing {
        case 1:
            value = UInt32(lead & 0x1f)
            minimum = 0x80
        case 2:
            value = UInt32(lead & 0x0f)
            minimum = 0x800
        default:
            value = UInt32(lead & 0x07)
            minimum = 0x10000
        }
        for offset in 1...trailing {
            let next = input[index + offset]
            guard next & 0xc0 == 0x80 else { return nil }
            value = (value << 6) | UInt32(next & 0x3f)
        }
        guard value >= minimum, value <= 0x10ffff, !(0xd800...0xdfff).contains(value) else { return nil }
        return UnicodeScalar(value)
    }

    // MARK: Ground

    private func consumeGround(_ byte: UInt8, _ buffer: TerminalBuffer) {
        switch byte {
        case 0x1b:
            emitPendingReplacementIfNeeded(buffer)
            resetUTF8()
            enterEscape()
        case 0x00...0x1f:
            emitPendingReplacementIfNeeded(buffer)
            resetUTF8()
            execute(byte, buffer)
        case 0x20...0x7e:
            emitPendingReplacementIfNeeded(buffer)
            resetUTF8()
            buffer.print(UnicodeScalar(byte))
        case 0x7f:
            emitPendingReplacementIfNeeded(buffer)
            resetUTF8()
        default:
            consumeUTF8(byte, buffer)
        }
    }

    /// The C0 controls. They act wherever they appear — in the middle of an
    /// escape sequence too — which is how a program's cursor motion survives
    /// being interleaved with its other output.
    private func execute(_ byte: UInt8, _ buffer: TerminalBuffer) {
        switch byte {
        case 0x08:
            buffer.backspace()
        case 0x09:
            buffer.tab()
        case 0x0a, 0x0b, 0x0c:
            // VT and FF are line feeds; a terminal does not print them.
            buffer.lineFeed()
        case 0x0d:
            buffer.carriageReturn()
        case 0x0e:
            buffer.shiftOut()
        case 0x0f:
            buffer.shiftIn()
        default:
            // BEL, NUL and the rest: nothing to draw. A bell printed as a glyph
            // put junk on the line every time a completion failed.
            break
        }
    }

    private func consumeUTF8(_ byte: UInt8, _ buffer: TerminalBuffer) {
        if utf8Remaining == 0 {
            switch byte {
            case 0xc2...0xdf:
                utf8CodePoint = UInt32(byte & 0x1f)
                utf8Remaining = 1
                utf8MinValue = 0x80
            case 0xe0...0xef:
                utf8CodePoint = UInt32(byte & 0x0f)
                utf8Remaining = 2
                utf8MinValue = 0x800
            case 0xf0...0xf4:
                utf8CodePoint = UInt32(byte & 0x07)
                utf8Remaining = 3
                utf8MinValue = 0x10000
            default:
                emitReplacement(buffer)
            }
            return
        }

        guard (0x80...0xbf).contains(byte) else {
            resetUTF8()
            emitReplacement(buffer)
            consumeGround(byte, buffer)
            return
        }

        utf8CodePoint = (utf8CodePoint << 6) | UInt32(byte & 0x3f)
        utf8Remaining -= 1

        guard utf8Remaining == 0 else { return }
        let scalarValue = utf8CodePoint
        let isSurrogate = (0xd800...0xdfff).contains(scalarValue)
        if scalarValue >= utf8MinValue,
           scalarValue <= 0x10ffff,
           !isSurrogate,
           let scalar = UnicodeScalar(scalarValue) {
            buffer.print(scalar)
        } else {
            emitReplacement(buffer)
        }
        resetUTF8()
    }

    private func resetUTF8() {
        utf8CodePoint = 0
        utf8Remaining = 0
        utf8MinValue = 0
    }

    private func emitReplacement(_ buffer: TerminalBuffer) {
        buffer.print(UnicodeScalar(0xfffd)!)
    }

    private func emitPendingReplacementIfNeeded(_ buffer: TerminalBuffer) {
        if utf8Remaining > 0 {
            emitReplacement(buffer)
        }
    }

    // MARK: Escape

    private func enterEscape() {
        intermediate = 0
        state = .escape
    }

    /// What every state does with ESC, CAN and SUB, and with the other C0
    /// controls. Returns true when the byte was one of them.
    private func handleControlInSequence(_ byte: UInt8, _ buffer: TerminalBuffer) -> Bool {
        switch byte {
        case 0x1b:
            enterEscape()
            return true
        case 0x18, 0x1a:
            state = .ground
            return true
        case 0x00...0x1f:
            execute(byte, buffer)
            return true
        default:
            return false
        }
    }

    private func consumeEscape(_ byte: UInt8, _ buffer: TerminalBuffer) {
        if handleControlInSequence(byte, buffer) { return }
        state = .ground
        switch byte {
        case 0x20...0x2f:
            intermediate = byte
            state = .escapeIntermediate
        case UInt8(ascii: "["):
            resetCSI()
            state = .csi
        case UInt8(ascii: "]"):
            resetOSC()
            state = .osc
        case UInt8(ascii: "P"), UInt8(ascii: "X"), UInt8(ascii: "^"), UInt8(ascii: "_"):
            state = .string
        case UInt8(ascii: "7"):
            buffer.saveCursor()
        case UInt8(ascii: "8"):
            buffer.restoreCursor()
        case UInt8(ascii: "D"):
            buffer.index()
        case UInt8(ascii: "E"):
            buffer.nextLine()
        case UInt8(ascii: "H"):
            buffer.setTabStop()
        case UInt8(ascii: "M"):
            buffer.reverseIndex()
        case UInt8(ascii: "c"):
            buffer.fullReset()
        default:
            // ESC = and ESC > (keypad modes) and anything unknown.
            break
        }
    }

    /// An escape carrying intermediates ends at its final byte, and everything up
    /// to it belongs to the sequence. Dropping the intermediate alone left the
    /// final to be printed: tmux redraws with ESC ( B, and a stray B landed on
    /// screen and scrolled the row it landed on out of place.
    private func consumeEscapeIntermediate(_ byte: UInt8, _ buffer: TerminalBuffer) {
        if handleControlInSequence(byte, buffer) { return }
        if (0x20...0x2f).contains(byte) {
            intermediate = byte
            return
        }
        state = .ground
        guard (0x30...0x7e).contains(byte) else { return }
        switch intermediate {
        case UInt8(ascii: "("), UInt8(ascii: ")"), UInt8(ascii: "*"), UInt8(ascii: "+"):
            let slot = Int(intermediate - UInt8(ascii: "("))
            buffer.designateCharset(slot, byte == UInt8(ascii: "0") ? .decSpecialGraphics : .ascii)
        case UInt8(ascii: "#") where byte == UInt8(ascii: "8"):
            buffer.screenAlignment()
        default:
            break
        }
    }

    // MARK: Strings

    private func consumeOSC(_ byte: UInt8, _ buffer: TerminalBuffer) {
        switch byte {
        case 0x07:
            finishOSC(buffer)
            state = .ground
        case 0x1b:
            state = .oscEscape
        case 0x18, 0x1a:
            resetOSC()
            state = .ground
        case 0x00...0x1f:
            break
        default:
            if oscBytes.count < maxOSCBytes {
                oscBytes.append(byte)
            } else {
                resetOSC()
                state = .string
            }
        }
    }

    private func consumeOSCEscape(_ byte: UInt8, _ buffer: TerminalBuffer) {
        if byte == UInt8(ascii: "\\") {
            finishOSC(buffer)
            state = .ground
        } else {
            // An escape that is not a string terminator ends the string and starts
            // a sequence of its own, rather than becoming part of the title.
            finishOSC(buffer)
            enterEscape()
            consumeEscape(byte, buffer)
        }
    }

    private func consumeString(_ byte: UInt8, _ buffer: TerminalBuffer) {
        switch byte {
        case 0x1b:
            state = .stringEscape
        case 0x18, 0x1a:
            state = .ground
        default:
            break
        }
    }

    private func consumeStringEscape(_ byte: UInt8, _ buffer: TerminalBuffer) {
        if byte == UInt8(ascii: "\\") {
            state = .ground
        } else {
            enterEscape()
            consumeEscape(byte, buffer)
        }
    }

    // MARK: CSI

    private func consumeCSI(_ byte: UInt8, _ buffer: TerminalBuffer) {
        switch byte {
        case 0x40...0x7e:
            finishCurrentCSIParamIfNeeded()
            dispatchCSI(final: byte, buffer)
            state = .ground
        case UInt8(ascii: "0")...UInt8(ascii: "9"):
            guard intermediate == 0 else {
                state = .csiIgnore
                return
            }
            csiCurrentParam = min(csiCurrentParam * 10 + Int(byte - UInt8(ascii: "0")), maxParamValue)
            csiHasCurrentParam = true
            csiLastByteWasSeparator = false
        case UInt8(ascii: ";"), UInt8(ascii: ":"):
            guard intermediate == 0 else {
                state = .csiIgnore
                return
            }
            appendParam(csiHasCurrentParam ? csiCurrentParam : 0)
            csiCurrentParam = 0
            csiHasCurrentParam = false
            csiCurrentIsSub = byte == UInt8(ascii: ":")
            csiLastByteWasSeparator = true
        case 0x3c...0x3f:
            if csiParams.isEmpty, !csiHasCurrentParam, !csiLastByteWasSeparator, csiPrefix == 0, intermediate == 0 {
                csiPrefix = byte
            } else {
                state = .csiIgnore
            }
        case 0x20...0x2f:
            intermediate = byte
        case 0x7f:
            break
        default:
            if !handleControlInSequence(byte, buffer) {
                state = .csiIgnore
            }
        }
    }

    private func consumeCSIIgnore(_ byte: UInt8, _ buffer: TerminalBuffer) {
        if (0x40...0x7e).contains(byte) {
            state = .ground
        } else if byte < 0x20 {
            _ = handleControlInSequence(byte, buffer)
        }
    }

    private func appendParam(_ value: Int) {
        let index = csiParams.count
        guard index < maxParams else { return }
        csiParams.append(value)
        if csiCurrentIsSub {
            csiSubParamMask |= 1 << UInt32(index)
        }
    }

    private func finishCurrentCSIParamIfNeeded() {
        if csiHasCurrentParam {
            appendParam(csiCurrentParam)
        } else if csiLastByteWasSeparator {
            appendParam(0)
        }
    }

    private func resetCSI() {
        csiPrefix = 0
        intermediate = 0
        csiParams.removeAll(keepingCapacity: true)
        csiSubParamMask = 0
        csiCurrentParam = 0
        csiHasCurrentParam = false
        csiCurrentIsSub = false
        csiLastByteWasSeparator = false
    }

    private func dispatchCSI(final: UInt8, _ buffer: TerminalBuffer) {
        if intermediate != 0 {
            dispatchCSIWithIntermediate(final: final, buffer)
            return
        }
        switch csiPrefix {
        case 0:
            dispatchStandardCSI(final: final, buffer)
        case UInt8(ascii: "?"):
            dispatchPrivateCSI(final: final, buffer)
        default:
            // `>`, `<` and `=`: xterm's key modifiers, kitty's keyboard protocol,
            // secondary and tertiary attributes, version queries. All are
            // requests this terminal declines by not answering.
            break
        }
    }

    private func dispatchCSIWithIntermediate(final: UInt8, _ buffer: TerminalBuffer) {
        if intermediate == UInt8(ascii: "!"), final == UInt8(ascii: "p"), csiPrefix == 0 {
            buffer.softReset()
        }
        // Cursor style (` q`), mode requests (`$p`) and the rest are dropped.
    }

    private func dispatchStandardCSI(final: UInt8, _ buffer: TerminalBuffer) {
        let numbers = csiParams
        /// The parameter, with 0 and absence both meaning the default.
        func value(_ index: Int, default fallback: Int) -> Int {
            guard index < numbers.count, numbers[index] > 0 else { return fallback }
            return numbers[index]
        }
        switch final {
        case UInt8(ascii: "A"):
            buffer.cursorUp(value(0, default: 1))
        case UInt8(ascii: "B"), UInt8(ascii: "e"):
            buffer.cursorDown(value(0, default: 1))
        case UInt8(ascii: "C"), UInt8(ascii: "a"):
            buffer.cursorForward(value(0, default: 1))
        case UInt8(ascii: "D"):
            buffer.cursorBackward(value(0, default: 1))
        case UInt8(ascii: "E"):
            buffer.cursorDown(value(0, default: 1))
            buffer.carriageReturn()
        case UInt8(ascii: "F"):
            buffer.cursorUp(value(0, default: 1))
            buffer.carriageReturn()
        case UInt8(ascii: "G"), UInt8(ascii: "`"):
            buffer.setCursorColumn(value(0, default: 1) - 1)
        case UInt8(ascii: "H"), UInt8(ascii: "f"):
            buffer.setCursorPosition(row: value(0, default: 1) - 1, col: value(1, default: 1) - 1)
        case UInt8(ascii: "d"):
            buffer.setCursorRow(value(0, default: 1) - 1)
        case UInt8(ascii: "I"):
            buffer.tab(count: value(0, default: 1))
        case UInt8(ascii: "Z"):
            buffer.backTab(count: value(0, default: 1))
        case UInt8(ascii: "J"):
            buffer.eraseDisplay(mode: numbers.first ?? 0)
        case UInt8(ascii: "K"):
            buffer.eraseLine(mode: numbers.first ?? 0)
        case UInt8(ascii: "L"):
            buffer.insertLines(value(0, default: 1))
        case UInt8(ascii: "M"):
            buffer.deleteLines(value(0, default: 1))
        case UInt8(ascii: "@"):
            buffer.insertCharacters(value(0, default: 1))
        case UInt8(ascii: "P"):
            buffer.deleteCharacters(value(0, default: 1))
        case UInt8(ascii: "X"):
            buffer.eraseCharacters(value(0, default: 1))
        case UInt8(ascii: "S"):
            buffer.scrollUp(value(0, default: 1))
        case UInt8(ascii: "T"):
            // With five parameters this is xterm's mouse highlight tracking.
            if numbers.count <= 1 {
                buffer.scrollDown(value(0, default: 1))
            }
        case UInt8(ascii: "b"):
            buffer.repeatLastCharacter(value(0, default: 1))
        case UInt8(ascii: "g"):
            buffer.clearTabStops(mode: numbers.first ?? 0)
        case UInt8(ascii: "m"):
            buffer.setSGR(numbers, subParameterMask: csiSubParamMask)
        case UInt8(ascii: "r"):
            if numbers.isEmpty {
                buffer.setScrollRegion(top: 0, bottom: buffer.rows - 1)
            } else {
                buffer.setScrollRegion(top: value(0, default: 1) - 1, bottom: value(1, default: buffer.rows) - 1)
            }
        case UInt8(ascii: "s"):
            buffer.saveCursor()
        case UInt8(ascii: "u"):
            buffer.restoreCursor()
        case UInt8(ascii: "h"):
            setANSIModes(numbers, enabled: true, buffer)
        case UInt8(ascii: "l"):
            setANSIModes(numbers, enabled: false, buffer)
        case UInt8(ascii: "n"):
            buffer.deviceStatusReport(numbers.first ?? 0)
        case UInt8(ascii: "c"):
            if (numbers.first ?? 0) == 0 {
                buffer.reportPrimaryAttributes()
            }
        default:
            // Window operations (`t`) and the rest.
            break
        }
    }

    private func dispatchPrivateCSI(final: UInt8, _ buffer: TerminalBuffer) {
        switch final {
        case UInt8(ascii: "h"):
            setPrivateModes(csiParams, enabled: true, buffer)
        case UInt8(ascii: "l"):
            setPrivateModes(csiParams, enabled: false, buffer)
        case UInt8(ascii: "J"):
            // Selective erase: nothing here is protected, so it erases all.
            buffer.eraseDisplay(mode: csiParams.first ?? 0)
        case UInt8(ascii: "K"):
            buffer.eraseLine(mode: csiParams.first ?? 0)
        default:
            // `?s`/`?r` save and restore modes, not the cursor; `?u` is kitty's
            // keyboard query; `?n` and `?$p` are requests.
            break
        }
    }

    private func setANSIModes(_ modes: [Int], enabled: Bool, _ buffer: TerminalBuffer) {
        for mode in modes where mode == 4 {
            buffer.setInsertMode(enabled)
        }
    }

    private func setPrivateModes(_ modes: [Int], enabled: Bool, _ buffer: TerminalBuffer) {
        for mode in modes {
            switch mode {
            case 1:
                buffer.setApplicationCursorKeys(enabled)
            case 3:
                buffer.columnModeChanged()
            case 6:
                buffer.setOriginMode(enabled)
            case 7:
                buffer.setAutowrap(enabled)
            case 25:
                buffer.setCursorVisible(enabled)
            case 47:
                buffer.useAlternateScreen(enabled, clear: false)
            case 1047:
                if !enabled, buffer.usesAlternateScreen {
                    buffer.eraseDisplay(mode: 2)
                }
                buffer.useAlternateScreen(enabled, clear: false)
            case 1048:
                if enabled {
                    buffer.saveCursor()
                } else {
                    buffer.restoreCursor()
                }
            case 1049:
                if enabled {
                    buffer.saveCursor()
                    buffer.useAlternateScreen(true, clear: true)
                } else {
                    buffer.useAlternateScreen(false, clear: false)
                    buffer.restoreCursor()
                }
            case 1000:
                buffer.setMouseTrackingMode(enabled ? .normal : .off)
            case 1002:
                buffer.setMouseTrackingMode(enabled ? .drag : .off)
            case 1003:
                buffer.setMouseTrackingMode(enabled ? .any : .off)
            case 1004:
                buffer.setFocusReporting(enabled)
            case 1006:
                buffer.setSGRMouse(enabled)
            case 2004:
                buffer.setBracketedPaste(enabled)
            default:
                break
            }
        }
    }

    private func resetOSC() {
        oscBytes.removeAll(keepingCapacity: true)
    }

    private func finishOSC(_ buffer: TerminalBuffer) {
        defer { resetOSC() }
        guard let commandSeparator = oscBytes.firstIndex(of: UInt8(ascii: ";")),
              let command = Int(String(decoding: oscBytes[..<commandSeparator], as: UTF8.self)) else {
            return
        }

        let payloadStart = commandSeparator + 1

        // 0 sets icon name and title, 2 sets the title.
        if command == 0 || command == 2 {
            buffer.setTitle(String(decoding: oscBytes[payloadStart...], as: UTF8.self))
            return
        }

        guard command == 52 else { return }
        guard payloadStart < oscBytes.count,
              let secondSeparator = oscBytes[payloadStart...].firstIndex(of: UInt8(ascii: ";")) else {
            return
        }

        let dataStart = secondSeparator + 1
        guard dataStart <= oscBytes.count else { return }
        let encoded = String(decoding: oscBytes[dataStart...], as: UTF8.self)
        guard let data = Data(base64Encoded: encoded),
              let text = String(data: data, encoding: .utf8) else {
            return
        }
        buffer.requestClipboardWrite(text)
    }
}
