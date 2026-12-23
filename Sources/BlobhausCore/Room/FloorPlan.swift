public enum Station: CaseIterable, Sendable {
    case desk, bookshelf, meetingTable, lounge
}

/// Where everything stands. Blobs are placed by the middle of their feet.
enum FloorPlan {
    static let columns = 150
    static let rows = 46

    static let door = Cell(column: 8, row: 43)

    /// Top left corner of each desk drawing.
    static let desks: [Cell] = [15, 28].flatMap { row in
        [4, 26, 48, 70].map { column in Cell(column: column, row: row) }
    }
    static let bookshelf = Cell(column: 70, row: 1)
    static let meetingRoomLeftWall = 104
    static let meetingRoomFrontWall = 25
    static let meetingRoomDoorway = 118...133
    static let meetingTable = Cell(column: 108, row: 14)
    static let couch = Cell(column: 108, row: 30)
    static let coffeeBar = Cell(column: 136, row: 28)

    static func spots(at station: Station) -> [Cell] {
        switch station {
        case .desk:
            return desks.map { Cell(column: $0.column + 3, row: $0.row + 5) }
        case .bookshelf:
            return [75, 87, 98].map { Cell(column: $0, row: 13) }
        case .meetingTable:
            let farSide = [113, 124, 135].map { Cell(column: $0, row: 14) }
            let nearSide = [113, 135, 124].map { Cell(column: $0, row: 23) }
            return farSide + nearSide
        case .lounge:
            let couchSeats = [114, 125].map { Cell(column: $0, row: 34) }
            return couchSeats + [Cell(column: 140, row: 38), Cell(column: 110, row: 43), Cell(column: 122, row: 43), Cell(column: 134, row: 43)]
        }
    }

    private static let blobHalfWidth = 5

    /// Areas no feet may enter. Widened sideways so a passing blob's body clears them too.
    private static let obstacles: [Area] = {
        let tables = desks.map { Area(columns: $0.column...($0.column + 20), rows: ($0.row + 6)...($0.row + 7)) }
        let meetingRoomWalls = [
            Area(columns: meetingRoomLeftWall...meetingRoomLeftWall, rows: 0...meetingRoomFrontWall),
            Area(columns: meetingRoomLeftWall...(meetingRoomDoorway.lowerBound - 1), rows: meetingRoomFrontWall...meetingRoomFrontWall),
            Area(columns: (meetingRoomDoorway.upperBound + 1)...columns, rows: meetingRoomFrontWall...meetingRoomFrontWall),
        ]
        let furniture = [
            Area(columns: 110...136, rows: 15...20),
            Area(columns: 109...130, rows: 30...33),
            Area(columns: 137...145, rows: 28...34),
        ]
        return (tables + meetingRoomWalls + furniture).map { area in
            Area(columns: (area.columns.lowerBound - blobHalfWidth)...(area.columns.upperBound + blobHalfWidth), rows: area.rows)
        }
    }()

    private static let floor = Area(columns: 6...143, rows: 11...44)

    static let walkableCells: Set<Cell> = {
        var cells = Set<Cell>()
        for row in floor.rows {
            for column in floor.columns {
                let cell = Cell(column: column, row: row)
                if !obstacles.contains(where: { $0.contains(cell) }) { cells.insert(cell) }
            }
        }
        return cells
    }()

    /// Roaches stay in the open part of the office, where they can be seen and chased.
    static let roachTerritory: [Cell] = walkableCells
        .filter { $0.column < meetingRoomLeftWall - 6 && ($0.row > 37 || (12...14).contains($0.row) || (24...27).contains($0.row)) }
        .sorted { ($0.row, $0.column) < ($1.row, $1.column) }
}
