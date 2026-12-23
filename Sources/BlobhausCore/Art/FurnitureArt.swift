/// Things blobs can walk behind. `baseRow` is where each one touches the floor.
struct Furniture: Sendable {
    let drawing: Drawing
    let corner: Cell

    var baseRow: Int { corner.row + drawing.height - 1 }
}

struct FurnitureArt {
    let palette: Palette

    var standing: [Furniture] {
        [
            Furniture(drawing: meetingTable, corner: FloorPlan.meetingTable),
            Furniture(drawing: couch, corner: FloorPlan.couch),
            Furniture(drawing: coffeeBar, corner: FloorPlan.coffeeBar),
        ] + [(2, 9), (97, 39), (143, 9), (80, 39)].map { column, row in
            Furniture(drawing: plant, corner: Cell(column: column, row: row))
        }
    }

    /// A free desk has a sleeping laptop. A busy one scrolls code in its blob's color.
    func desk(at corner: Cell, codeColor: Ink?, clock: Double) -> Furniture {
        let lines = codeColor != nil ? Self.code(at: clock + Double(corner.column)) : ["         ", "  (- -)  ", "         "]
        let drawing = Drawing("""
                 .---------.
                 |\(lines[0])|
                 |\(lines[1])|
                 |\(lines[2])|
                /:::::::::::\\
        .===================.
        |  ___   |   |  ___ |
        |_[_-_]__|___|_[_-_]|
        """, paint: """
                 mmmmmmmmmmm
                 mcccccccccm
                 mcccccccccm
                 mcccccccccm
                mmmmmmmmmmmmm
        """, base: palette.quiet, colors: ["m": palette.line, "c": codeColor ?? palette.faint])
        return Furniture(drawing: drawing, corner: corner)
    }

    private static func code(at time: Double) -> [String] {
        let source = [
            "if ok {  ", "  run()  ", "  x += 1 ", "}        ", "let y = 2", "for b in ", "  n -= 1 ", "}        ", "return ok",
        ]
        let firstLine = Int(time * 2.5)
        return (0..<3).map { source[(firstLine + $0) % source.count] }
    }

    private var meetingTable: Drawing {
        Drawing("""
           .-------------------------.
         .'                           '.
        (       [__]    c[_]    [__]    )
        (                               )
         '.___________________________.'
           |_|                     |_|
        """, base: palette.line)
    }

    private var couch: Drawing {
        Drawing("""
          .-------------------.
         ( |        |        | )
         ( |        |        | )
        (__|________|________|__)
          U                   U
        """, base: palette.line)
    }

    private var coffeeBar: Drawing {
        Drawing("""
          _____
         |JAVA |  )
         | [_] | (
         |_____|[_]
        .==========.
        |  |   |   |
        |__|___|___|
        """, base: palette.line)
    }

    private var plant: Drawing {
        Drawing("""
          \\ | /
         --\\|/--
         _/\\|/\\_
           [_]
           '-'
        """, base: palette.quiet)
    }
}
