import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// What each key the user can press puts on the wire — the half of editing a
/// screen comparison cannot see.
final class KeyboardInputTests: XCTestCase {
    private func sent(_ stroke: Keystroke, _ modes: ScreenModes = ScreenModes()) -> String {
        EditorSession.escaped(VirtualKeyboard.bytes(for: stroke, modes: modes))
    }

    private var applicationCursor: ScreenModes {
        var modes = ScreenModes()
        modes.applicationCursorKeys = true
        return modes
    }

    // The system keyboard.
    func testTypedTextIsUTF8() { XCTAssertEqual(sent(.type("aé中😀")), EditorSession.escaped(Array("aé中😀".utf8))) }
    func testSoftReturnSendsCarriageReturn() { XCTAssertEqual(sent(.softReturn), "\\r", "a terminal's return key is CR; LF is ctrl-J") }
    func testSoftReturnInsideTypedText() {
        XCTAssertEqual(EditorSession.escaped(TerminalInputEncoder.insertedTextBytes("a\nb").bytes), "a\\rb")
    }
    func testDeleteBackwardSendsDEL() { XCTAssertEqual(sent(.backspace), "\\x7f") }

    // The toolbar and hardware keys.
    func testEscapeAndTab() {
        XCTAssertEqual(sent(.key(.escape)), "\\e")
        XCTAssertEqual(sent(.key(.tab)), "\\t")
        XCTAssertEqual(sent(.key(.enter)), "\\r")
    }
    func testCursorKeysInNormalMode() {
        XCTAssertEqual([TerminalInputEncoder.Key.up, .down, .right, .left].map { sent(.key($0)) }, ["\\e[A", "\\e[B", "\\e[C", "\\e[D"])
    }
    func testCursorKeysInApplicationMode() {
        XCTAssertEqual([TerminalInputEncoder.Key.up, .down, .right, .left].map { sent(.key($0), applicationCursor) }, ["\\eOA", "\\eOB", "\\eOC", "\\eOD"])
    }
    func testHomeEndInApplicationMode() {
        XCTAssertEqual(sent(.key(.home), applicationCursor), "\\eOH")
        XCTAssertEqual(sent(.key(.end), applicationCursor), "\\eOF")
    }
    func testEditingKeysDoNotChangeInApplicationMode() {
        XCTAssertEqual(sent(.key(.pageUp), applicationCursor), "\\e[5~")
        XCTAssertEqual(sent(.key(.pageDown), applicationCursor), "\\e[6~")
        XCTAssertEqual(sent(.key(.deleteForward), applicationCursor), "\\e[3~")
    }
    func testFunctionKeys() {
        XCTAssertEqual((1...12).map { sent(.key(.function($0))) }, [
            "\\eOP", "\\eOQ", "\\eOR", "\\eOS", "\\e[15~", "\\e[17~", "\\e[18~", "\\e[19~", "\\e[20~", "\\e[21~", "\\e[23~", "\\e[24~",
        ])
    }

    // Latched modifiers.
    func testLatchedControlLetters() {
        XCTAssertEqual(sent(.ctrl("c")), "\\x03")
        XCTAssertEqual(sent(.ctrl("A")), "\\x01", "ctrl ignores case")
        XCTAssertEqual(sent(.ctrl("[")), "\\e")
        XCTAssertEqual(sent(.ctrl(" ")), "\\x00")
    }
    func testLatchedControlConsumesTheLatch() {
        XCTAssertTrue(TerminalInputEncoder.insertedTextBytes("x", latchedControl: true).consumedLatch)
        XCTAssertFalse(TerminalInputEncoder.insertedTextBytes("x").consumedLatch)
    }
    func testLatchedControlOnAKeyWithNoChordSendsTheKey() {
        XCTAssertEqual(EditorSession.escaped(TerminalInputEncoder.insertedTextBytes("中", latchedControl: true).bytes), EditorSession.escaped(Array("中".utf8)))
    }
    func testLatchedAltIsEscapePrefix() { XCTAssertEqual(sent(.alt("b")), "\\eb") }
    func testLatchedAltOnReturn() { XCTAssertEqual(EditorSession.escaped(TerminalInputEncoder.insertedTextBytes("\n", latchedAlt: true).bytes), "\\e\\r") }

    // Paste.
    func testPasteIsBracketedWhenTheProgramAsks() {
        var modes = ScreenModes()
        modes.bracketedPaste = true
        XCTAssertEqual(sent(.paste("a\nb"), modes), "\\e[200~a\\nb\\e[201~")
    }
    func testPasteIsPlainOtherwise() { XCTAssertEqual(sent(.paste("a\nb")), "a\\nb") }

    // Reports the view sends.
    func testFocusReports() {
        XCTAssertEqual(EditorSession.escaped(TerminalInputEncoder.focusBytes(focused: true)), "\\e[I")
        XCTAssertEqual(EditorSession.escaped(TerminalInputEncoder.focusBytes(focused: false)), "\\e[O")
    }
    func testSGRMouseReports() {
        XCTAssertEqual(EditorSession.escaped(TerminalInputEncoder.sgrMouseBytes(action: .press, col: 4, row: 2)), "\\e[<0;5;3M")
        XCTAssertEqual(EditorSession.escaped(TerminalInputEncoder.sgrMouseBytes(action: .release, col: 4, row: 2)), "\\e[<0;5;3m")
        XCTAssertEqual(EditorSession.escaped(TerminalInputEncoder.sgrMouseBytes(action: .drag, col: 0, row: 0)), "\\e[<32;1;1M")
    }

    // The session's last step: mode-dependent rewriting applies to exact key
    // sequences only, never to text that happens to contain one.
    func testOutgoingRewriteLeavesPastesAlone() {
        let paste = Array("\u{1b}[A".utf8) + Array("x".utf8)
        XCTAssertEqual(SessionInput.outgoing(paste, modes: applicationCursor), paste)
    }
    func testOutgoingRewriteLeavesAltArrowAlone() {
        let altUp: [UInt8] = [0x1b, 0x1b, 0x5b, 0x41]
        XCTAssertEqual(SessionInput.outgoing(altUp, modes: applicationCursor), altUp)
    }
}
