import BlobhausCore

/// Turns a picture into a row of numbers that Web/painter.js reads in the same order.
/// Backdrops and stamps never change, so each is written once and afterwards only named by its number.
struct PictureWriter {
    var numbers: ContiguousArray<Float> = []
    private var backdrops: [String: Int] = [:]
    private var stamps: [String: Int] = [:]

    private enum Kind: Float { case letters, shapes, lines, glow, stamp }
    private enum FillKind: Float { case flat, fade, round }

    mutating func write(_ frame: PictureFrame) {
        numbers.removeAll(keepingCapacity: true)
        put(frame.offset.x, frame.offset.y, frame.zoom)
        let (name, isNew) = Self.number(of: frame.backdropName, in: &backdrops)
        put(Double(name), isNew ? 1 : 0)
        if isNew { write(frame.backdrop) }
        write(frame.front)
    }

    private static func number(of name: String, in known: inout [String: Int]) -> (Int, isNew: Bool) {
        if let number = known[name] { return (number, false) }
        known[name] = known.count
        return (known.count - 1, true)
    }

    private mutating func put(_ values: Double...) { for value in values { numbers.append(Float(value)) } }
    private mutating func put(_ color: Ink) { numbers.append(Float(Int(color.red) << 16 | Int(color.green) << 8 | Int(color.blue))) }

    /// Starts with its own length, so the page can keep it without understanding it first.
    private mutating func write(_ picture: Picture) {
        let start = numbers.count
        put(0, picture.columns, picture.rows)
        put(picture.background)
        for mark in picture.marks { write(mark) }
        numbers[start] = Float(numbers.count - start)
    }

    private mutating func write(_ mark: Picture.Mark) {
        switch mark {
        case .letters(let letters):
            numbers.append(Kind.letters.rawValue)
            put(Double(letters.count))
            for letter in letters {
                put(Double(letter.code), letter.x, letter.y, letter.size, letter.opacity)
                put(letter.color)
            }
        case .shapes(let outlines, let fill):
            numbers.append(Kind.shapes.rawValue)
            write(fill)
            write(outlines)
        case .lines(let outlines, let width, let color, let opacity, let isClosed):
            numbers.append(Kind.lines.rawValue)
            put(width, opacity, isClosed ? 1 : 0)
            put(color)
            write(outlines)
        case .glow(let middle, let radius, let squash, let color, let strength):
            numbers.append(Kind.glow.rawValue)
            put(middle.x, middle.y, radius, squash, strength)
            put(color)
        case .stamp(let name, let corner, let picture):
            numbers.append(Kind.stamp.rawValue)
            let (number, isNew) = Self.number(of: "\(name) \(picture.columns)", in: &stamps)
            put(Double(number), corner.x, corner.y, isNew ? 1 : 0)
            if isNew { write(picture) }
        }
    }

    private mutating func write(_ fill: Picture.Fill) {
        switch fill {
        case .flat(let color, let opacity):
            numbers.append(FillKind.flat.rawValue)
            put(opacity)
            put(color)
        case .fade(let stops, let start, let end):
            numbers.append(FillKind.fade.rawValue)
            put(start.x, start.y, end.x, end.y)
            write(stops)
        case .round(let stops, let middle, let radius, let squash):
            numbers.append(FillKind.round.rawValue)
            put(middle.x, middle.y, radius, squash)
            write(stops)
        }
    }

    private mutating func write(_ stops: [Picture.Stop]) {
        put(Double(stops.count))
        for stop in stops {
            put(stop.opacity, stop.share)
            put(stop.color)
        }
    }

    private mutating func write(_ outlines: [Picture.Outline]) {
        put(Double(outlines.count))
        for outline in outlines {
            put(outline.isSmooth ? 1 : 0, Double(outline.points.count))
            for point in outline.points { put(point.x, point.y) }
        }
    }
}
