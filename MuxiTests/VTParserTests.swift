import XCTest
@testable import Muxi

final class VTParserTests: XCTestCase {
    func testCSIPositionAndEraseLine() {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 8, rows: 3)

        parser.parse(Array("hello".utf8), into: buffer)
        parser.parse([0x1b] + Array("[1;2H".utf8) + Array("X".utf8), into: buffer)
        parser.parse([0x1b] + Array("[K".utf8), into: buffer)

        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(snapshot.cell(row: 0, col: 0).character, "h")
        XCTAssertEqual(snapshot.cell(row: 0, col: 1).character, "X")
        XCTAssertEqual(snapshot.cell(row: 0, col: 2).character, " ")
    }

    /// The editing sequences a full-screen program repaints with. Without them
    /// the old line stayed on screen underneath the new one.
    func testDeleteAndInsertLinesShiftTheRestOfTheScreen() {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 4, rows: 4)

        parser.parse(Array("aaa\r\nbbb\r\nccc\r\nddd".utf8), into: buffer)
        parser.parse([0x1b] + Array("[2;1H".utf8) + [0x1b] + Array("[M".utf8), into: buffer)

        var snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(snapshot.cell(row: 1, col: 0).character, "c")
        XCTAssertEqual(snapshot.cell(row: 2, col: 0).character, "d")
        XCTAssertEqual(snapshot.cell(row: 3, col: 0).character, " ")

        parser.parse([0x1b] + Array("[2;1H".utf8) + [0x1b] + Array("[L".utf8), into: buffer)
        snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(snapshot.cell(row: 1, col: 0).character, " ")
        XCTAssertEqual(snapshot.cell(row: 2, col: 0).character, "c")
        XCTAssertEqual(snapshot.cell(row: 3, col: 0).character, "d")
    }

    func testDeleteInsertAndEraseCharactersWithinALine() {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 6, rows: 1)

        parser.parse(Array("abcdef".utf8), into: buffer)
        parser.parse([0x1b] + Array("[1;2H".utf8) + [0x1b] + Array("[2P".utf8), into: buffer)

        var snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(rowText(snapshot, cols: 6), "adef  ")

        parser.parse([0x1b] + Array("[1;2H".utf8) + [0x1b] + Array("[2@".utf8), into: buffer)
        snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(rowText(snapshot, cols: 6), "a  def")

        parser.parse([0x1b] + Array("[1;4H".utf8) + [0x1b] + Array("[2X".utf8), into: buffer)
        snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(rowText(snapshot, cols: 6), "a    f")
    }

    func testReverseIndexScrollsDownAtTheTopOfTheRegion() {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 4, rows: 3)

        parser.parse(Array("aaa\r\nbbb\r\nccc".utf8), into: buffer)
        parser.parse([0x1b] + Array("[1;1H".utf8) + [0x1b] + Array("M".utf8), into: buffer)

        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(snapshot.cell(row: 0, col: 0).character, " ")
        XCTAssertEqual(snapshot.cell(row: 1, col: 0).character, "a")
        XCTAssertEqual(snapshot.cell(row: 2, col: 0).character, "b")
    }

    /// What a full-screen editor does from start to finish. After it leaves, the
    /// shell has to be able to write to the screen again.
    func testShellKeepsWritingAfterAFullScreenProgramExits() {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 8, rows: 4)

        parser.parse(Array("$ vi\r\n".utf8), into: buffer)
        parser.parse([0x1b] + Array("[?1049h".utf8), into: buffer)
        parser.parse([0x1b] + Array("[1;4r".utf8), into: buffer)
        parser.parse([0x1b] + Array("[2J".utf8) + Array("file".utf8), into: buffer)
        parser.parse([0x1b] + Array("[?1049l".utf8), into: buffer)
        parser.parse(Array("\r\nafter".utf8), into: buffer)

        let snapshot = buffer.takeDirtySnapshot()
        let screen = (0..<snapshot.rows).map { rowText(snapshot, $0) }.joined(separator: "|")
        XCTAssertTrue(screen.contains("after"), screen)
    }

    /// tmux picks a character set on every redraw. The final byte belongs to the
    /// escape, and printing it put a stray B on screen once a minute.
    func testEscapeWithIntermediatesPrintsNothing() {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 8, rows: 2)

        parser.parse([0x1b] + Array("(B".utf8), into: buffer)
        parser.parse(Array("ok".utf8), into: buffer)

        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(rowText(snapshot, 0), "ok      ")
    }

    private func rowText(_ snapshot: TerminalSnapshot, cols: Int) -> String {
        String((0..<cols).map { snapshot.cell(row: 0, col: $0).character })
    }

    func testCSITrailingEmptyParameterUsesDefault() {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 8, rows: 3)

        parser.parse([0x1b] + Array("[2;H".utf8), into: buffer)
        parser.parse(Array("X".utf8), into: buffer)

        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(snapshot.cell(row: 1, col: 0).character, "X")
    }

    func testIncrementalUTF8() {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 8, rows: 2)
        let bytes = Array("中".utf8)

        parser.parse(Array(bytes.prefix(1)), into: buffer)
        parser.parse(Array(bytes.dropFirst()), into: buffer)

        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(snapshot.cell(row: 0, col: 0).character, "中")
        XCTAssertEqual(snapshot.cursorCol, 2)
    }

    func testIncrementalUTF8TwoAndFourByteScalars() {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 8, rows: 2)
        let twoByte = Array("é".utf8)
        let fourByte = Array("😀".utf8)

        parser.parse(Array(twoByte.prefix(1)), into: buffer)
        parser.parse(Array(twoByte.dropFirst()), into: buffer)
        parser.parse(Array(fourByte.prefix(2)), into: buffer)
        parser.parse(Array(fourByte.dropFirst(2)), into: buffer)

        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(snapshot.cell(row: 0, col: 0).character, "é")
        XCTAssertEqual(snapshot.cell(row: 0, col: 1).character, "😀")
    }

    func testInvalidUTF8EmitsReplacementAndResumes() {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 8, rows: 2)

        parser.parse([0xc3, 0x28], into: buffer)
        parser.parse(Array("A".utf8), into: buffer)

        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(snapshot.cell(row: 0, col: 0).character, "�")
        XCTAssertEqual(snapshot.cell(row: 0, col: 1).character, "(")
        XCTAssertEqual(snapshot.cell(row: 0, col: 2).character, "A")
    }

    func testAlternateScreenRestoresMainScreen() {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 8, rows: 2)

        parser.parse(Array("main".utf8), into: buffer)
        parser.parse([0x1b] + Array("[?1049h".utf8), into: buffer)
        XCTAssertTrue(buffer.usesAlternateScreen)
        parser.parse(Array("alt".utf8), into: buffer)

        // 1049 saves the cursor and leaves it where it was, as xterm does; the
        // program positions it before it draws.
        var snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(rowText(snapshot, 0), "    alt ")

        parser.parse([0x1b] + Array("[?1049l".utf8), into: buffer)
        XCTAssertFalse(buffer.usesAlternateScreen)

        snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(rowText(snapshot, 0), "main    ")
    }

    func testScrollRegionOnlyScrollsRegion() {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 5, rows: 4)

        parser.parse(Array("aaaa\r\nbbbb\r\ncccc\r\ndddd".utf8), into: buffer)
        parser.parse([0x1b] + Array("[2;3r".utf8), into: buffer)
        parser.parse([0x1b] + Array("[3;1H".utf8), into: buffer)
        parser.parse(Array("\n".utf8), into: buffer)

        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(rowText(snapshot, 0), "aaaa ")
        XCTAssertEqual(rowText(snapshot, 1), "cccc ")
        XCTAssertEqual(rowText(snapshot, 2), "     ")
        XCTAssertEqual(rowText(snapshot, 3), "dddd ")
    }

    func testPrivateModesForPasteAndMouse() {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 8, rows: 2)

        parser.parse([0x1b] + Array("[?2004;1002;1004;1006h".utf8), into: buffer)

        var snapshot = buffer.takeDirtySnapshot()
        XCTAssertTrue(snapshot.bracketedPasteEnabled)
        XCTAssertEqual(snapshot.mouseTrackingMode, .drag)
        XCTAssertTrue(snapshot.focusReportingEnabled)
        XCTAssertTrue(snapshot.sgrMouseEnabled)

        parser.parse([0x1b] + Array("[?2004;1002;1004;1006l".utf8), into: buffer)

        snapshot = buffer.takeDirtySnapshot()
        XCTAssertFalse(snapshot.bracketedPasteEnabled)
        XCTAssertEqual(snapshot.mouseTrackingMode, .off)
        XCTAssertFalse(snapshot.focusReportingEnabled)
        XCTAssertFalse(snapshot.sgrMouseEnabled)
    }

    func testOSC52ClipboardWriteWithBellTerminator() {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 8, rows: 2)

        parser.parse(Array("\u{1b}]52;c;aGVsbG8=\u{07}".utf8), into: buffer)

        var snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(snapshot.clipboardWrite, "hello")
        snapshot = buffer.takeDirtySnapshot()
        XCTAssertNil(snapshot.clipboardWrite)
    }

    func testOSC52ClipboardWriteWithSTTerminator() {
        let parser = VTParser()
        let buffer = TerminalBuffer(cols: 8, rows: 2)

        parser.parse(Array("\u{1b}]52;c;d29ybGQ=\u{1b}\\".utf8), into: buffer)

        let snapshot = buffer.takeDirtySnapshot()
        XCTAssertEqual(snapshot.clipboardWrite, "world")
    }

    private func rowText(_ snapshot: TerminalSnapshot, _ row: Int) -> String {
        String((0..<snapshot.cols).map { snapshot.cell(row: row, col: $0).character })
    }
}
