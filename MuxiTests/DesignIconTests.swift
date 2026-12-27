import SwiftUI
import XCTest
@testable import Muxi

final class DesignIconTests: XCTestCase {
    func testRelativeLinesReuseTheMoveOriginAfterClosingASubpath() {
        let path = SVGPath.path("m1,2 3,0 v+4 H1 z m2 0 h3 V1 \n", scale: 2)
        XCTAssertEqual(path.boundingRect, CGRect(x: 2, y: 2, width: 10, height: 10))
        XCTAssertEqual(path.currentPoint, CGPoint(x: 12, y: 2))
    }

    func testZeroRadiusBecomesALineAndSmallRadiiGrowToFitBothEndpoints() {
        let line = SVGPath.path("M1 2 a0 6 0 0 1 4 5", scale: 2)
        XCTAssertEqual(line.boundingRect, CGRect(x: 2, y: 4, width: 8, height: 10))
        let arc = SVGPath.path("M0 0 a1 1 0 0 1 10 0", scale: 2)
        XCTAssertEqual(arc.boundingRect.width, 20, accuracy: 0.01)
        XCTAssertEqual(arc.boundingRect.minY, -10, accuracy: 0.01)
        let large = SVGPath.path("M0 0 A5 5 0 1 1 5 0", scale: 1)
        XCTAssertGreaterThan(large.boundingRect.height, 9)
        XCTAssertEqual(large.currentPoint?.x ?? 0, 5, accuracy: 0.01)
    }

    /// The arc conversion is the only part of the parser that can be wrong without
    /// looking wrong. A half circle from (0,0) to (10,0) sweeping the positive
    /// direction has to bulge to y = -5 — the wrong sweep sign puts it at +5, which
    /// is still a plausible-looking icon.
    func testAnArcSweepsTheSideTheFlagAsksFor() {
        let bounds = SVGPath.path("M0 0A5 5 0 0 1 10 0", scale: 1).boundingRect

        XCTAssertEqual(bounds.minX, 0, accuracy: 0.01)
        XCTAssertEqual(bounds.maxX, 10, accuracy: 0.01)
        XCTAssertEqual(bounds.minY, -5, accuracy: 0.01)
        XCTAssertEqual(bounds.maxY, 0, accuracy: 0.01)

        let mirrored = SVGPath.path("M0 0A5 5 0 0 0 10 0", scale: 1).boundingRect
        XCTAssertEqual(mirrored.minY, 0, accuracy: 0.01)
        XCTAssertEqual(mirrored.maxY, 5, accuracy: 0.01)
    }

    /// Coordinates that follow a move with no command of their own are lines. The
    /// key's shaft is written that way, and reading them as a second move would
    /// draw nothing at all.
    func testCoordinatesAfterAMoveAreLines() {
        let bounds = SVGPath.path("M10.6 12.6 20 3.2", scale: 1).boundingRect

        XCTAssertEqual(bounds.minX, 10.6, accuracy: 0.01)
        XCTAssertEqual(bounds.maxX, 20, accuracy: 0.01)
        XCTAssertEqual(bounds.height, 9.4, accuracy: 0.01)
    }

    /// Numbers run together when the sign or the point already says a new one has
    /// started: `l-.06-.06` is two of them, not one.
    func testNumbersRunTogetherAreReadApart() {
        let bounds = SVGPath.path("M1 1l-.06-.06", scale: 1).boundingRect

        XCTAssertEqual(bounds.minX, 0.94, accuracy: 0.001)
        XCTAssertEqual(bounds.minY, 0.94, accuracy: 0.001)
    }

    /// Every glyph is drawn inside the box the design gives it, and fills it. An
    /// arc that came out inverted lands outside; a command silently dropped leaves
    /// the shape short.
    func testEachGlyphFillsItsBox() {
        for glyph in [DesignIcon.Glyph.settings, .keys] {
            var path = Path()
            for element in glyph.elements {
                guard case .path(let d) = element else { continue }
                path.addPath(SVGPath.path(d, scale: 1))
            }
            let bounds = path.boundingRect

            XCTAssertGreaterThanOrEqual(bounds.minX, -0.01, "\(glyph) escapes the box")
            XCTAssertGreaterThanOrEqual(bounds.minY, -0.01, "\(glyph) escapes the box")
            XCTAssertLessThanOrEqual(bounds.maxX, 24.01, "\(glyph) escapes the box")
            XCTAssertLessThanOrEqual(bounds.maxY, 24.01, "\(glyph) escapes the box")
            XCTAssertGreaterThan(bounds.width, 9, "\(glyph) is missing part of itself")
            XCTAssertGreaterThan(bounds.height, 9, "\(glyph) is missing part of itself")
        }
    }
}
