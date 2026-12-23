/// Something solid to hide behind. It stops everything that flies.
struct Cover: Identifiable, Equatable, Sendable {
    enum Kind: Sendable { case boulder, crate, server }

    let id: Int
    let kind: Kind
    let position: Position

    /// How much ground it takes up, in columns.
    var radius: Double { kind == .boulder ? 8 : 6.5 }
}

/// Shallow water. Everyone can wade through it.
struct Pool: Sendable {
    let middle: Position
    /// In columns.
    let halfWidth: Double

    func contains(_ position: Position) -> Bool { middle.distance(to: position) < halfWidth }
}

extension Place {
    /// Always with room to walk around, also along the edge of the field.
    var covers: [Cover] {
        let spots: [(Cover.Kind, x: Double, y: Double)]
        switch self {
        case .backlogFields:
            spots = [(.crate, 42, 21), (.boulder, 52, 35), (.boulder, 76, 26), (.crate, 102, 21), (.boulder, 106, 35), (.crate, 128, 28)]
        case .legacyWoods:
            spots = [(.boulder, 40, 29), (.boulder, 64, 21), (.boulder, 72, 35), (.crate, 95, 27), (.boulder, 118, 21), (.boulder, 124, 35)]
        case .dependencySwamp:
            spots = [(.boulder, 42, 21), (.crate, 48, 35), (.boulder, 74, 28), (.crate, 100, 21), (.boulder, 104, 35), (.boulder, 129, 27)]
        case .productionCave:
            spots = [(.server, 40, 22), (.server, 48, 35), (.boulder, 74, 28), (.server, 100, 21), (.server, 105, 35), (.boulder, 130, 28)]
        }
        return spots.enumerated().map { Cover(id: $0, kind: $1.0, position: Position(x: $1.x, y: $1.y)) }
    }

    var pools: [Pool] {
        let spots: [(x: Double, y: Double, halfWidth: Double)]
        switch self {
        case .backlogFields: spots = [(86, 40, 17)]
        case .legacyWoods: spots = [(96, 40, 15), (26, 18, 11)]
        case .dependencySwamp: spots = [(22, 32, 15), (76, 17, 15), (78, 41, 18), (124, 36, 14)]
        case .productionCave: spots = [(76, 41, 18)]
        }
        return spots.map { Pool(middle: Position(x: $0.x, y: $0.y), halfWidth: $0.halfWidth) }
    }
}
