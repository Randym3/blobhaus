/// The empty office: walls, floor, and everything a blob can never stand behind.
enum RoomArt {
    private static let wallRows = 1..<9

    static let night = backdrop(.of(.night))
    static let day = backdrop(.of(.day))

    private static func backdrop(_ palette: Palette) -> AsciiCanvas {
        var canvas = AsciiCanvas(columns: FloorPlan.columns, rows: FloorPlan.rows, background: palette.background)
        paintFloor(on: &canvas, palette)
        paintBackWall(on: &canvas, palette)
        canvas.stamp(window(palette), column: 3, row: 2)
        canvas.stamp(sign(palette), column: 25, row: 3)
        canvas.stamp(bookshelf(palette), column: FloorPlan.bookshelf.column, row: FloorPlan.bookshelf.row)
        canvas.stamp(whiteboard(palette), column: 114, row: 2)
        canvas.stamp(rug(palette), column: 24, row: 38)
        paintOuterWalls(on: &canvas, palette)
        paintMeetingRoomWalls(on: &canvas, palette)
        return canvas
    }

    private static func paintFloor(on canvas: inout AsciiCanvas, _ palette: Palette) {
        for row in (wallRows.upperBound + 1)..<canvas.rows {
            for column in stride(from: row % 2 == 0 ? 3 : 8, to: canvas.columns, by: 10) {
                canvas.put(".", palette.faint, column: column, row: row)
            }
        }
    }

    private static func paintBackWall(on canvas: inout AsciiCanvas, _ palette: Palette) {
        for row in wallRows {
            for column in 1..<(canvas.columns - 1) {
                let isMortar = (column + (row % 2) * 4) % 8 == 0
                canvas.put(isMortar ? "|" : "_", palette.faint, column: column, row: row)
            }
        }
        canvas.write(String(repeating: "=", count: canvas.columns), palette.quiet, column: 0, row: wallRows.upperBound)
    }

    private static func paintOuterWalls(on canvas: inout AsciiCanvas, _ palette: Palette) {
        let edge = "+" + String(repeating: "=", count: canvas.columns - 2) + "+"
        canvas.write(edge, palette.quiet, column: 0, row: 0)
        canvas.write(edge, palette.quiet, column: 0, row: canvas.rows - 1)
        for row in 1..<(canvas.rows - 1) {
            canvas.put("|", palette.quiet, column: 0, row: row)
            canvas.put("|", palette.quiet, column: canvas.columns - 1, row: row)
        }
        canvas.write("[  EXIT  ]", palette.strong, column: 3, row: canvas.rows - 1)
        canvas.write("(::::::::)", palette.quiet, column: 3, row: canvas.rows - 2)
    }

    private static func paintMeetingRoomWalls(on canvas: inout AsciiCanvas, _ palette: Palette) {
        let left = FloorPlan.meetingRoomLeftWall, front = FloorPlan.meetingRoomFrontWall
        for row in 1..<front {
            canvas.write("||", palette.quiet, column: left, row: row)
        }
        for column in left..<(canvas.columns - 1) where !FloorPlan.meetingRoomDoorway.contains(column) {
            canvas.put("=", palette.quiet, column: column, row: front)
        }
        canvas.write(" THE TABLE ", palette.line, column: left + 2, row: front)
        canvas.write(" LOUNGE ", palette.line, column: canvas.columns - 13, row: front)
    }

    private static func sign(_ palette: Palette) -> Drawing {
        Drawing("""
         ___ _    ___  ___ _  _   _   _   _ ___
        | _ ) |  / _ \\| _ ) || | /_\\ | | | / __|
        | _ \\ |_| (_) | _ \\ __ |/ _ \\| |_| \\__ \\
        |___/____\\___/|___/_||_/_/ \\_\\\\___/|___/
        """, base: palette.strong)
    }

    private static func rug(_ palette: Palette) -> Drawing {
        Drawing("""
         .~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~.
        (  <>  .  <>  .  <>  .  <>  .  <>  .  <>  .  <>)
        (.  <>  .  <>  .  <>  .  <>  .  <>  .  <>  .   )
        (  <>  .  <>  .  <>  .  <>  .  <>  .  <>  .  <>)
         '~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~'
        """, base: palette.faint)
    }

    // MARK: On the wall

    private static func window(_ palette: Palette) -> Drawing {
        Drawing("""
        .--------+--------.
        |  *     |   __   |
        |     .  |  (  )  |
        |--------+---``---|
        | .   *  |  .   * |
        '--------+--------'
        """, paint: """

         ssssssss sssssssss
         ssssssss sssssssss
                    s ss
         ssssssss sssssssss
        """, base: palette.quiet, colors: ["s": palette.strong])
    }

    private static func bookshelf(_ palette: Palette) -> Drawing {
        Drawing("""
        .------------------------------.
        |||||/ |||=|| |\\||| [_] ||||=|||
        |------------------------------|
        |||=||||| (") ||||/ |||||=||||||
        |------------------------------|
        |||||||/ |||||=|||| .oO. ||||\\||
        |------------------------------|
        |______________________________|
        """, base: palette.quiet)
    }

    private static func whiteboard(_ palette: Palette) -> Drawing {
        Drawing("""
        .------------------------.
        | TODO       .--.   /\\   |
        | [x] blobs  |  |->/  \\  |
        | [ ] bugs   '--'  \\__/  |
        '------------------------'
        """, paint: """

         ssssssssss
         ssssssssss
         ssssssssss
        """, base: palette.quiet, colors: ["s": palette.line])
    }
}
