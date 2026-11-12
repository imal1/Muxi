import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// nano, the editor a phone user is most likely to reach for. Its title bar,
/// status bar and shortcut list are all reverse video, and its keys are ctrl
/// chords from the toolbar.
final class NanoScenarioTests: XCTestCase {
    private func nano(_ contents: String = "alpha\nbeta\ngamma\n") throws -> EditorSession {
        _ = try requireTmux()
        guard Command.exists("nano") else { throw XCTSkip("nano is not installed") }
        let s = try EditorSession("nano --ignorercfiles notes.txt", files: ["notes.txt": contents])
        try s.waitFor("notes.txt")
        return s
    }

    private func saveAndExit(_ s: EditorSession) {
        s.send(.ctrl("o"))
        s.send(.softReturn, quiet: 0.2)
        s.send(.ctrl("x"), quiet: 0.3)
    }

    func testOpensWithTitleAndShortcutBars() throws {
        let s = try nano()
        assertScreensMatch(s)
    }

    func testTypeAndSave() throws {
        let s = try nano("")
        s.send(.type("written on a phone"))
        assertScreensMatch(s)
        saveAndExit(s)
        XCTAssertEqual(s.file("notes.txt"), "written on a phone\n")
    }

    /// The system keyboard's return key. nano binds ^J to Justify, so a return
    /// that arrives as a line feed rewraps the paragraph instead of breaking it.
    func testSoftReturnBreaksTheLine() throws {
        let s = try nano("")
        s.send(.type("first line"), .softReturn, .type("second line"))
        assertScreensMatch(s)
        saveAndExit(s)
        XCTAssertEqual(s.file("notes.txt"), "first line\nsecond line\n")
    }

    func testArrowsAndDelete() throws {
        let s = try nano()
        s.send(.key(.down), .key(.right), .key(.right), .key(.deleteForward), .type("T"))
        assertScreensMatch(s)
        s.send(.key(.up), .key(.end), .backspace, .type("A!"))
        assertScreensMatch(s)
        saveAndExit(s)
        XCTAssertEqual(s.file("notes.txt"), "alphA!\nbeTa\ngamma\n")
    }

    func testChineseEditing() throws {
        let s = try nano("")
        s.send(.type("你好，世界"), .key(.left), .key(.left), .backspace, .type("我的"))
        assertScreensMatch(s)
        saveAndExit(s)
        XCTAssertEqual(s.file("notes.txt"), "你好我的世界\n")
    }

    func testSearch() throws {
        let s = try nano((1...40).map { "entry \($0)" }.joined(separator: "\n") + "\n")
        s.send(.ctrl("w"))
        assertScreensMatch(s, CompareOptions(), "search prompt")
        s.send(.type("entry 33"), .key(.enter))
        assertScreensMatch(s, CompareOptions(), "jumped to the match")
    }

    func testCutAndPasteLines() throws {
        let s = try nano()
        s.send(.ctrl("k"), .key(.down), .ctrl("u"))
        assertScreensMatch(s)
        saveAndExit(s)
        XCTAssertEqual(s.file("notes.txt"), "beta\nalpha\ngamma\n")
    }

    func testPageDownThroughLongFile() throws {
        let s = try nano((1...200).map { "line \($0)" }.joined(separator: "\n") + "\n")
        s.send(.key(.pageDown))
        assertScreensMatch(s, CompareOptions(), "after page down")
        s.send(.key(.pageDown), .key(.up), .key(.up))
        assertScreensMatch(s, CompareOptions(), "after page down and up arrows")
    }

    func testExitPromptForUnsavedChanges() throws {
        let s = try nano()
        s.send(.type("x"), .ctrl("x"))
        assertScreensMatch(s, CompareOptions(), "save-changes prompt")
        s.send(.type("n"), quiet: 0.3)
        XCTAssertEqual(s.file("notes.txt"), "alpha\nbeta\ngamma\n")
    }
}
