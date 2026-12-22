/// Things blobs can walk behind. `baseRow` is where each one touches the floor.
struct Furniture: Sendable {
    let drawing: Drawing
    let corner: Cell

    var baseRow: Int { corner.row + drawing.height - 1 }
}

enum FurnitureArt {
    static let standing: [Furniture] = [
        Furniture(drawing: meetingTable, corner: FloorPlan.meetingTable),
        Furniture(drawing: couch, corner: FloorPlan.couch),
        Furniture(drawing: coffeeBar, corner: FloorPlan.coffeeBar),
        Furniture(drawing: plant, corner: Cell(column: 2, row: 9)),
        Furniture(drawing: plant, corner: Cell(column: 90, row: 37)),
        Furniture(drawing: plant, corner: Cell(column: 131, row: 37)),
        Furniture(drawing: plant, corner: Cell(column: 134, row: 7)),
    ]

    /// A free desk has a dark screen. A busy one scrolls code in its blob's color.
    static func desk(at corner: Cell, codeColor: Color?, clock: Double) -> Furniture {
        let screen = codeColor.map { _ in code(at: clock + Double(corner.column)) } ?? ["       ", "       "]
        let drawing = Drawing("""
                  .-------.
                  |\(screen[0])|
                  |\(screen[1])|
                  '--._.--'
        .===================.
        |  ___   |   |  ___ |
        |_[_-_]__|___|_[_-_]|
        """, paint: """
                  mmmmmmmmm
                  mcccccccm
                  mcccccccm
                  mmmmmmmmm
        """, base: .wood, colors: ["m": .metal, "c": codeColor ?? .shadow])
        return Furniture(drawing: drawing, corner: corner)
    }

    private static func code(at time: Double) -> [String] {
        let source = ["if ok {", " run() ", " x += 1", "}      ", "let y=2", " for i ", "  ++n; ", " }     ", "return "]
        let firstLine = Int(time * 2.5)
        return [source[firstLine % source.count], source[(firstLine + 1) % source.count]]
    }

    private static let meetingTable = Drawing("""
       .---------------------.
     .'                       '.
    (      [__]   c[_]   [__]   )
     '.                       .'
       '---------------------'
            \\_\\_______/_/
    """, paint: """
    wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww
    wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww
    wwwwwwpppppppmmmmmpppppppwwwwwww
    """, base: .wood, colors: ["p": .chalk, "m": .coffee])

    private static let couch = Drawing("""
     .-----------------.
    ( |       |       | )
    (_|_______|_______|_)
      U               U
    """, base: .couch)

    private static let coffeeBar = Drawing("""
      _____
     |JAVA |  )
     | [_] | (
    .=========.
    |  |   |  |
    |__|___|__|
    """, paint: """
      mmmmm
     mrrrrrm  s
     mmsssmm s
    """, base: .wood, colors: ["m": .metal, "r": .terracotta, "s": .coffee])

    private static let plant = Drawing("""
     \\|/ 
    --*--
     /|\\
     [_]
    """, paint: """
    lllll
    lllll
    lllll
    ppppp
    """, base: .leaf, colors: ["p": .terracotta])
}
