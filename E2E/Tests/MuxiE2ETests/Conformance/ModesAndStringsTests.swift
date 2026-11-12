import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// Modes, and the string sequences a terminal must swallow whole. Each of these
/// is something an editor really sends on startup or exit.
final class ModesAndStringsTests: XCTestCase {
    private let shell = "$ ls\r\nfile1 file2\r\n$ "

    // The alternate screen: enter an editor, quit, and the shell is as it was.
    func testAlternateScreen1049() throws { try assertRendersLikeOracle(shell + "\(CSI)?1049h\(CSI)Heditor\(CSI)?1049l") }
    func testAlternateScreenRestoresCursor() throws { try assertRendersLikeOracle(shell + "\(CSI)?1049h\(CSI)5;5Hx\(CSI)?1049lback") }
    func testAlternateScreenIsCleanOnEntry() throws { try assertRendersLikeOracle(shell + "\(CSI)?1049h") }
    func testCursorSavedInsideAlternateScreenDoesNotLeak() throws { try assertRendersLikeOracle(shell + "\(CSI)?1049h\(CSI)6;6H\(ESC)7\(CSI)?1049lZ") }
    func testAlternateScreen47() throws { try assertRendersLikeOracle(shell + "\(CSI)?47halt\(CSI)?47l!") }
    func testAlternateScreen1047() throws { try assertRendersLikeOracle(shell + "\(CSI)?1047halt\(CSI)?1047l!") }
    func testAlternateScreenKeepsNoHistory() throws {
        var options = CompareOptions()
        options.history = true
        try assertRendersLikeOracle("\(CSI)?1049h" + (1...20).map { "alt \($0)" }.joined(separator: "\r\n") + "\(CSI)?1049l", options: options)
    }
    func testMainScreenHistory() throws {
        var options = CompareOptions()
        options.history = true
        try assertRendersLikeOracle((1...20).map { "main \($0)" }.joined(separator: "\r\n"), options: options)
    }

    func testApplicationCursorKeysMode() throws { try assertRendersLikeOracle("\(CSI)?1h\(ESC)=x") }
    func testApplicationCursorKeysOff() throws { try assertRendersLikeOracle("\(CSI)?1h\(CSI)?1lx") }
    func testHideCursor() throws { try assertRendersLikeOracle("\(CSI)?25lx") }
    func testShowCursor() throws { try assertRendersLikeOracle("\(CSI)?25l\(CSI)?25hx") }
    func testMouseModes() throws { try assertRendersLikeOracle("\(CSI)?1000h\(CSI)?1006hx") }
    func testMouseModesOff() throws { try assertRendersLikeOracle("\(CSI)?1002h\(CSI)?1006h\(CSI)?1002l\(CSI)?1006lx") }
    func testSeveralModesInOneSequence() throws { try assertRendersLikeOracle("\(CSI)?1;25;1049hx") }
    func testANSIModesAreNotPrivateModes() throws { try assertRendersLikeOracle("\(CSI)1049h\(CSI)25lx") }

    // Strings. A terminal that does not know DCS, APC or PM prints their contents.
    func testWindowTitleBEL() throws {
        var options = CompareOptions()
        options.title = true
        try assertRendersLikeOracle("\(OSC)0;vim: notes.txt\(BEL)x", options: options)
    }
    func testWindowTitleST() throws {
        var options = CompareOptions()
        options.title = true
        try assertRendersLikeOracle("\(OSC)2;~/src\(ST)x", options: options)
    }
    func testUnicodeTitle() throws {
        var options = CompareOptions()
        options.title = true
        try assertRendersLikeOracle("\(OSC)2;编辑 ✎\(BEL)x", options: options)
    }
    func testColourQueryIsSwallowed() throws { try assertRendersLikeOracle("a\(OSC)11;?\(BEL)b\(OSC)10;?\(ST)c") }
    func testHyperlinkIsSwallowed() throws { try assertRendersLikeOracle("\(OSC)8;;https://example.com\(ST)link\(OSC)8;;\(ST)!") }
    func testDCSIsSwallowed() throws { try assertRendersLikeOracle("a\(ESC)P+q436f\(ST)b") }
    func testDCSWithDecrqssIsSwallowed() throws { try assertRendersLikeOracle("a\(ESC)P$q m\(ST)b") }
    func testAPCIsSwallowed() throws { try assertRendersLikeOracle("a\(ESC)_Gf=100;AAAA\(ST)b") }
    func testPMIsSwallowed() throws { try assertRendersLikeOracle("a\(ESC)^private\(ST)b") }
    func testSOSIsSwallowed() throws { try assertRendersLikeOracle("a\(ESC)Xstart of string\(ST)b") }

    // Queries and private-prefixed sequences that end in a final some other
    // command also uses. Read as that command, each one moves or wipes something.
    func testKittyKeyboardQueryDoesNotRestoreCursor() throws { try assertRendersLikeOracle("\(CSI)3;3H\(ESC)7\(CSI)H\(CSI)?ux") }
    func testKittyKeyboardPushDoesNotRestoreCursor() throws { try assertRendersLikeOracle("\(CSI)3;3H\(ESC)7\(CSI)H\(CSI)>1ux\(CSI)<uy") }
    func testPrivateSaveDoesNotSaveCursor() throws { try assertRendersLikeOracle("\(CSI)3;3H\(CSI)?1049s\(CSI)Hx\(CSI)uY") }
    func testCursorStyleIsSwallowed() throws { try assertRendersLikeOracle("a\(CSI)2 qb\(CSI)6 qc") }
    func testDeviceAttributesQueryIsSwallowed() throws { try assertRendersLikeOracle("a\(CSI)cb\(CSI)>cc\(CSI)=cd") }
    func testModeQueryIsSwallowed() throws { try assertRendersLikeOracle("a\(CSI)?2026$pb") }
    func testVersionQueryIsSwallowed() throws { try assertRendersLikeOracle("a\(CSI)>0qb") }
    func testTitleStackIsSwallowed() throws { try assertRendersLikeOracle("a\(CSI)22;0;0tb\(CSI)23;0;0tc") }
    func testStatusReportIsSwallowed() throws { try assertRendersLikeOracle("a\(CSI)6nb\(CSI)5nc") }
    func testKeypadModesAreSwallowed() throws { try assertRendersLikeOracle("a\(ESC)=b\(ESC)>c") }

    // Character sets. DEC line drawing is how ncurses draws boxes.
    func testDECLineDrawing() throws { try assertRendersLikeOracle("\(ESC)(0lqqk\r\nx  x\r\nmqqj\(ESC)(B ok") }
    func testDesignateASCIIIsSwallowed() throws { try assertRendersLikeOracle("a\(ESC)(Bb\(ESC))0c") }
    func testShiftOutToG1LineDrawing() throws { try assertRendersLikeOracle("\(ESC))0a\u{0e}lqk\u{0f}b") }
}
