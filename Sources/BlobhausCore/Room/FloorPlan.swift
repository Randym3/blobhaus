public enum Station: String, CaseIterable, Sendable {
    case desk, bookshelf, meetingTable, lounge
}

/// A place to stop and do something.
struct Spot: Equatable, Sendable {
    let position: Position
    let facing: Direction
    /// How high the seat is above the floor.
    var height = 0.0
}

/// Something that stands on the floor. `name` is also the name of its picture.
public struct Furniture: Sendable {
    public let name: String
    public let area: Area
    /// Nothing can go behind furniture against a wall, so it never covers a blob.
    var isAgainstWall = false
}

/// Where everything stands. The room pictures are rendered from this plan, so run Tools/art/bake.sh after a change.
public enum FloorPlan {
    public static let width = 15.0
    public static let depth = 12.0

    public static let door = Position(x: 0.8, y: 10.4)

    public static let cushions = [(11.2, 8.0), (13.6, 8.0), (11.2, 10.4), (13.6, 10.4)].map { Position(x: $0.0, y: $0.1) }

    static let deskSpots: [Spot] = [3.2, 7.2].flatMap { x in
        [4.3, 6.2, 8.1, 10.0].map { y in Spot(position: Position(x: x, y: y), facing: .southEast) }
    }

    static func spots(at station: Station) -> [Spot] {
        switch station {
        case .desk:
            return deskSpots
        case .bookshelf:
            return [4.6, 6.0, 7.4].map { Spot(position: Position(x: $0, y: 1.4), facing: .south) }
        case .meetingTable:
            return [
                Spot(position: Position(x: 11.0, y: 0.8), facing: .south),
                Spot(position: Position(x: 11.0, y: 2.4), facing: .southEast),
                Spot(position: Position(x: 12.6, y: 0.8), facing: .southWest),
                Spot(position: Position(x: 14.2, y: 0.8), facing: .west),
                Spot(position: Position(x: 11.0, y: 3.8), facing: .east),
                Spot(position: Position(x: 14.2, y: 2.4), facing: .northWest),
            ]
        case .lounge:
            let couchSeats = [12.0, 13.4].map { Spot(position: Position(x: $0, y: 5.8), facing: .southWest, height: 0.42) }
            return couchSeats + cushions.map { Spot(position: $0, facing: .south, height: 0.2) }
        }
    }

    // MARK: Furniture

    static let desks: [Furniture] = deskSpots.enumerated().map { index, spot in
        let x = spot.position.x, y = spot.position.y
        return Furniture(name: "desk-\(index)", area: Area(x: (x + 0.7)...(x + 1.8), y: (y - 0.7)...(y + 0.7)))
    }

    /// Low walls around the meeting room, in short pieces so blobs can pass behind one and in front of the next.
    private static let meetingRoomWalls: [Furniture] = {
        let alongLeft = [0.0...0.7, 0.7...1.4, 3.2...3.9, 3.9...4.7].map { Area(x: 9.9...10.1, y: $0) }
        let alongFront = [10.1...11.1, 11.1...12.1, 12.1...13.1, 13.1...14.1, 14.1...15.0].map { Area(x: $0, y: 4.5...4.7) }
        return (alongLeft + alongFront).enumerated().map { Furniture(name: "partition-\($0)", area: $1) }
    }()

    public static let furniture: [Furniture] = desks + meetingRoomWalls + [
        Furniture(name: "servers", area: Area(x: 0...0.9, y: 1.2...4.2), isAgainstWall: true),
        Furniture(name: "bookshelf", area: Area(x: 3.6...8.4, y: 0...0.6), isAgainstWall: true),
        Furniture(name: "vending", area: Area(x: 8.7...9.7, y: 0...0.8), isAgainstWall: true),
        Furniture(name: "meeting-table", area: Area(x: 11.7...13.5, y: 1.5...3.3)),
        Furniture(name: "couch-left", area: Area(x: 11.2...12.7, y: 5.0...5.2)),
        Furniture(name: "couch-right", area: Area(x: 12.7...14.2, y: 5.0...5.2)),
        Furniture(name: "coffee-table", area: Area(x: 12.0...12.8, y: 8.8...9.6)),
        Furniture(name: "plant-0", area: Area(x: 0.2...0.8, y: 7.4...8.0)),
        Furniture(name: "plant-1", area: Area(x: 14.3...14.9, y: 6.7...7.3)),
    ]

    // MARK: Walking

    private static let blobRadius = 0.45
    private static let couchArms = [11.1...11.3, 14.1...14.3].map { Area(x: $0, y: 5.0...6.1) }
    private static let obstacles = (furniture.map(\.area) + couchArms).map { $0.widened(by: blobRadius) }
    private static let floor = Area(x: 0.6...(width - 0.6), y: 0.6...(depth - 0.6))

    static let walkableCells: Set<Cell> = {
        var cells = Set<Cell>()
        for row in 0...Int(depth / Cell.size) {
            for column in 0...Int(width / Cell.size) {
                let cell = Cell(column: column, row: row)
                let isClear = floor.contains(cell.center) && !obstacles.contains { $0.contains(cell.center) }
                if isClear { cells.insert(cell) }
            }
        }
        return cells
    }()

    /// Roaches stay in the open part of the office, where they can be seen and chased.
    static let roachTerritory: [Cell] = {
        let aisles = [Area(x: 1.2...8, y: 2...3.2), Area(x: 5.4...6.6, y: 2...11.2), Area(x: 1...10.4, y: 11...11.4), Area(x: 9.4...10.6, y: 5.6...11)]
        return walkableCells
            .filter { cell in aisles.contains { $0.contains(cell.center) } }
            .sorted { ($0.row, $0.column) < ($1.row, $1.column) }
    }()
}
