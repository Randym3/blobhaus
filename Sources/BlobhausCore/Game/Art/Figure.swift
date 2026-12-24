import Foundation

/// A drawing that stands up. Its points are measured from its feet: how far to the right, and how high, in columns.
struct Figure {
    let feet: Position
    let scale: Double
    let tone: Tone
    fileprivate let lens: Lens
    private(set) var marks: [Picture.Mark] = []
    /// See `Calm`.
    var colorfulness: Double

    /// How far to the right it leans at a height.
    var bend: (Double) -> Double = { _ in 0 }
    /// Above 1 is tall and thin, below 1 is flat and wide.
    var stretch = 1.0
    /// From 0, invisible, to 1, solid.
    var opacity = 1.0
    /// Everything turns to this for a moment.
    var flash: Ink?
    /// The dark line around every part. It is what makes the parts look solid.
    var edge: Ink

    /// Set for characters: the color of the line around every part. The parts themselves are dark and almost gray.
    private(set) var outline: Ink?

    init(feet: Position, scale: Double, tone: Tone, lens: Lens, colorfulness: Double) {
        self.colorfulness = colorfulness
        self.feet = feet
        self.scale = scale
        self.tone = tone
        self.lens = lens
        edge = tone.edge
    }

    /// From here on, color is only in the outlines.
    mutating func drawAsOutline(_ color: Ink) {
        outline = color
        colorfulness = Calm.bodies
    }

    private mutating func put(_ mark: Picture.Mark) { marks.append(mark.calmed(to: colorfulness)) }

    /// The line around a part, a flat one or a bar.
    private mutating func putEdge(_ outlines: [Picture.Outline], width: Double, isClosed: Bool) {
        let line = Picture.Mark.lines(outlines, width: width * scale * lens.zoom, color: seen(outline ?? edge), opacity: opacity, isClosed: isClosed)
        marks.append(line.calmed(to: outline == nil ? colorfulness : Calm.outlines))
    }

    private func seen(_ color: Ink) -> Ink { flash.map { color.mixed(with: $0, 0.75) } ?? color }

    func spot(_ across: Double, _ up: Double) -> Position {
        let up = up * stretch
        return lens.onScreen(Position(x: feet.x + (across / max(0.75, stretch).squareRoot() + bend(up)) * scale, y: feet.y - up * scale / 2))
    }

    /// `weight` is the width of the dark line around it.
    mutating func shape(_ points: [(Double, Double)], isSmooth: Bool = false, _ paint: Paint, weight: Double = 0.45) {
        shapes([points], isSmooth: isSmooth, paint, weight: weight)
    }

    mutating func shapes(_ shapes: [[(Double, Double)]], isSmooth: Bool = false, _ paint: Paint, weight: Double = 0) {
        let outlines = shapes.map { points in Picture.Outline(points: points.map { spot($0.0, $0.1) }, isSmooth: isSmooth) }
        let edges = Paint.Bounds(outlines)
        guard opacity > 0.02, lens.shows(edges) else { return }
        // Underneath, so only the outer half of the line shows.
        if weight > 0 { putEdge(outlines, width: weight * 2, isClosed: true) }
        // Bodies are darker than the light of their outline.
        let shade = outline != nil && weight > 0 ? 0.35 : 0
        put(.shapes(outlines, paint.shaded(shade).fill(within: edges, opacity: opacity, flash: flash)))
    }

    mutating func oval(_ x: Double, _ up: Double, _ halfWidth: Double, _ halfHeight: Double, turned angle: Double = 0, _ paint: Paint, weight: Double = 0.45) {
        shape(ovalPoints(x: x, y: up, halfWidth: halfWidth, halfHeight: halfHeight, turned: angle), isSmooth: true, paint, weight: weight)
    }

    /// With corners cut off by `corner`.
    mutating func box(_ left: Double, _ bottom: Double, _ right: Double, _ top: Double, corner: Double = 0, _ paint: Paint, weight: Double = 0.45) {
        guard corner > 0 else { return shape([(left, bottom), (right, bottom), (right, top), (left, top)], paint, weight: weight) }
        shape([
            (left + corner, bottom), (right - corner, bottom), (right, bottom + corner), (right, top - corner),
            (right - corner, top), (left + corner, top), (left, top - corner), (left, bottom + corner),
        ], paint, weight: weight)
    }

    mutating func line(_ points: [(Double, Double)], isSmooth: Bool = false, isClosed: Bool = false, width: Double, _ color: Ink, opacity share: Double = 1) {
        lines([points], isSmooth: isSmooth, isClosed: isClosed, width: width, color, opacity: share)
    }

    mutating func lines(_ paths: [[(Double, Double)]], isSmooth: Bool = false, isClosed: Bool = false, width: Double, _ color: Ink, opacity share: Double = 1) {
        let outlines = paths.map { points in Picture.Outline(points: points.map { spot($0.0, $0.1) }, isSmooth: isSmooth) }
        guard opacity * share > 0.02, lens.shows(Paint.Bounds(outlines)) else { return }
        put(.lines(outlines, width: width * scale * lens.zoom, color: seen(color), opacity: min(1, opacity * share), isClosed: isClosed))
    }

    /// The outline of a thick line that is drawn on top of it next.
    mutating func contour(_ points: [(Double, Double)], isSmooth: Bool, isClosed: Bool = false, width: Double) {
        putEdge([Picture.Outline(points: points.map { spot($0.0, $0.1) }, isSmooth: isSmooth)], width: width, isClosed: isClosed)
    }

    /// A round bar, such as a leg or a pipe: dark at the edge, with light along the top.
    mutating func bar(_ points: [(Double, Double)], isSmooth: Bool = true, width: Double, _ color: Ink, weight: Double = 0.4) {
        contour(points, isSmooth: isSmooth, width: width + weight * 2)
        line(points, isSmooth: isSmooth, width: width, color.shaded(0.18))
        line(points.map { ($0.0 - width * 0.1, $0.1 + width * 0.18) }, isSmooth: isSmooth, width: width * 0.32, color.lit(0.35))
    }

    mutating func glow(_ x: Double, _ up: Double, radius: Double, _ color: Ink, _ strength: Double) {
        let middle = spot(x, up)
        let light = Picture.Mark.glow(middle: middle, radius: radius * scale * lens.zoom, squash: 1, color: color, strength: min(1, strength * tone.glow * opacity))
        marks.append(light.calmed(to: outline == nil ? colorfulness : Calm.outlines))
    }

    /// Centered on `x`.
    mutating func write(_ text: String, _ x: Double, _ up: Double, size: Double = 1, _ color: Ink, opacity share: Double = 1) {
        let codes = Array(text.utf8)
        put(codes.enumerated().compactMap { index, code in
            code == Brush.space ? nil : (code, x + (Double(index) - Double(codes.count - 1) / 2) * size, up)
        }, size: size, color, opacity: share)
    }

    mutating func put(_ letters: [(code: UInt8, x: Double, up: Double)], size: Double, _ color: Ink, opacity share: Double = 1) {
        let opacity = (opacity * share * 10).rounded() / 10
        guard opacity > 0 else { return }
        let color = seen(color)
        let visible = letters.map { letter -> Picture.Letter in
            let spot = spot(letter.x, letter.up)
            return Picture.Letter(code: letter.code, x: spot.x, y: spot.y, size: size * scale * lens.zoom, color: color, opacity: min(1, opacity))
        }.filter { lens.shows(Position(x: $0.x, y: $0.y)) }
        put(.letters(visible))
    }

    /// Eyes keep their color, also in a gray body.
    mutating func withColor(_ paint: (inout Figure) -> Void) {
        let usual = colorfulness
        colorfulness = max(usual, Calm.things)
        paint(&self)
        colorfulness = usual
    }

    /// A glowing eye in a dark socket. Angry ones slant toward the nose, which is at `x` 0 unless told otherwise.
    mutating func eye(_ x: Double, _ up: Double, size: Double = 1, _ color: Ink, isAngry: Bool = false, slant: Double? = nil) {
        let turn = slant ?? (isAngry ? (x < 0 ? -0.5 : 0.5) : 0)
        let tall = isAngry ? 0.72 : 1.25
        oval(x, up, 1.35 * size, tall * 1.35 * size, turned: turn, .flat(edge), weight: 0)
        withColor { $0.oval(x, up, 0.95 * size, tall * 0.95 * size, turned: turn, .down(color.lit(0.35), color), weight: 0) }
        oval(x - 0.28 * size, up + 0.36 * tall * size, 0.26 * size, 0.26 * size, .flat(.white, 0.9), weight: 0)
    }

    /// A mouth full of teeth.
    mutating func teeth(_ left: Double, _ right: Double, top: Double, depth: Double, count: Int, _ color: Ink) {
        shape([(left, top), (right, top), (right - depth * 0.9, top - depth), (left + depth * 0.9, top - depth)], .down(Ink(0x2A0A12), Ink(0x0A0306)), weight: 0.35)
        let width = (right - left - depth * 0.4) / Double(count), start = left + depth * 0.2
        shapes((0..<count).map { index in
            let x = start + Double(index) * width
            return [(x, top), (x + width, top), (x + width / 2, top - depth * 0.62)]
        } + (0..<max(1, count - 3)).map { index in
            let x = start + Double(index + 1) * width + width / 2
            return [(x, top - depth), (x + width, top - depth), (x + width / 2, top - depth * 0.45)]
        }, .flat(color))
    }
}
