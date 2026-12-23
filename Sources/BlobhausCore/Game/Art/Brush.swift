import Foundation

/// Paints things where they stand in a place. `up` is height above the ground. Lengths are in columns.
struct Brush {
    private(set) var picture: Picture
    let tone: Tone
    private let offset: Position
    private let zoom: Double

    init(columns: Double, rows: Double, tone: Tone, offset: Position = Position(x: 0, y: 0), zoom: Double = 1) {
        picture = Picture(columns: columns, rows: rows, background: tone.background)
        self.tone = tone
        self.offset = offset
        self.zoom = zoom
    }

    private func onScreen(_ x: Double, _ y: Double) -> Position { Position(x: x * zoom + offset.x, y: y * zoom + offset.y) }

    // MARK: Letters

    /// Collects letters that nothing comes in between.
    struct Strokes {
        fileprivate var letters: [Picture.Letter] = []
        fileprivate let brush: Brush

        var tone: Tone { brush.tone }

        mutating func put(_ code: UInt8, x: Double, y: Double, up: Double = 0, size: Double = 1, _ color: Ink) {
            let spot = brush.onScreen(x, y - up / 2)
            guard spot.x > -1, spot.x < brush.picture.columns + 1, spot.y > -1, spot.y < brush.picture.rows + 1 else { return }
            letters.append(Picture.Letter(code: code, x: spot.x, y: spot.y, size: size * brush.zoom, color: color))
        }
    }

    mutating func letters(_ paint: (inout Strokes) -> Void) {
        var strokes = Strokes(brush: self)
        paint(&strokes)
        picture.add(strokes.letters)
    }

    /// Centered on `x`.
    mutating func write(_ text: String, x: Double, y: Double, up: Double = 0, size: Double = 1, _ color: Ink) {
        letters { strokes in
            let codes = Array(text.utf8)
            for (index, code) in codes.enumerated() where code != Self.space {
                strokes.put(code, x: x + (Double(index) - Double(codes.count - 1) / 2) * size, y: y, up: up, size: size, color)
            }
        }
    }

    /// Starts at `left`. For signs and bars that don't belong to a place.
    mutating func write(_ text: String, left: Double, y: Double, size: Double = 1, _ color: Ink) {
        write(text, x: left + Double(text.utf8.count - 1) / 2 * size, y: y, size: size, color)
    }

    static let space = UInt8(ascii: " ")

    // MARK: Shapes and light

    /// Hides what is behind. Without a color it looks like the ground.
    mutating func fill(_ corners: [Position], _ color: Ink? = nil) {
        picture.add(.shape(corners: corners.map { onScreen($0.x, $0.y) }, fill: color ?? tone.background))
    }

    /// `tilt` raises the right side by that share of the width.
    mutating func fillOval(x: Double, y: Double, up: Double, halfWidth: Double, halfHeight: Double, tilt: Double = 0, _ color: Ink? = nil) {
        let corners = (0..<20).map { step -> Position in
            let angle = Double(step) / 20 * 2 * .pi
            let across = cos(angle) * halfWidth
            return Position(x: x + across, y: y - (up + across * tilt + sin(angle) * halfHeight) / 2)
        }
        fill(corners, color)
    }

    mutating func glow(x: Double, y: Double, up: Double = 0, radius: Double, _ color: Ink, _ strength: Double) {
        picture.add(.glow(middle: onScreen(x, y - up / 2), radius: radius * zoom, color: color, strength: strength * tone.glow))
    }
}
