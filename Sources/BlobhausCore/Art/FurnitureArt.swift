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
        ] + [(2, 9), (97, 39), (143, 8), (80, 39)].map { column, row in
            Furniture(drawing: plant, corner: Cell(column: column, row: row))
        }
    }

    /// A free desk has a sleeping laptop. A busy one scrolls code.
    func desk(at corner: Cell, isBusy: Bool, clock: Double) -> Furniture {
        let lines = isBusy ? Self.code(at: clock + Double(corner.column)) : ["         ", "  (o o)  ", "         "]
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
                 maaaaaaaaam
                 mbbbbbbbbbm
                 mcccccccccm
                mkkkkkkkkkkkm
        ttttttttttttttttttttt
        """, base: .init(ink: palette.woodDark, fill: palette.woodDarkFill), colors: [
            "m": .init(ink: palette.metal, fill: palette.metalFill),
            "k": .init(ink: palette.screen, fill: palette.metalFill),
            "t": .init(ink: palette.wood, fill: palette.woodFill),
            "a": screen(isBusy, Ink(0x7CF5B0)), "b": screen(isBusy, Ink(0x63E2FF)), "c": screen(isBusy, Ink(0xFF9BD6)),
        ])
        return Furniture(drawing: drawing, corner: corner)
    }

    /// Screens stay dark in the light room too, like a code editor.
    private func screen(_ isOn: Bool, _ color: Ink) -> Drawing.Paint {
        isOn ? .init(ink: color, fill: palette.screen) : .init(ink: palette.metalFill, fill: palette.screenOff)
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
        """, paint: """
           ttttttttttttttttttttttttttt
         ttttttttttttttttttttttttttttttt
        ttttttttppppttttmmmmttttppppttttt
        ttttttttttttttttttttttttttttttttt
        """, base: .init(ink: palette.woodDark, fill: palette.woodDarkFill), colors: [
            "t": .init(ink: palette.wood, fill: palette.woodFill),
            "p": .init(ink: palette.paper, fill: palette.paperFill),
            "m": .init(ink: palette.coffee, fill: palette.woodFill),
        ])
    }

    private var couch: Drawing {
        Drawing("""
          .-------------------.
         ( |        |        | )
         ( |        |        | )
        (__|________|________|__)
          U                   U
        """, paint: """
          ddddddddddddddddddddd
         ddddddddddddddddddddddd
        """, base: .init(ink: palette.couch, fill: palette.couchFill), colors: [
            "d": .init(ink: palette.couch, fill: palette.couchFill.dimmed(to: 0.82)),
        ])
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
        """, paint: """
          mmmmm
         mrrrrrm  s
         mmsssmm s
         mmmmmmmccc
        tttttttttttt
        """, base: .init(ink: palette.woodDark, fill: palette.woodDarkFill), colors: [
            "m": .init(ink: palette.metal, fill: palette.metalFill), "r": .init(ink: palette.alarm, fill: palette.screen),
            "s": .init(ink: palette.coffee), "c": .init(ink: palette.paper, fill: palette.paperFill),
            "t": .init(ink: palette.wood, fill: palette.woodFill),
        ])
    }

    private var plant: Drawing {
        Drawing("""
          \\ | /
         --\\|/--
         _/\\|/\\_
           [_]
           '-'
        """, paint: """
          lllll
         ddlllldd
         llddllll
           ppp
           ppp
        """, base: .init(ink: palette.leaf), colors: [
            "d": .init(ink: palette.leafDark), "p": .init(ink: palette.pot, fill: palette.potFill),
        ])
    }
}
