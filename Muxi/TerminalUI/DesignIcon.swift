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
        case sessions
        case snippets
        case files
        case file
        case download
        case upload
        case run

        /// Copied from the design's `<rect>`, `<circle>` and `<path>` elements
        /// unchanged.
        var elements: [Element] {
            switch self {
            case .sessions:
                return [
                    .roundedRect(x: 2.5, y: 4, width: 19, height: 16, radius: 3.6),
                    .path("M7 9.5l3 2.5-3 2.5"),
                    .path("M12.5 15h4.5")
                ]
            case .snippets:
                return [
                    .path("M9.5 4.5H6.5v15h3"),
                    .path("M14.5 4.5h3v15h-3")
                ]
            case .files:
                return [
                    .path("M3.5 18.5v-12h5.5l2 2.5h9.5v9.5z")
                ]
            case .settings:
                // An aperture, not a cog: two rings and four ticks. The design's
                // `<line>` elements are written as one-segment paths because a
                // line is what they draw and the parser already reads that.
                return [
                    .circle(x: 12, y: 12, radius: 2.1),
                    .circle(x: 12, y: 12, radius: 7.2),
                    .path("M12 2.4V4.8"),
                    .path("M12 19.2V21.6"),
                    .path("M2.4 12H4.8"),
                    .path("M19.2 12H21.6")
                ]
            // A directory row wears the same folder the Files tab does, which is
            // why there is no glyph of its own for one.
            case .file:
                return [
                    .path("M6 3.5h7.5l4 4v13H6z"),
                    .path("M13.5 3.5v4h4")
                ]
            case .download:
                return [
                    .path("M12 4v12"),
                    .path("M7.5 11.5 12 16l4.5-4.5")
                ]
            case .upload:
                return [
                    .path("M12 16V4"),
                    .path("M7.5 8.5 12 4l4.5 4.5"),
                    .path("M4 16.5v1.9A1.6 1.6 0 0 0 5.6 20h12.8a1.6 1.6 0 0 0 1.6-1.6v-1.9")
                ]
            // The one glyph the design fills rather than strokes.
            case .run:
                return [
                    .path("M7 4.5 19.5 12 7 19.5z")
                ]
            case .keys:
                return [
                    .circle(x: 8, y: 15, radius: 3.4),
                    .path("M10.6 12.6 20 3.2"),
                    .path("M17 6.2l2.2 2.2")
                ]
            }
        }

        /// `fill="currentColor"` in the design, where everything else is stroked.
        var isFilled: Bool { self == .run }
    }

    enum Element {
        case circle(x: CGFloat, y: CGFloat, radius: CGFloat)
        case roundedRect(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, radius: CGFloat)
        case path(String)
    }

    let glyph: Glyph
    var size: CGFloat = 16
    /// In the design's own units. The tab bar draws its glyphs at 1.9.
    var strokeWidth: CGFloat = 2
    let color: Color

    var body: some View {
        Group {
            if glyph.isFilled {
                GlyphShape(elements: glyph.elements).fill(color)
            } else {
                // The design strokes its units of a 24-unit box drawn at 16 points,
                // so the line is thinner on screen than the number in the SVG.
                GlyphShape(elements: glyph.elements)
                    .stroke(color, style: StrokeStyle(lineWidth: strokeWidth * size / 24, lineCap: .round, lineJoin: .round))
            }
        }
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
            case .roundedRect(let x, let y, let width, let height, let radius):
                path.addRoundedRect(
                    in: CGRect(x: x * scale, y: y * scale, width: width * scale, height: height * scale),
                    cornerSize: CGSize(width: radius * scale, height: radius * scale),
                    style: .continuous
                )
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
