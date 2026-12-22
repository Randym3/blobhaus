public enum Station: CaseIterable, Sendable {
    case desk, bookshelf, meetingTable, lounge
}

/// Where everything stands. Blobs are placed by the middle of their feet.
enum FloorPlan {
    static let columns = 140
    static let rows = 44

    static let door = Cell(column: 8, row: 41)

    /// Top left corner of each desk drawing.
    static let desks: [Cell] = [16, 27].flatMap { row in
        [4, 24, 44, 64].map { column in Cell(column: column, row: row) }
    }
    static let bookshelf = Cell(column: 65, row: 1)
    static let meetingRoomLeftWall = 96
    static let meetingRoomFrontWall = 24
    static let meetingRoomDoorway = 110...125
    static let meetingTable = Cell(column: 103, row: 13)
    static let couch = Cell(column: 101, row: 29)
    static let coffeeBar = Cell(column: 127, row: 28)

    static func spots(at station: Station) -> [Cell] {
        switch station {
        case .desk:
            return desks.map { Cell(column: $0.column + 5, row: $0.row + 3) }
        case .bookshelf:
            return [69, 78, 87].map { Cell(column: $0, row: 11) }
        case .meetingTable:
            let farSide = [107, 118, 129].map { Cell(column: $0, row: 12) }
            let nearSide = [107, 129, 118].map { Cell(column: $0, row: 21) }
            return farSide + nearSide
        case .lounge:
            let couchSeats = [106, 115].map { Cell(column: $0, row: 32) }
            return couchSeats + [Cell(column: 131, row: 34), Cell(column: 103, row: 39), Cell(column: 113, row: 40), Cell(column: 123, row: 39)]
        }
    }

    private static let blobHalfWidth = 4

    /// Areas no feet may enter. Widened sideways so a passing blob's body clears them too.
    private static let obstacles: [Area] = {
        let tables = desks.map { Area(columns: $0.column...($0.column + 18), rows: ($0.row + 4)...($0.row + 6)) }
        let meetingRoomWalls = [
            Area(columns: meetingRoomLeftWall...meetingRoomLeftWall, rows: 0...meetingRoomFrontWall),
            Area(columns: meetingRoomLeftWall...(meetingRoomDoorway.lowerBound - 1), rows: meetingRoomFrontWall...meetingRoomFrontWall),
            Area(columns: (meetingRoomDoorway.upperBound + 1)...columns, rows: meetingRoomFrontWall...meetingRoomFrontWall),
        ]
        let furniture = [
            Area(columns: 106...130, rows: 13...17),
            Area(columns: 102...120, rows: 29...31),
            Area(columns: 128...136, rows: 28...32),
        ]
        return (tables + meetingRoomWalls + furniture).map { area in
            Area(columns: (area.columns.lowerBound - blobHalfWidth)...(area.columns.upperBound + blobHalfWidth), rows: area.rows)
        }
    }()

    private static let floor = Area(columns: 5...134, rows: 10...41)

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
        .filter { $0.column < meetingRoomLeftWall - 6 && ($0.row > 34 || (12...14).contains($0.row) || (24...25).contains($0.row)) }
        .sorted { ($0.row, $0.column) < ($1.row, $1.column) }
}
