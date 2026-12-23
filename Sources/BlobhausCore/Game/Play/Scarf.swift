/// The hero's scarf: a string of points that trail behind the first one.
struct Scarf: Sendable {
    private static let gap = 1.5

    /// In columns, with height above the ground included, so it can hang and fly.
    struct Knot: Sendable {
        var x: Double
        var y: Double
        fileprivate var lastX: Double
        fileprivate var lastY: Double
    }

    private(set) var knots: [Knot]

    init(at neck: Position) {
        knots = (0..<9).map { index in
            let x = neck.x - Double(index) * Self.gap, y = neck.y * 2
            return Knot(x: x, y: y, lastX: x, lastY: y)
        }
    }

    mutating func follow(_ neck: Position, wind: Double, seconds: Double) {
        for index in knots.indices.dropFirst() {
            var knot = knots[index]
            let driftX = (knot.x - knot.lastX) * 0.9, driftY = (knot.y - knot.lastY) * 0.9
            knot.lastX = knot.x
            knot.lastY = knot.y
            knot.x += driftX + wind * seconds * seconds * 60
            knot.y += driftY + 30 * seconds * seconds
            knots[index] = knot
        }
        knots[0].x = neck.x
        knots[0].y = neck.y * 2
        for index in knots.indices.dropFirst() {
            let ahead = knots[index - 1]
            let x = knots[index].x - ahead.x, y = knots[index].y - ahead.y
            let distance = max(0.01, (x * x + y * y).squareRoot())
            knots[index].x = ahead.x + x / distance * Self.gap
            knots[index].y = ahead.y + y / distance * Self.gap
        }
    }
}
