import Foundation

/// From a spot in a place to the spot where you see it.
struct Lens: Sendable {
    let columns: Double
    let rows: Double
    var offset = Position(x: 0, y: 0)
    var zoom = 1.0

    func onScreen(_ spot: Position) -> Position { Position(x: spot.x * zoom + offset.x, y: spot.y * zoom + offset.y) }

    func shows(_ spot: Position) -> Bool { spot.x > -1 && spot.x < columns + 1 && spot.y > -1 && spot.y < rows + 1 }

    func shows(_ edges: Paint.Bounds) -> Bool { edges.right > 0 && edges.left < columns && edges.bottom > 0 && edges.top < rows }
}

struct Oval {
    let x: Double, y: Double, halfWidth: Double, halfHeight: Double
}

/// Points around an oval. Curves cut their corners a little, so the points sit a little outside of it.
func ovalPoints(x: Double, y: Double, halfWidth: Double, halfHeight: Double, turned angle: Double = 0) -> [(Double, Double)] {
    let count = 12, reach = 1.035
    return (0..<count).map { step in
        let turn = Double(step) / Double(count) * 2 * .pi
        let across = cos(turn) * halfWidth * reach, up = sin(turn) * halfHeight * reach
        guard angle != 0 else { return (x + across, y + up) }
        return (x + across * cos(angle) - up * sin(angle), y + across * sin(angle) + up * cos(angle))
    }
}
