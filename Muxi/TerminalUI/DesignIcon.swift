import SwiftUI

/// The icons the design draws, kept as the SVG they are drawn with rather than
/// mapped onto the nearest SF Symbol. The gear's tooth count and the key's angle
/// are the difference between the design and something that resembles it.
///
/// From `docs/design/project/Muxi 终端.dc.html`: `viewBox="0 0 24 24" fill="none"
/// stroke="currentColor" stroke-width="2" stroke-linecap="round"`, drawn at 16.
struct DesignIcon: View {
    enum Glyph {
        case settings
        case keys

        /// Copied from the design's `<circle>` and `<path>` elements unchanged.
        var elements: [Element] {
            switch self {
            case .settings:
                return [
                    .circle(x: 12, y: 12, radius: 3.2),
                    .path("M19.4 15a1.6 1.6 0 0 0 .32 1.77l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.6 1.6 0 0 0-2.7 1.13V21a2 2 0 1 1-4 0v-.11a1.6 1.6 0 0 0-2.76-1.09l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06A1.6 1.6 0 0 0 3 15.4a2 2 0 1 1 0-4h.11A1.6 1.6 0 0 0 4.2 8.64l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06A1.6 1.6 0 0 0 9.6 3h.11a2 2 0 1 1 4 0v.11a1.6 1.6 0 0 0 2.7 1.13l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.6 1.6 0 0 0 1.13 2.7H21a2 2 0 1 1 0 4h-.11a1.6 1.6 0 0 0-1.49 1.23z")
                ]
            case .keys:
                return [
                    .circle(x: 8, y: 15, radius: 3.4),
                    .path("M10.6 12.6 20 3.2"),
                    .path("M17 6.2l2.2 2.2")
                ]
            }
        }
    }

    enum Element {
        case circle(x: CGFloat, y: CGFloat, radius: CGFloat)
        case path(String)
    }

    let glyph: Glyph
    var size: CGFloat = 16
    let color: Color

    var body: some View {
        GlyphShape(elements: glyph.elements)
            // The design strokes 2 units of a 24-unit box drawn at 16 points, so
            // the line is thinner on screen than the number in the SVG.
            .stroke(color, style: StrokeStyle(lineWidth: 2 * size / 24, lineCap: .round))
            .frame(width: size, height: size)
    }
}

/// The glyph scaled from its 24-unit box to whatever it is drawn in.
private struct GlyphShape: Shape {
    let elements: [DesignIcon.Element]

    func path(in rect: CGRect) -> Path {
        let scale = min(rect.width, rect.height) / 24
        var path = Path()
        for element in elements {
            switch element {
            case .circle(let x, let y, let radius):
                path.addEllipse(in: CGRect(
                    x: (x - radius) * scale,
                    y: (y - radius) * scale,
                    width: radius * 2 * scale,
                    height: radius * 2 * scale
                ))
            case .path(let d):
                path.addPath(SVGPath.path(d, scale: scale))
            }
        }
        return path
    }
}

/// Enough of an SVG `d` attribute to draw the design's icons: the moves, lines and
/// elliptical arcs they use, absolute and relative. An unsupported command trips an
/// assertion rather than quietly drawing something almost right.
enum SVGPath {
    static func path(_ d: String, scale: CGFloat) -> Path {
        var path = Path()
        var reader = Reader(d)
        var current = CGPoint.zero
        var subpathStart = CGPoint.zero
        var command: Character = " "

        while !reader.atEnd {
            if let letter = reader.commandLetter() {
                command = letter
            } else if command == "M" {
                // Coordinates that follow a move without a command of their own
                // are lines, which is how the key's shaft is written.
                command = "L"
            } else if command == "m" {
                command = "l"
            }

            switch command {
            case "M", "m":
                current = reader.point(relativeTo: command == "m" ? current : .zero)
                subpathStart = current
                path.move(to: current.scaled(scale))
            case "L", "l":
                current = reader.point(relativeTo: command == "l" ? current : .zero)
                path.addLine(to: current.scaled(scale))
            case "H", "h":
                current.x = reader.number() + (command == "h" ? current.x : 0)
                path.addLine(to: current.scaled(scale))
            case "V", "v":
                current.y = reader.number() + (command == "v" ? current.y : 0)
                path.addLine(to: current.scaled(scale))
            case "A", "a":
                let radiusX = reader.number()
                let radiusY = reader.number()
                let rotation = reader.number()
                let largeArc = reader.number() != 0
                let sweep = reader.number() != 0
                let end = reader.point(relativeTo: command == "a" ? current : .zero)
                addArc(
                    from: current,
                    to: end,
                    radiusX: radiusX,
                    radiusY: radiusY,
                    rotation: rotation,
                    largeArc: largeArc,
                    sweep: sweep,
                    scale: scale,
                    into: &path
                )
                current = end
            case "Z", "z":
                path.closeSubpath()
                current = subpathStart
            default:
                assertionFailure("unsupported SVG path command \(command)")
                return path
            }
        }
        return path
    }

    /// SVG states an arc by where it ends; a curve needs to know where its centre
    /// is. This is the conversion from the SVG specification (F.6.5 and F.6.6),
    /// followed by the usual approximation of the swept arc with cubic curves —
    /// one per quarter turn, which is accurate to well under half a pixel here.
    private static func addArc(
        from start: CGPoint,
        to end: CGPoint,
        radiusX: CGFloat,
        radiusY: CGFloat,
        rotation: CGFloat,
        largeArc: Bool,
        sweep: Bool,
        scale: CGFloat,
        into path: inout Path
    ) {
        var radiusX = abs(radiusX)
        var radiusY = abs(radiusY)
        guard radiusX > 0, radiusY > 0, start != end else {
            path.addLine(to: end.scaled(scale))
            return
        }

        let phi = rotation * .pi / 180
        let cosPhi = cos(phi)
        let sinPhi = sin(phi)
        let halfDeltaX = (start.x - end.x) / 2
        let halfDeltaY = (start.y - end.y) / 2
        let x1 = cosPhi * halfDeltaX + sinPhi * halfDeltaY
        let y1 = -sinPhi * halfDeltaX + cosPhi * halfDeltaY

        // F.6.6: radii too small to reach the end point are grown until they do.
        let lambda = (x1 * x1) / (radiusX * radiusX) + (y1 * y1) / (radiusY * radiusY)
        if lambda > 1 {
            radiusX *= sqrt(lambda)
            radiusY *= sqrt(lambda)
        }

        let numerator = max(
            0,
            radiusX * radiusX * radiusY * radiusY
                - radiusX * radiusX * y1 * y1
                - radiusY * radiusY * x1 * x1
        )
        let denominator = radiusX * radiusX * y1 * y1 + radiusY * radiusY * x1 * x1
        var coefficient = sqrt(numerator / denominator)
        if largeArc == sweep { coefficient = -coefficient }
        let centreX1 = coefficient * radiusX * y1 / radiusY
        let centreY1 = -coefficient * radiusY * x1 / radiusX
        let centre = CGPoint(
            x: cosPhi * centreX1 - sinPhi * centreY1 + (start.x + end.x) / 2,
            y: sinPhi * centreX1 + cosPhi * centreY1 + (start.y + end.y) / 2
        )

        let theta = atan2((y1 - centreY1) / radiusY, (x1 - centreX1) / radiusX)
        var delta = atan2((-y1 - centreY1) / radiusY, (-x1 - centreX1) / radiusX) - theta
        if !sweep, delta > 0 { delta -= 2 * .pi }
        if sweep, delta < 0 { delta += 2 * .pi }

        let segments = max(1, Int(ceil(abs(delta) / (.pi / 2))))
        let step = delta / CGFloat(segments)
        let handle = 4.0 / 3.0 * tan(step / 4)
        var angle = theta
        for _ in 0..<segments {
            let next = angle + step
            let from = onArc(centre, radiusX, radiusY, cosPhi, sinPhi, angle)
            let to = onArc(centre, radiusX, radiusY, cosPhi, sinPhi, next)
            let fromSlope = arcSlope(radiusX, radiusY, cosPhi, sinPhi, angle)
            let toSlope = arcSlope(radiusX, radiusY, cosPhi, sinPhi, next)
            path.addCurve(
                to: to.scaled(scale),
                control1: CGPoint(
                    x: from.x + handle * fromSlope.x,
                    y: from.y + handle * fromSlope.y
                ).scaled(scale),
                control2: CGPoint(
                    x: to.x - handle * toSlope.x,
                    y: to.y - handle * toSlope.y
                ).scaled(scale)
            )
            angle = next
        }
    }

    private static func onArc(
        _ centre: CGPoint,
        _ radiusX: CGFloat,
        _ radiusY: CGFloat,
        _ cosPhi: CGFloat,
        _ sinPhi: CGFloat,
        _ angle: CGFloat
    ) -> CGPoint {
        CGPoint(
            x: centre.x + radiusX * cosPhi * cos(angle) - radiusY * sinPhi * sin(angle),
            y: centre.y + radiusX * sinPhi * cos(angle) + radiusY * cosPhi * sin(angle)
        )
    }

    private static func arcSlope(
        _ radiusX: CGFloat,
        _ radiusY: CGFloat,
        _ cosPhi: CGFloat,
        _ sinPhi: CGFloat,
        _ angle: CGFloat
    ) -> CGPoint {
        CGPoint(
            x: -radiusX * cosPhi * sin(angle) - radiusY * sinPhi * cos(angle),
            y: -radiusX * sinPhi * sin(angle) + radiusY * cosPhi * cos(angle)
        )
    }

    /// Walks the `d` string. SVG separates numbers by whitespace, by a comma, or by
    /// nothing at all when the sign or the decimal point already says a new one has
    /// started — `l-.06-.06` is two numbers.
    private struct Reader {
        private let characters: [Character]
        private var index = 0

        init(_ text: String) {
            characters = Array(text)
        }

        var atEnd: Bool {
            var probe = index
            while probe < characters.count, characters[probe].isSeparator {
                probe += 1
            }
            return probe >= characters.count
        }

        mutating func commandLetter() -> Character? {
            skipSeparators()
            guard index < characters.count, characters[index].isLetter else { return nil }
            defer { index += 1 }
            return characters[index]
        }

        mutating func number() -> CGFloat {
            skipSeparators()
            var text = ""
            if index < characters.count, characters[index] == "-" || characters[index] == "+" {
                text.append(characters[index])
                index += 1
            }
            var sawPoint = false
            while index < characters.count {
                let character = characters[index]
                if character.isNumber {
                    text.append(character)
                } else if character == ".", !sawPoint {
                    sawPoint = true
                    text.append(character)
                } else {
                    break
                }
                index += 1
            }
            return CGFloat(Double(text) ?? 0)
        }

        mutating func point(relativeTo origin: CGPoint) -> CGPoint {
            let x = number()
            let y = number()
            return CGPoint(x: origin.x + x, y: origin.y + y)
        }

        private mutating func skipSeparators() {
            while index < characters.count, characters[index].isSeparator {
                index += 1
            }
        }
    }
}

private extension Character {
    var isSeparator: Bool {
        self == " " || self == "," || self == "\n" || self == "\t" || self == "\r"
    }
}

private extension CGPoint {
    func scaled(_ scale: CGFloat) -> CGPoint {
        CGPoint(x: x * scale, y: y * scale)
    }
}
