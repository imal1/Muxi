import UIKit
import XCTest
@testable import Muxi

/// The renderer draws `unconfirmed` cells in the theme's predict colour. Nothing
/// produces the flag yet — under SSH there is no acknowledgement to clear it with
/// — so the test drives real output through the transport double and then flags
/// what came back, which is what a producer would do.
@MainActor
final class UnconfirmedRenderingTests: XCTestCase {
    func testUnconfirmedCellsDrawInPredictAndRevertWhenTheFlagClears() async {
        for (name, theme) in [("paper", TerminalTheme.paper), ("night", TerminalTheme.night)] {
            let transport = FakeTransport()
            let session = TerminalSession(profile: .test(), makeTransport: { transport })
            let view = TerminalView(frame: CGRect(x: 0, y: 0, width: 240, height: 80))
            view.theme = theme
            session.attach(view)
            await session.connect()
            // A session that is not connected draws dimmed, which blends every
            // colour on screen with the paper and would leave nothing to match.
            transport.emit(.connected)
            await settle { session.state == .connected }

            // Full blocks, so a pixel inside a glyph is the foreground colour
            // itself rather than an antialiased blend of it.
            transport.emit(.data(Array("███".utf8)))
            await settle { view.snapshot.cells.contains { !$0.isBlank } }

            XCTAssertGreaterThan(pixels(matching: theme.foreground, in: view), 0, "\(name): nothing was drawn")
            XCTAssertEqual(pixels(matching: theme.predict, in: view), 0, "\(name): predicted before the flag was set")

            view.apply(flagged(view.snapshot, unconfirmed: true))

            XCTAssertGreaterThan(pixels(matching: theme.predict, in: view), 0, "\(name): the flag did not reach the drawing")
            XCTAssertEqual(pixels(matching: theme.foreground, in: view), 0, "\(name): confirmed text survived the flag")

            view.apply(flagged(view.snapshot, unconfirmed: false))

            XCTAssertGreaterThan(pixels(matching: theme.foreground, in: view), 0, "\(name): clearing the flag did not restore the colour")
            XCTAssertEqual(pixels(matching: theme.predict, in: view), 0, "\(name): a cached colour outlived the flag")
        }
    }

    private func flagged(_ snapshot: TerminalSnapshot, unconfirmed: Bool) -> TerminalSnapshot {
        var snapshot = snapshot
        for index in snapshot.cells.indices {
            snapshot.cells[index].unconfirmed = unconfirmed
        }
        return snapshot
    }

    /// Draws the view and counts the pixels that are exactly this colour. Counting
    /// rather than sampling one point keeps the test off the cell geometry, which
    /// depends on the font the device happens to have.
    private func pixels(matching color: UIColor, in view: TerminalView) -> Int {
        view.setNeedsDisplay()
        view.layer.displayIfNeeded()
        let width = Int(view.bounds.width)
        let height = Int(view.bounds.height)
        var buffer = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(
            data: &buffer,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            XCTFail("could not make a bitmap to draw into")
            return 0
        }
        view.layer.render(in: context)

        let target = bytes(of: color)
        var count = 0
        for pixel in stride(from: 0, to: buffer.count, by: 4) where Array(buffer[pixel..<(pixel + 3)]) == target {
            count += 1
        }
        return count
    }

    private func bytes(of color: UIColor) -> [UInt8] {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return [red, green, blue].map { UInt8(($0 * 255).rounded()) }
    }

    private func settle(
        _ condition: @escaping () -> Bool,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async {
        for _ in 0..<2000 {
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(1))
        }
        XCTFail("condition never became true", file: file, line: line)
    }
}
