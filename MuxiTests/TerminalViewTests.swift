import SwiftUI
import UIKit
import XCTest
@testable import Muxi

@MainActor
final class TerminalViewTests: XCTestCase {
    private func terminal() -> TerminalView {
        TerminalView(frame: CGRect(x: 0, y: 0, width: 320, height: 161))
    }

    func testHostBridgesSwiftUISettingsAndClearsBindingsAfterAnInputChord() async throws {
        let transport = FakeTransport()
        let session = TerminalSession(profile: .test(), makeTransport: { transport })
        await session.connect()
        defer { session.disconnect() }
        var control = true
        var alt = true
        let host = TerminalHostView(
            session: session, theme: .night, fontSize: 16, optionAsMeta: false,
            control: Binding(get: { control }, set: { control = $0 }),
            alt: Binding(get: { alt }, set: { alt = $0 })
        )
        let controller = UIHostingController(rootView: host)
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }
        controller.view.layoutIfNeeded()

        func findTerminal(in view: UIView) -> TerminalView? {
            if let terminal = view as? TerminalView { return terminal }
            for child in view.subviews {
                if let terminal = findTerminal(in: child) { return terminal }
            }
            return nil
        }
        let terminal = try XCTUnwrap(findTerminal(in: controller.view))
        XCTAssertEqual(terminal.theme, .night)
        XCTAssertEqual(terminal.fontSize, 16)
        XCTAssertFalse(terminal.optionAsMeta)
        XCTAssertTrue(terminal.latchedControl && terminal.latchedAlt)
        terminal.insertText("c")
        XCTAssertEqual(transport.writes, [[3]])
        XCTAssertFalse(control)
        XCTAssertFalse(alt)
        TerminalHostView.dismantleUIView(terminal, coordinator: ())
        XCTAssertNil(terminal.inputSink)
        XCTAssertNil(terminal.resizeSink)
        XCTAssertNil(terminal.titleSink)
        XCTAssertNil(terminal.modifiersConsumed)
    }

    func testKeyboardTraitsAndLatchedKeys() {
        let view = terminal()
        XCTAssertTrue(view.hasText)
        XCTAssertTrue(view.canBecomeFirstResponder)
        view.autocorrectionType = .yes
        view.autocapitalizationType = .words
        XCTAssertEqual(view.autocorrectionType, .no)
        XCTAssertEqual(view.autocapitalizationType, .none)
        XCTAssertEqual(view.keyboardAppearance, .light)
        view.theme = .night
        XCTAssertEqual(view.keyboardAppearance, .dark)
        XCTAssertEqual(view.backgroundColor, TerminalTheme.night.background)

        var writes: [[UInt8]] = []
        var consumed = 0
        view.inputSink = { writes.append($0) }
        view.modifiersConsumed = { consumed += 1 }
        view.insertText("你好")
        view.latchedControl = true
        view.insertText("C")
        view.insertText("!")
        view.latchedControl = false
        view.latchedAlt = true
        view.insertText("é")
        view.deleteBackward()
        XCTAssertEqual(consumed, 3)
        XCTAssertEqual(writes, [Array("你好".utf8), [3], [33], [27, 195, 169], [127]])
    }

    func testResizingAndChangingFontsReportsOnlyNewGridDimensions() {
        let view = terminal()
        var sizes: [TerminalWindowSize] = []
        view.resizeSink = { sizes.append(TerminalWindowSize(cols: $0, rows: $1)) }
        view.layoutIfNeeded()
        let initial = TerminalWindowSize(cols: view.visibleColumns, rows: view.visibleRows)
        XCTAssertEqual(initial.rows, 7)
        view.setNeedsLayout()
        view.layoutIfNeeded()
        XCTAssertEqual(sizes, [initial])
        view.fontSize = 18
        XCTAssertLessThan(view.visibleColumns, initial.cols)
        XCTAssertEqual(sizes.last?.rows, 5)
        for face in TerminalFontFace.allCases {
            view.fontFace = face
            XCTAssertEqual(face.font(size: 18, bold: true).pointSize, 18)
            XCTAssertEqual(sizes.last?.cols, view.visibleColumns)
        }
        view.frame = .zero
        view.setNeedsLayout()
        view.layoutIfNeeded()
        XCTAssertEqual(sizes.last, TerminalWindowSize(cols: 1, rows: 1))
    }

    func testFontPickerUsesStableNamesAndNotesAndOnlyEnablesInstalledFaces() {
        let faces = TerminalFontFace.allCases
        XCTAssertEqual(faces.map(\.id), ["system", "jetBrainsMono", "ibmPlexMono", "spaceMono"])
        XCTAssertEqual(faces.map(\.label), ["SF Mono", "JetBrains Mono", "IBM Plex Mono", "Space Mono"])
        XCTAssertEqual(faces.map(\.note), ["System native", "Tall x-height", "Slightly rounded", "Wide"])
        XCTAssertTrue(TerminalFontFace.system.isBundled)
        for face in faces where face != .system {
            XCTAssertEqual(face.isBundled, UIFont.familyNames.contains(face.label))
            XCTAssertEqual(face.font(size: 14, bold: false).pointSize, 14)
        }
    }

    func testFocusChangesAndTitlesAreDeduplicatedAcrossSnapshots() throws {
        let view = terminal()
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.addSubview(view)
        defer { view.removeFromSuperview() }
        var titles: [String] = []
        var writes: [String] = []
        view.titleSink = { titles.append($0) }
        view.inputSink = { writes.append(String(decoding: $0, as: UTF8.self)) }
        let buffer = TerminalBuffer(cols: 8, rows: 3)
        buffer.setTitle("one")
        buffer.setFocusReporting(true)
        view.apply(buffer.takeDirtySnapshot())
        buffer.moveCursor(row: 1, col: 2)
        view.apply(buffer.takeDirtySnapshot(cellMode: .delta))
        for _ in 0..<2 {
            NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        }
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        buffer.setTitle("two")
        buffer.setFocusReporting(false)
        view.apply(buffer.takeDirtySnapshot())
        XCTAssertEqual(titles, ["one", "two"])
        XCTAssertEqual(writes, ["\u{1b}[I", "\u{1b}[O", "\u{1b}[I"])
    }

    private final class Touch: UITouch {
        var point = CGPoint.zero
        override func location(in view: UIView?) -> CGPoint { point }
    }

    func testMouseCoordinatesClampToCellsAndCancelledTouchStopsSending() {
        let view = terminal()
        let buffer = TerminalBuffer(cols: 8, rows: 3)
        buffer.setMouseTrackingMode(.drag)
        buffer.setSGRMouse(true)
        view.apply(buffer.takeDirtySnapshot())
        var writes: [String] = []
        view.inputSink = { writes.append(String(decoding: $0, as: UTF8.self)) }
        let touch = Touch()
        view.touchesBegan([touch], with: nil)
        touch.point = CGPoint(x: 400, y: 300)
        view.touchesMoved([touch], with: nil)
        buffer.setMouseTrackingMode(.any)
        view.apply(buffer.takeDirtySnapshot())
        view.touchesMoved([touch], with: nil)
        view.touchesEnded([touch], with: nil)
        buffer.setMouseTrackingMode(.normal)
        view.apply(buffer.takeDirtySnapshot())
        view.touchesBegan([touch], with: nil)
        view.touchesMoved([touch], with: nil)
        view.touchesCancelled([touch], with: nil)
        view.touchesMoved([touch], with: nil)
        view.touchesEnded([touch], with: nil)
        XCTAssertEqual(writes, ["\u{1b}[<0;1;1M", "\u{1b}[<32;8;3M", "\u{1b}[<35;8;3M",
                                "\u{1b}[<0;8;3m", "\u{1b}[<0;8;3M"])
    }

    func testOSCClipboardAndPastePreserveUnicodeAndBracketing() {
        let view = terminal()
        let buffer = TerminalBuffer(cols: 8, rows: 2)
        var writes: [[UInt8]] = []
        view.inputSink = { writes.append($0) }
        buffer.requestClipboardWrite("文\n🙂")
        buffer.setBracketedPaste(true)
        view.apply(buffer.takeDirtySnapshot())
        XCTAssertTrue(view.canPerformAction(#selector(view.paste(_:)), withSender: nil))
        XCTAssertFalse(view.canPerformAction(#selector(view.copy(_:)), withSender: nil))
        view.paste(nil)
        XCTAssertEqual(writes, [Array("\u{1b}[200~文\n🙂\u{1b}[201~".utf8)])
    }

    private func rendered(_ view: TerminalView) -> Data {
        UIGraphicsImageRenderer(size: view.bounds.size).pngData { _ in view.draw(view.bounds) }
    }

    func testCursorBlinksWhileAttachedAndStopsWhenRemoved() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let view = terminal()
        view.apply(TerminalBuffer(cols: 8, rows: 2).takeDirtySnapshot())
        window.addSubview(view)
        let initial = rendered(view)
        let deadline = ContinuousClock.now + .seconds(4)
        while rendered(view) == initial && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(60))
        }
        XCTAssertNotEqual(rendered(view), initial)
        view.removeFromSuperview()
        let detached = rendered(view)
        try await Task.sleep(for: .milliseconds(700))
        XCTAssertEqual(rendered(view), detached)
    }

    private final class Press: UILongPressGestureRecognizer {
        var phase: UIGestureRecognizer.State = .possible
        var point = CGPoint.zero
        override var state: UIGestureRecognizer.State {
            get { phase }
            set { phase = newValue }
        }
        override func location(in view: UIView?) -> CGPoint { point }
    }

    private func press(_ view: TerminalView, _ phase: UIGestureRecognizer.State, x: CGFloat, y: CGFloat) {
        let gesture = Press()
        gesture.phase = phase
        gesture.point = CGPoint(x: x, y: y)
        XCTAssertTrue(UIApplication.shared.sendAction(
            NSSelectorFromString("handleLongPress:"), to: view, from: gesture, for: nil
        ))
    }

    // A recognizer without a live touch sequence discards setTranslation.
    private final class Pan: UIPanGestureRecognizer {
        var offset = CGPoint.zero
        override func translation(in view: UIView?) -> CGPoint { offset }
        override func setTranslation(_ translation: CGPoint, in view: UIView?) { offset = translation }
    }

    private func pan(_ view: TerminalView, by points: CGFloat) {
        let gesture = Pan()
        gesture.offset.y = points
        XCTAssertTrue(UIApplication.shared.sendAction(
            NSSelectorFromString("handlePan:"), to: view, from: gesture, for: nil
        ))
    }

    func testSelectionSpansHistoryAndVisibleRowsAfterEviction() {
        let view = terminal()
        let buffer = TerminalBuffer(cols: 6, rows: 3, maxScrollbackRows: 2)
        "one\r\ntwo\r\ntri\r\nfour\r\nfive".forEach(buffer.put)
        view.apply(buffer.takeDirtySnapshot())
        pan(view, by: 300)
        let before = rendered(view)
        "\r\nsix".forEach(buffer.put)
        view.apply(buffer.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta))
        let updated = rendered(view)
        XCTAssertNotEqual(before, updated)

        press(view, .began, x: 10, y: 10)
        press(view, .changed, x: 200, y: 55)
        pan(view, by: -300)
        XCTAssertTrue(view.canPerformAction(#selector(view.copy(_:)), withSender: nil))
        XCTAssertNotEqual(rendered(view), updated)
        view.copy(nil)
        XCTAssertEqual(UIPasteboard.general.string, "two\ntri\nfour")
        XCTAssertFalse(view.canPerformAction(#selector(view.copy(_:)), withSender: nil))
        XCTAssertEqual(rendered(view), updated)

        pan(view, by: -300)
        press(view, .began, x: 200, y: 55)
        press(view, .changed, x: 10, y: 55)
        XCTAssertNotEqual(rendered(view), updated)
        view.copy(nil)
        XCTAssertEqual(UIPasteboard.general.string, "six")
    }

    func testFinishingALongPressCopiesThroughTheReleaseCellWithoutTyping() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let view = terminal()
        window.addSubview(view)
        defer { view.removeFromSuperview() }
        let buffer = TerminalBuffer(cols: 8, rows: 2)
        "first\r\nsecond".forEach(buffer.put)
        view.apply(buffer.takeDirtySnapshot())
        view.inputSink = { _ in XCTFail("Local selection must not write to the shell") }
        view.touchesBegan([Touch()], with: nil)
        press(view, .ended, x: 200, y: 100)
        XCTAssertFalse(view.canPerformAction(#selector(view.copy(_:)), withSender: nil))
        press(view, .began, x: 10, y: 10)
        press(view, .ended, x: 200, y: 100)
        XCTAssertTrue(view.canPerformAction(#selector(view.copy(_:)), withSender: nil))
        XCTAssertFalse(view.canPerformAction(#selector(view.cut(_:)), withSender: nil))
        view.copy(nil)
        XCTAssertEqual(UIPasteboard.general.string, "first\nsecond")
        XCTAssertFalse(view.canPerformAction(#selector(view.copy(_:)), withSender: nil))
    }

    func testPartialHistoryWithoutABaselineCannotScrollUntilAFullSnapshotArrives() {
        let buffer = TerminalBuffer(cols: 8, rows: 2)
        "previous\r\none\r\ntwo".forEach(buffer.put)
        _ = buffer.takeDirtySnapshot()
        "\r\nthree".forEach(buffer.put)
        let partial = buffer.takeDirtySnapshot(scrollbackMode: .delta)
        XCTAssertEqual(partial.scrollbackRows, 2)
        XCTAssertEqual(partial.scrollbackCells.count, partial.cols)
        let view = terminal()
        view.apply(partial)
        let newest = rendered(view)
        pan(view, by: 300)
        XCTAssertEqual(rendered(view), newest)
        view.apply(buffer.takeDirtySnapshot())
        pan(view, by: 300)
        XCTAssertNotEqual(rendered(view), newest)
        press(view, .began, x: 10, y: 10)
        press(view, .changed, x: 200, y: 10)
        view.copy(nil)
        XCTAssertEqual(UIPasteboard.general.string, "previous")
    }

    func testSelectionClampsOnResizeAndMouseTrackingPreventsLocalSelection() {
        let view = terminal()
        let buffer = TerminalBuffer(cols: 8, rows: 4)
        "hello\r\nsecond".forEach(buffer.put)
        buffer.setMouseTrackingMode(.normal)
        view.apply(buffer.takeDirtySnapshot())
        press(view, .began, x: 10, y: 10)
        XCTAssertFalse(view.canPerformAction(#selector(view.copy(_:)), withSender: nil))
        buffer.setMouseTrackingMode(.off)
        view.apply(buffer.takeDirtySnapshot())
        press(view, .began, x: 10, y: 10)
        press(view, .changed, x: 400, y: 140)
        buffer.resize(cols: 3, rows: 2)
        view.apply(buffer.takeDirtySnapshot())
        view.copy(nil)
        XCTAssertEqual(UIPasteboard.general.string, "hel\nsec")
        view.copy(nil)
        XCTAssertEqual(UIPasteboard.general.string, "hel\nsec")
    }

    func testRenderingSparseUpdatesMatchesAFullRepaint() {
        let buffer = TerminalBuffer(cols: 8, rows: 3)
        let delta = terminal()
        let full = terminal()
        VTParser().parse(Array("first\r\n\u{1b}[1;41mAB\u{1b}[0m!".utf8), into: buffer)
        delta.apply(buffer.takeDirtySnapshot(cellMode: .delta))
        let first = rendered(delta)
        buffer.moveCursor(row: 2, col: 1)
        buffer.put("Z")
        delta.apply(buffer.takeDirtySnapshot(cellMode: .delta))
        full.apply(buffer.takeDirtySnapshot())
        XCTAssertNotEqual(rendered(delta), first)
        XCTAssertEqual(rendered(delta), rendered(full))
        full.isDimmed = true
        XCTAssertNotEqual(rendered(delta), rendered(full))
        full.isDimmed = false
        full.theme = .night
        XCTAssertNotEqual(rendered(delta), rendered(full))
    }

    func testIncompleteFirstDeltaBuildsABlankGridOfTheNewSize() {
        let buffer = TerminalBuffer(cols: 9, rows: 3)
        _ = buffer.takeDirtySnapshot()
        buffer.moveCursor(row: 2, col: 2)
        buffer.put("x")
        let delta = terminal()
        let full = terminal()
        delta.apply(buffer.takeDirtySnapshot(cellMode: .delta))
        full.apply(buffer.takeDirtySnapshot())
        XCTAssertEqual(rendered(delta), rendered(full))
    }
}
