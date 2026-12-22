/// The empty office: walls, floor, and everything a blob can never stand behind.
enum RoomArt {
    static let backdrop: AsciiCanvas = {
        var canvas = AsciiCanvas(columns: FloorPlan.columns, rows: FloorPlan.rows)
        paintFloor(on: &canvas)
        paintBackWall(on: &canvas)
        paintOuterWalls(on: &canvas)
        canvas.stamp(moonlitWindow, column: 2, row: 1)
        canvas.stamp(sign, column: 23, row: 2)
        canvas.stamp(bookshelf, column: FloorPlan.bookshelf.column, row: FloorPlan.bookshelf.row)
        canvas.stamp(whiteboard, column: 107, row: 1)
        canvas.stamp(arenaRug, column: 24, row: 36)
        canvas.stamp(doorMat, column: 3, row: 42)
        paintMeetingRoomWalls(on: &canvas)
        return canvas
    }()

    private static func paintFloor(on canvas: inout AsciiCanvas) {
        for row in 8..<canvas.rows {
            for column in stride(from: row % 2 == 0 ? 3 : 8, to: canvas.columns, by: 10) {
                canvas.put(".", .floorboard, column: column, row: row)
            }
        }
    }

    private static func paintBackWall(on canvas: inout AsciiCanvas) {
        for row in 1..<7 {
            for column in 1..<(canvas.columns - 1) {
                let isMortar = (column + (row % 2) * 4) % 8 == 0
                canvas.put(isMortar ? "|" : "_", .brick, column: column, row: row)
            }
        }
        canvas.write(String(repeating: "=", count: canvas.columns), .wall, column: 0, row: 7)
    }

    private static func paintOuterWalls(on canvas: inout AsciiCanvas) {
        let edge = "+" + String(repeating: "=", count: canvas.columns - 2) + "+"
        canvas.write(edge, .wall, column: 0, row: 0)
        canvas.write(edge, .wall, column: 0, row: canvas.rows - 1)
        for row in 1..<(canvas.rows - 1) {
            canvas.put("|", .wall, column: 0, row: row)
            canvas.put("|", .wall, column: canvas.columns - 1, row: row)
        }
        canvas.write("[  EXIT  ]", .leaf, column: 3, row: canvas.rows - 1)
    }

    private static func paintMeetingRoomWalls(on canvas: inout AsciiCanvas) {
        let left = FloorPlan.meetingRoomLeftWall
        let front = FloorPlan.meetingRoomFrontWall
        for row in 1..<front {
            canvas.write("||", .wall, column: left, row: row)
        }
        for column in left..<(canvas.columns - 1) where !FloorPlan.meetingRoomDoorway.contains(column) {
            canvas.put("=", .wall, column: column, row: front)
        }
        canvas.write("[]", .wall, column: FloorPlan.meetingRoomDoorway.lowerBound - 2, row: front)
        canvas.write("[]", .wall, column: FloorPlan.meetingRoomDoorway.upperBound + 1, row: front)
        canvas.write(" THE TABLE ", .mist, column: left + 1, row: front)
        canvas.write(" LOUNGE ", .mist, column: canvas.columns - 11, row: front)
    }

    private static let sign = Drawing("""
     ___ _    ___  ___ _  _   _   _   _ ___
    | _ ) |  / _ \\| _ ) || | /_\\ | | | / __|
    | _ \\ |_| (_) | _ \\ __ |/ _ \\| |_| \\__ \\
    |___/____\\___/|___/_||_/_/ \\_\\\\___/|___/
    """, base: .neon)

    private static let moonlitWindow = Drawing("""
    .--------+--------.
    |  *     |   __   |
    |     .  |  (  )  |
    |--------+---``---|
    | .   *  |  .   * |
    '--------+--------'
    """, paint: """
    wwwwwwwwwwwwwwwwwww
    wsssssssswmmmmmmmmw
    wsssssssswmmmmmmmmw
    wwwwwwwwwwwwwmmwwww
    wsssssssswssssssssw
    """, base: .mist, colors: ["s": .chalk, "m": .moonlight])

    private static let bookshelf = Drawing("""
    .--------------------------.
    ||||/ |||=|| |\\||| [_] ||||
    |--------------------------|
    ||=||||| (") ||||/ |||||=|||
    |--------------------------|
    |||||/ |||||=|||| .oO. ||||\\
    |--------------------------|
    |__________________________|
    """, paint: """
    wwwwwwwwwwwwwwwwwwwwwwwwwwww
    wrrggbbbyyrrrpppgggmmmbbbrrw
    wwwwwwwwwwwwwwwwwwwwwwwwwwww
    wggyyrrrbmmmbpppggbbbrrryyyw
    wwwwwwwwwwwwwwwwwwwwwwwwwwww
    wbbbrrrggggyyppprrmmmmmbbbbw
    """, base: .darkWood, colors: [
        "r": .terracotta, "g": .leaf, "b": .couch, "y": .moonlight, "p": .neon, "m": .chalk,
    ])

    private static let whiteboard = Drawing("""
    .----------------------.
    | TODO     .--.   /\\   |
    | [x] blob |  |->/  \\  |
    | [ ] bugs '--'  \\__/  |
    '----------------------'
    """, paint: """
    wwwwwwwwwwwwwwwwwwwwwwww
    wrrrrrrrrrbbbbbbbbbbbbbw
    wggggggggggbbbbbbbbbbbbw
    wrrrrrrrrrrbbbbbbbbbbbbw
    """, base: .chalk, colors: ["r": .terracotta, "g": .leaf, "b": .couch])

    private static let arenaRug = Drawing("""
     .~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~.
    (  <>  .  <>  .  <>  .  <>  .  <>  .  <>  .  <>)
    (.  <>  .  <>  .  <>  .  <>  .  <>  .  <>  .   )
    (  <>  .  <>  .  <>  .  <>  .  <>  .  <>  .  <>)
     '~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~'
    """, base: .rug)

    private static let doorMat = Drawing("(:::::::::)", base: .shadow)
}
