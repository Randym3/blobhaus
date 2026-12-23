/// The empty office: walls, floor, and everything a blob can never stand behind.
enum RoomArt {
    private static let wallRows = 1..<9

    static let night = backdrop(.of(.night))
    static let day = backdrop(.of(.day))

    private static func backdrop(_ palette: Palette) -> AsciiCanvas {
        var canvas = AsciiCanvas(columns: FloorPlan.columns, rows: FloorPlan.rows, background: palette.floor)
        paintFloor(on: &canvas, palette)
        paintBackWall(on: &canvas, palette)
        canvas.stamp(window(palette), column: 3, row: 2)
        paintSign(on: &canvas, palette)
        canvas.stamp(bookshelf(palette), column: FloorPlan.bookshelf.column, row: FloorPlan.bookshelf.row)
        canvas.stamp(whiteboard(palette), column: 114, row: 2)
        paintRugs(on: &canvas, palette)
        paintOuterWalls(on: &canvas, palette)
        paintMeetingRoomWalls(on: &canvas, palette)
        paintLamplight(on: &canvas, palette)
        return canvas
    }

    private static func paintFloor(on canvas: inout AsciiCanvas, _ palette: Palette) {
        for row in 0..<canvas.rows {
            for column in 0..<canvas.columns {
                let isDarkTile = (column / 10 + row / 4) % 2 == 0
                let isCorner = column % 10 == 0 && row % 4 == 0
                let isSpeck = (column * 7 + row * 13) % 41 == 0
                canvas.put(
                    isCorner ? "+" : (isSpeck ? "." : " "), palette.floorMark,
                    on: isDarkTile ? palette.floor : palette.floorTile, column: column, row: row
                )
            }
        }
    }

    private static func paintBackWall(on canvas: inout AsciiCanvas, _ palette: Palette) {
        for row in wallRows {
            let share = Double(row) / Double(wallRows.upperBound)
            let fill = palette.wallTop.mixed(with: palette.wallBottom, share)
            for column in 0..<canvas.columns {
                let isMortar = (column + (row % 2) * 4) % 8 == 0
                canvas.put(isMortar ? "|" : "_", palette.mortar.mixed(with: fill, 0.45), on: fill, column: column, row: row)
            }
        }
        canvas.write(String(repeating: "=", count: canvas.columns), palette.trim, on: palette.trimFill, column: 0, row: wallRows.upperBound)
        canvas.darken(to: 0.8, columns: 0...(canvas.columns - 1), row: wallRows.upperBound + 1)
    }

    private static func paintOuterWalls(on canvas: inout AsciiCanvas, _ palette: Palette) {
        let edge = "+" + String(repeating: "=", count: canvas.columns - 2) + "+"
        canvas.write(edge, palette.trim, on: palette.trimFill, column: 0, row: 0)
        canvas.write(edge, palette.trim, on: palette.trimFill, column: 0, row: canvas.rows - 1)
        for row in 1..<(canvas.rows - 1) {
            canvas.put("|", palette.trim, on: palette.trimFill, column: 0, row: row)
            canvas.put("|", palette.trim, on: palette.trimFill, column: canvas.columns - 1, row: row)
        }
        canvas.write("[  EXIT  ]", palette.good, on: palette.trimFill, column: 3, row: canvas.rows - 1)
        canvas.write("(::::::::)", palette.quietText, on: palette.rugFill, column: 3, row: canvas.rows - 2)
    }

    private static func paintMeetingRoomWalls(on canvas: inout AsciiCanvas, _ palette: Palette) {
        let left = FloorPlan.meetingRoomLeftWall, front = FloorPlan.meetingRoomFrontWall
        for row in 1..<front {
            canvas.write("||", palette.trim, on: palette.trimFill, column: left, row: row)
        }
        for column in left..<(canvas.columns - 1) where !FloorPlan.meetingRoomDoorway.contains(column) {
            canvas.put("=", palette.trim, on: palette.trimFill, column: column, row: front)
        }
        canvas.write(" THE TABLE ", palette.text, on: palette.trimFill, column: left + 2, row: front)
        canvas.write(" LOUNGE ", palette.text, on: palette.trimFill, column: canvas.columns - 13, row: front)
    }

    private static func paintSign(on canvas: inout AsciiCanvas, _ palette: Palette) {
        let letters = """
         ___ _    ___  ___ _  _   _   _   _ ___
        | _ ) |  / _ \\| _ ) || | /_\\ | | | / __|
        | _ \\ |_| (_) | _ \\ __ |/ _ \\| |_| \\__ \\
        |___/____\\___/|___/_||_/_/ \\_\\\\___/|___/
        """
        let left = 25, top = 2
        for (down, line) in letters.split(separator: "\n").enumerated() {
            for (across, character) in line.enumerated() {
                let color = palette.sign.mixed(with: palette.signTail, Double(across) / 40)
                canvas.put(character, color, on: palette.signFill, column: left + across, row: top + down)
            }
        }
    }

    private static func paintRugs(on canvas: inout AsciiCanvas, _ palette: Palette) {
        paintRug(on: &canvas, columns: 24...72, rows: 38...43, palette.rug, on: palette.rugFill, pattern: Array(" <>  . "))
        paintRug(on: &canvas, columns: 106...147, rows: 36...44, palette.loungeRug, on: palette.loungeRugFill, pattern: Array(" /\\ . "))
        paintRug(on: &canvas, columns: 108...146, rows: 12...23, palette.rug, on: palette.rugFill, pattern: Array("  .   "))
    }

    private static func paintRug(
        on canvas: inout AsciiCanvas, columns: ClosedRange<Int>, rows: ClosedRange<Int>, _ color: Ink, on fill: Ink, pattern: [Character]
    ) {
        for row in rows {
            for column in columns {
                let isHem = row == rows.lowerBound || row == rows.upperBound
                let isFringe = column == columns.lowerBound || column == columns.upperBound
                let thread = pattern[(column + row * 3) % pattern.count]
                canvas.put(
                    isFringe ? ":" : (isHem ? "~" : thread), isHem || isFringe ? color : color.mixed(with: fill, 0.55),
                    on: fill, column: column, row: row
                )
            }
        }
    }

    /// Light that never changes, so it is painted once.
    private static func paintLamplight(on canvas: inout AsciiCanvas, _ palette: Palette) {
        let lamp = Ink(0xFFB46B)
        canvas.shine(palette.sign, strength: 0.42 * palette.glow, column: 34, row: 6, radius: 34)
        canvas.shine(palette.signTail, strength: 0.34 * palette.glow, column: 58, row: 6, radius: 30)
        canvas.shine(palette.moon, strength: 0.22 * palette.glow, column: 14, row: 11, radius: 24)
        canvas.shine(lamp, strength: 0.34 * palette.glow, column: 86, row: 8, radius: 28)
        canvas.shine(lamp, strength: 0.42 * palette.glow, column: 127, row: 17, radius: 32)
        canvas.shine(lamp, strength: 0.4 * palette.glow, column: 124, row: 38, radius: 34)
        canvas.shine(palette.sign, strength: 0.2 * palette.glow, column: 48, row: 41, radius: 34)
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
        wwwwwwwwwwwwwwwwwww
        wsssssssswmmmmmmmmw
        wsssssssswmmmmmmmmw
        wwwwwwwwwwwwwmmwwww
        wsssssssswssssssssw
        """, base: .init(ink: palette.trim, fill: palette.trimFill), colors: [
            "s": .init(ink: palette.star, fill: palette.sky), "m": .init(ink: palette.moon, fill: palette.sky),
        ])
    }

    private static func bookshelf(_ palette: Palette) -> Drawing {
        let books = Dictionary(uniqueKeysWithValues: zip("abcdef", palette.books).map { letter, color in
            (letter, Drawing.Paint(ink: color.mixed(with: .white, 0.35), fill: color.dimmed(to: 0.62)))
        })
        return Drawing("""
        .------------------------------.
        |||||/ |||=|| |\\||| [_] ||||=|||
        |------------------------------|
        |||=||||| (") ||||/ |||||=||||||
        |------------------------------|
        |||||||/ |||||=|||| .oO. ||||\\||
        |------------------------------|
        |______________________________|
        """, paint: """
        wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww
        waabbbsccddeesffffasppsbbccddeew
        wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww
        weeaabbcccspppsddddseeffabbccddw
        wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww
        wccddeeaasffabbccddsppppsaabbccw
        wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww
        wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww
        """, base: .init(ink: palette.woodDark, fill: palette.woodDarkFill), colors: books.merging([
            "p": .init(ink: palette.star, fill: palette.woodDarkFill),
            "s": .init(ink: palette.woodDark, fill: palette.woodDarkFill.dimmed(to: 0.7)),
        ]) { book, _ in book })
    }

    private static func whiteboard(_ palette: Palette) -> Drawing {
        Drawing("""
        .------------------------.
        | TODO       .--.   /\\   |
        | [x] blobs  |  |->/  \\  |
        | [ ] bugs   '--'  \\__/  |
        '------------------------'
        """, paint: """
        wwwwwwwwwwwwwwwwwwwwwwwwww
        wrrrrrrrrrrrbbbbbbbbbbbbbw
        wggggggggggggbbbbbbbbbbbbw
        wrrrrrrrrrrrrbbbbbbbbbbbbw
        """, base: .init(ink: palette.metal, fill: palette.metalFill), colors: [
            "r": .init(ink: Ink(0xD0344B), fill: palette.paperFill),
            "g": .init(ink: Ink(0x1E8E4E), fill: palette.paperFill),
            "b": .init(ink: Ink(0x2A6FD6), fill: palette.paperFill),
        ])
    }
}
