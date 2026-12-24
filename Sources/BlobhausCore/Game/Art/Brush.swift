import Foundation

/// Paints things where they stand in a place. `up` is height above the ground. Lengths are in columns.
struct Brush {
    private(set) var picture: Picture
    let tone: Tone
    let lens: Lens
    /// See `Calm`.
    var colorfulness = Calm.things

    init(columns: Double, rows: Double, tone: Tone, offset: Position = Position(x: 0, y: 0), zoom: Double = 1) {
        picture = Picture(columns: columns, rows: rows, background: tone.background)
        self.tone = tone
        lens = Lens(columns: columns, rows: rows, offset: offset, zoom: zoom)
    }

    private mutating func put(_ mark: Picture.Mark) { picture.add(mark.calmed(to: colorfulness)) }

    /// Paints something with more or less color than the rest.
    mutating func with(colorfulness: Double, _ paint: (inout Brush) -> Void) {
        let usual = self.colorfulness
        self.colorfulness = colorfulness
        paint(&self)
        self.colorfulness = usual
    }

    /// Puts something on top that is painted already.
    mutating func add(_ mark: Picture.Mark) { picture.add(mark) }

    /// Puts everything from another brush on top.
    mutating func add(_ other: Brush) { other.picture.marks.forEach { picture.add($0) } }

    // MARK: Letters

    /// Collects letters that nothing comes in between.
    struct Strokes {
        fileprivate(set) var letters: [Picture.Letter] = []
        let tone: Tone
        fileprivate let lens: Lens

        init(tone: Tone, lens: Lens) {
            self.tone = tone
            self.lens = lens
        }

        /// Few steps of opacity, because letters that look the same are drawn together.
        mutating func put(_ code: UInt8, x: Double, y: Double, up: Double = 0, size: Double = 1, _ color: Ink, opacity: Double = 1) {
            let spot = lens.onScreen(Position(x: x, y: y - up / 2)), opacity = (opacity * 10).rounded() / 10
            guard lens.shows(spot), opacity > 0 else { return }
            letters.append(Picture.Letter(code: code, x: spot.x, y: spot.y, size: size * lens.zoom, color: color, opacity: min(1, opacity)))
        }
    }

    mutating func letters(_ paint: (inout Strokes) -> Void) {
        var strokes = Strokes(tone: tone, lens: lens)
        paint(&strokes)
        put(.letters(strokes.letters))
    }

    /// Centered on `x`.
    mutating func write(_ text: String, x: Double, y: Double, up: Double = 0, size: Double = 1, _ color: Ink, opacity: Double = 1) {
        letters { strokes in
            let codes = Array(text.utf8)
            for (index, code) in codes.enumerated() where code != Self.space {
                strokes.put(code, x: x + (Double(index) - Double(codes.count - 1) / 2) * size, y: y, up: up, size: size, color, opacity: opacity)
            }
        }
    }

    /// Starts at `left`. For signs and bars that don't belong to a place.
    mutating func write(_ text: String, left: Double, y: Double, size: Double = 1, _ color: Ink, opacity: Double = 1) {
        write(text, x: left + Double(text.utf8.count - 1) / 2 * size, y: y, size: size, color, opacity: opacity)
    }

    /// Words with a copy behind them, dark unless told otherwise, so they can be read on top of anything.
    mutating func writeBold(_ text: String, x: Double, y: Double, up: Double = 0, size: Double = 1, _ color: Ink, on back: Ink? = nil, opacity: Double = 1) {
        for (across, down) in [(0.1, 0.06), (-0.06, 0.03)] {
            write(text, x: x + across * size, y: y + down * size, up: up, size: size, back ?? tone.shadow, opacity: opacity)
        }
        write(text, x: x, y: y, up: up, size: size, color, opacity: opacity)
    }

    static let space = UInt8(ascii: " ")

    // MARK: Shapes, lines, and light

    /// Several shapes that share one paint. Points are spots in the place.
    mutating func shapes(_ shapes: [[Position]], isSmooth: Bool = false, _ paint: Paint, opacity: Double = 1) {
        let outlines = shapes.map { Picture.Outline(points: $0.map(lens.onScreen), isSmooth: isSmooth) }
        let edges = Paint.Bounds(outlines)
        guard opacity > 0, lens.shows(edges) else { return }
        put(.shapes(outlines, paint.fill(within: edges, opacity: opacity, flash: nil)))
    }

    mutating func shape(_ points: [(Double, Double)], isSmooth: Bool = false, _ paint: Paint, opacity: Double = 1) {
        shapes([points.map { Position(x: $0.0, y: $0.1) }], isSmooth: isSmooth, paint, opacity: opacity)
    }

    mutating func ovals(_ ovals: [Oval], _ paint: Paint, opacity: Double = 1) {
        shapes(ovals.map { oval in ovalPoints(x: oval.x, y: oval.y, halfWidth: oval.halfWidth, halfHeight: oval.halfHeight).map { Position(x: $0.0, y: $0.1) } }, isSmooth: true, paint, opacity: opacity)
    }

    mutating func box(left: Double, top: Double, right: Double, bottom: Double, _ paint: Paint, opacity: Double = 1) {
        shape([(left, top), (right, top), (right, bottom), (left, bottom)], paint, opacity: opacity)
    }

    mutating func lines(_ paths: [[Position]], isSmooth: Bool = false, isClosed: Bool = false, width: Double, _ color: Ink, opacity: Double = 1) {
        let outlines = paths.map { Picture.Outline(points: $0.map(lens.onScreen), isSmooth: isSmooth) }
        guard opacity > 0, !paths.isEmpty, lens.shows(Paint.Bounds(outlines)) else { return }
        put(.lines(outlines, width: width * lens.zoom, color: color, opacity: min(1, opacity), isClosed: isClosed))
    }

    mutating func line(_ points: [(Double, Double)], isSmooth: Bool = false, isClosed: Bool = false, width: Double, _ color: Ink, opacity: Double = 1) {
        lines([points.map { Position(x: $0.0, y: $0.1) }], isSmooth: isSmooth, isClosed: isClosed, width: width, color, opacity: opacity)
    }

    /// A circle that lies on the ground.
    mutating func ring(x: Double, y: Double, radius: Double, width: Double, _ color: Ink, opacity: Double = 1) {
        line(ovalPoints(x: x, y: y, halfWidth: radius, halfHeight: radius / 2), isSmooth: true, isClosed: true, width: width, color, opacity: opacity)
    }

    mutating func glow(x: Double, y: Double, up: Double = 0, radius: Double, squash: Double = 1, _ color: Ink, _ strength: Double) {
        light(x: x, y: y - up / 2, radius: radius, squash: squash, color, strength * tone.glow)
    }

    /// The soft light around a character.
    mutating func aura(x: Double, y: Double, up: Double, radius: Double, _ color: Ink, strength: Double = 0.5) {
        with(colorfulness: Calm.outlines) { $0.glow(x: x, y: y, up: up, radius: radius, color, strength) }
    }

    /// Lies on the ground, a little to the right, because the light comes from the left.
    /// The higher something is, the smaller and lighter its shadow.
    mutating func shadow(x: Double, y: Double, up: Double = 0, halfWidth: Double, strength: Double = 1) {
        let share = 1 / (1 + max(0, up) * 0.05)
        light(x: x + halfWidth * 0.14, y: y, radius: halfWidth * 1.45 * share, squash: 0.3, tone.shadow, strength * share * tone.shade)
    }

    private mutating func light(x: Double, y: Double, radius: Double, squash: Double, _ color: Ink, _ strength: Double) {
        let middle = lens.onScreen(Position(x: x, y: y)), reach = radius * lens.zoom
        guard strength > 0.01, reach > 0, middle.x + reach > 0, middle.x - reach < lens.columns, middle.y + reach / 2 > 0, middle.y - reach / 2 < lens.rows else { return }
        put(.glow(middle: middle, radius: reach, squash: squash, color: color, strength: min(1, strength)))
    }

    // MARK: Parts that stay the same

    /// Paints inside a box as if there was no box, but only once for each name. See `Picture.Mark.stamp`.
    mutating func stamp(_ name: String, left: Double, top: Double, right: Double, bottom: Double, _ paint: (inout Brush) -> Void) {
        let zoom = lens.zoom, corner = lens.onScreen(Position(x: left, y: top))
        guard corner.x < lens.columns, corner.y < lens.rows, corner.x + (right - left) * zoom > 0, corner.y + (bottom - top) * zoom > 0 else { return }
        var inside = Brush(columns: (right - left) * zoom, rows: (bottom - top) * zoom, tone: tone, offset: Position(x: -left * zoom, y: -top * zoom), zoom: zoom)
        inside.colorfulness = colorfulness
        paint(&inside)
        picture.add(.stamp(name: "\(name) \(tone.name) \(colorfulness)", corner: corner, inside.picture))
    }

    // MARK: Things that stand up

    /// Something upright with its feet at one spot. See `Figure`.
    mutating func figure(at feet: Position, up: Double = 0, scale: Double = 1, _ paint: (inout Figure) -> Void) {
        var figure = Figure(feet: Position(x: feet.x, y: feet.y - up / 2), scale: scale, tone: tone, lens: lens, colorfulness: colorfulness)
        paint(&figure)
        figure.marks.forEach { picture.add($0) }
    }
}

extension Brush.Strokes {
    func gray(_ strength: Double) -> Ink { tone.gray(strength) }
}
