import Foundation

final class VTParser {
    private enum State {
        case ground
        case escape
        case escapeIntermediate
        case csi
        case osc
        case oscEscape
    }

    private var state = State.ground
    private var utf8CodePoint: UInt32 = 0
    private var utf8Remaining = 0
    private var utf8MinValue: UInt32 = 0
    private var csiPrivate = false
    private var csiParams: [Int] = []
    private var csiCurrentParam = 0
    private var csiHasCurrentParam = false
    private var csiLastByteWasSeparator = false
    private var oscBytes: [UInt8] = []
    private let maxOSCBytes = 1 << 20

    func parse(_ bytes: [UInt8], into buffer: TerminalBuffer) {
        for byte in bytes {
            switch state {
            case .ground:
                consumeGround(byte, buffer)
            case .escape:
                consumeEscape(byte, buffer)
            case .escapeIntermediate:
                consumeEscapeIntermediate(byte)
            case .csi:
                consumeCSI(byte, buffer)
            case .osc:
                consumeOSC(byte, buffer)
            case .oscEscape:
                consumeOSCEscape(byte, buffer)
            }
        }
    }

    private func consumeGround(_ byte: UInt8, _ buffer: TerminalBuffer) {
        if byte == 0x1b {
            emitPendingReplacementIfNeeded(buffer)
            resetUTF8()
            state = .escape
            return
        }
        switch byte {
        case 0x00...0x06, 0x0e...0x1a, 0x1c...0x1f:
            emitPendingReplacementIfNeeded(buffer)
            resetUTF8()
        case 0x08, 0x0a, 0x0d:
            emitPendingReplacementIfNeeded(buffer)
            resetUTF8()
            buffer.put(scalar: UnicodeScalar(byte))
        case 0x09:
            emitPendingReplacementIfNeeded(buffer)
            resetUTF8()
            let spaces = 8 - (buffer.cursorCol % 8)
            for _ in 0..<spaces {
                buffer.put(scalar: UnicodeScalar(0x20 as UInt8))
            }
        case 0x20...0x7e:
            emitPendingReplacementIfNeeded(buffer)
            resetUTF8()
            buffer.put(scalar: UnicodeScalar(byte))
        default:
            consumeUTF8(byte, buffer)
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
            buffer.put(scalar: scalar)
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
        buffer.put(scalar: UnicodeScalar(0xfffd)!)
    }

    private func emitPendingReplacementIfNeeded(_ buffer: TerminalBuffer) {
        if utf8Remaining > 0 {
            emitReplacement(buffer)
        }
    }

    private func consumeEscape(_ byte: UInt8, _ buffer: TerminalBuffer) {
        switch byte {
        case UInt8(ascii: "["):
            resetCSI()
            state = .csi
        case UInt8(ascii: "]"):
            resetOSC()
            state = .osc
        case UInt8(ascii: "7"):
            buffer.saveCursor()
            state = .ground
        case UInt8(ascii: "8"):
            buffer.restoreCursor()
            state = .ground
        case UInt8(ascii: "M"):
            buffer.reverseIndex()
            state = .ground
        case UInt8(ascii: "c"):
            buffer.eraseDisplay()
            buffer.moveCursor(row: 0, col: 0)
            state = .ground
        case 0x20...0x2f:
            state = .escapeIntermediate
        default:
            state = .ground
        }
    }

    /// An escape carrying intermediates ends at its final byte, and everything up
    /// to it belongs to the sequence. Dropping the intermediate alone left the
    /// final to be printed: tmux redraws with ESC ( B, and a stray B landed on
    /// screen and scrolled the row it landed on out of place.
    private func consumeEscapeIntermediate(_ byte: UInt8) {
        if (0x20...0x2f).contains(byte) { return }
        state = .ground
    }

    private func consumeOSC(_ byte: UInt8, _ buffer: TerminalBuffer) {
        if byte == 0x07 {
            finishOSC(buffer)
            state = .ground
        } else if byte == 0x1b {
            state = .oscEscape
        } else if oscBytes.count < maxOSCBytes {
            oscBytes.append(byte)
        } else {
            resetOSC()
            state = .ground
        }
    }

    private func consumeOSCEscape(_ byte: UInt8, _ buffer: TerminalBuffer) {
        if byte == UInt8(ascii: "\\") {
            finishOSC(buffer)
            state = .ground
        } else {
            if oscBytes.count + 1 < maxOSCBytes {
                oscBytes.append(0x1b)
                oscBytes.append(byte)
                state = .osc
            } else {
                resetOSC()
                state = .ground
            }
        }
    }

    private func consumeCSI(_ byte: UInt8, _ buffer: TerminalBuffer) {
        if (0x40...0x7e).contains(byte) {
            finishCurrentCSIParamIfNeeded()
            handleCSI(final: byte, isPrivate: csiPrivate, params: csiParams, buffer)
            state = .ground
        } else if byte == UInt8(ascii: "?"), csiParams.isEmpty, !csiHasCurrentParam {
            csiPrivate = true
        } else if byte == UInt8(ascii: ";") {
            csiParams.append(csiHasCurrentParam ? csiCurrentParam : 0)
            csiCurrentParam = 0
            csiHasCurrentParam = false
            csiLastByteWasSeparator = true
        } else if (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte) {
            csiCurrentParam = csiCurrentParam * 10 + Int(byte - UInt8(ascii: "0"))
            csiHasCurrentParam = true
            csiLastByteWasSeparator = false
        } else {
            // Intermediate bytes are ignored for now; keep parsing to the final byte.
        }
    }

    private func handleCSI(final: UInt8, isPrivate: Bool, params numbers: [Int], _ buffer: TerminalBuffer) {
        func value(_ index: Int, default fallback: Int) -> Int {
            guard index < numbers.count, numbers[index] > 0 else { return fallback }
            return numbers[index]
        }

        switch final {
        case UInt8(ascii: "A"):
            buffer.moveCursorBy(rows: -value(0, default: 1), cols: 0)
        case UInt8(ascii: "B"):
            buffer.moveCursorBy(rows: value(0, default: 1), cols: 0)
        case UInt8(ascii: "C"):
            buffer.moveCursorBy(rows: 0, cols: value(0, default: 1))
        case UInt8(ascii: "D"):
            buffer.moveCursorBy(rows: 0, cols: -value(0, default: 1))
        case UInt8(ascii: "H"), UInt8(ascii: "f"):
            buffer.moveCursor(row: value(0, default: 1) - 1, col: value(1, default: 1) - 1)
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
        case UInt8(ascii: "m"):
            buffer.setSGR(numbers)
        case UInt8(ascii: "r"):
            if numbers.isEmpty {
                buffer.resetScrollRegion()
            } else {
                let top = value(0, default: 1) - 1
                let bottom = value(1, default: buffer.rows) - 1
                buffer.setScrollRegion(top: top, bottom: bottom)
            }
        case UInt8(ascii: "s"):
            buffer.saveCursor()
        case UInt8(ascii: "u"):
            buffer.restoreCursor()
        case UInt8(ascii: "h"):
            if isPrivate {
                setPrivateModes(numbers, enabled: true, buffer)
            }
        case UInt8(ascii: "l"):
            if isPrivate {
                setPrivateModes(numbers, enabled: false, buffer)
            }
        default:
            break
        }
    }

    private func resetCSI() {
        csiPrivate = false
        csiParams.removeAll(keepingCapacity: true)
        csiCurrentParam = 0
        csiHasCurrentParam = false
        csiLastByteWasSeparator = false
    }

    private func finishCurrentCSIParamIfNeeded() {
        if csiHasCurrentParam {
            csiParams.append(csiCurrentParam)
        } else if csiLastByteWasSeparator {
            csiParams.append(0)
        }
    }

    private func setPrivateModes(_ modes: [Int], enabled: Bool, _ buffer: TerminalBuffer) {
        for mode in modes {
            switch mode {
            case 47, 1047:
                buffer.useAlternateScreen(enabled, clear: enabled)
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
