import Foundation

/// What stands around in the workroom. Every model starts at its own spot on the floor.
struct FurnitureModels {
    static let wood = Material(Ink(0xA0866F), 0.55, edge: Ink(0x6E5746)), metal = Material(Ink(0xAEB6C6), 0.65, polish: 0.6)
    private static let cloth = Material(Ink(0x7580A6), 0.5, edge: Ink(0x55608C)), dark = Material(Ink(0x1A1D28), 0.35), china = Material(Ink(0xE4E7F0), 0.75)

    /// Two chests of drawers under a thick top, and a cup for the long days.
    static func desk() -> Model {
        var model = Model()
        for side in [-1.0, 1] {
            model.block(side * 6.8, 2.6, 0, 3, 2.6, 3, wood)
            for up in [1.5, 3.7] { model.block(side * 6.8, up, 3.1, 0.9, 0.25, 0.2, metal) }
        }
        model.block(0, 5.7, 0, 10.8, 0.6, 3.8, Material(Ink(0xB99C80), 0.65, edge: Ink(0xD8B894)))
        model.cone(-8.4, 7.2, 1.6, 0.9, top: 1.1, 0.9, china)
        return model
    }

    /// Where its hinge is, measured from the middle of the desk.
    static let laptop = Vector(3.8, 6.4, -1)

    /// The keys are always there. The screen is dark until somebody types.
    static func laptop(color: Ink?) -> Model {
        var model = Model()
        model.block(0, 0.25, 1.6, 5.6, 0.25, 2.2, metal)
        model.block(0, 4.2, -0.9, 5.8, 4, 0.3, tip: -0.12, metal)
        model.block(0, 4.2, -0.5, 5.2, 3.5, 0.25, tip: -0.12, color.map { Material($0, 0.05, shining: 0.16) } ?? dark)
        return model
    }

    static func meetingTable() -> Model {
        var model = Model()
        model.cone(0, 2.6, 0, 3, top: 0.7, 2.6, wood)
        model.ball(0, 5.6, 0, 15, 0.9, 6, Material(Ink(0xB99C80), 0.65, edge: Ink(0xD8B894)))
        for x in [-8.0, 8] { model.block(x, 6.6, 0.8, 2.4, 0.15, 1.6, turn: x * 0.03, china) }
        model.cone(0, 7.2, 0, 0.9, top: 1.1, 0.9, Material(Ink(0xE8745A), 0.7))
        return model
    }

    static func couch() -> Model {
        var model = Model()
        model.block(0, 2.2, 0, 11, 1.6, 3.6, cloth)
        model.block(0, 5.6, -3, 11, 3.4, 1.2, tip: -0.12, cloth)
        for side in [-1.0, 1] {
            model.ball(side * 5, 4, 0.6, 5, 1, 3, cloth)
            model.block(side * 11.6, 3.4, 0.2, 1.3, 3, 3.8, cloth)
        }
        // A pillow with an opinion.
        model.block(7.4, 6.6, -0.9, 2.2, 1.9, 0.7, lean: 0.25, tip: -0.3, Material(Ink(0xD8B45A), 0.65))
        model.write("zz", 7.4, 6.8, 0.6, Ink(0xFFF0C0))
        return model
    }

    static func coffeeBar() -> Model {
        var model = Model()
        model.block(0, 3, 0, 5.4, 3, 3.6, wood)
        model.block(0, 6.2, 0, 6, 0.4, 4, Material(Ink(0xC4AA8C), 0.7))
        model.block(-1.6, 10.4, -1, 3.2, 3.8, 2, metal)
        model.block(-1.6, 8.8, 1.1, 2.3, 1.5, 0.3, dark)
        model.cone(-1.6, 7.6, 1.8, 0.8, top: 1.1, 0.9, china)
        model.ball(0.6, 13, 1.1, 0.4, .light(Ink(0x8FE0A4), 1))
        for (x, z) in [(3.4, 0.6), (4.4, -1.6)] { model.cone(x, 7.5, z, 0.8, top: 1.1, 0.9, Material(Ink(0xE8745A), 0.7)) }
        model.write("JAVA", -1.6, 11.8, 1.4, Ink(0xFFD9A8))
        return model
    }

    static func plant() -> Model {
        var model = Model()
        let leaf = Material(Ink(0x7FA58C), 0.6, edge: Ink(0x4C8F6C))
        model.cone(0, 1.9, 0, 1.8, top: 1.4, 1.9, Material(Ink(0xB8806A), 0.6, edge: Ink(0xC87A58)))
        for (turn, lean, high) in [(0.0, 0.9, 6.0), (1.3, 0.8, 6.6), (2.6, 0.95, 5.8), (3.9, 0.7, 7), (5.2, 0.85, 6.2), (0.6, 0.2, 8.4)] {
            let way = Vector(Float(cos(turn) * sin(lean)), Float(cos(lean)), Float(sin(turn) * sin(lean)))
            model.rod(Vector(0, 3.4, 0), Vector(0, 3.4, 0) + way * Float(high), 2.1, end: 0.2, leaf)
        }
        return model
    }

    /// Three rows of books, no two alike.
    static func bookshelf(_ dice: inout Dice) -> Model {
        var model = Model()
        model.block(0, 12, -1.6, 16, 12, 0.4, Material(Ink(0x5A4B42), 0.4))
        for x in [-16.0, 16] { model.block(x, 12, 0, 0.7, 12, 2, wood) }
        for shelf in 0..<4 { model.block(0, Double(shelf) * 7.8 + 0.4, 0, 16, 0.5, 2, wood) }
        let spines = [Ink(0x7A8ABA), Ink(0xA8748A), Ink(0x7CA89C), Ink(0xC0A47A), Ink(0x8E84AA), Ink(0xA9B2C6)]
        for shelf in 0..<3 {
            var x = -14.6
            while x < 14 {
                let thick = Double.random(in: 0.5...0.95, using: &dice), high = Double.random(in: 1.9...3, using: &dice)
                if Int.random(in: 0..<9, using: &dice) > 0 { model.block(x, Double(shelf) * 7.8 + 0.9 + high, 0.2, thick, high, 1.4, Material(spines.randomElement(using: &dice)!, 0.6)) }
                x += thick * 2 + 0.25
            }
        }
        return model
    }
}
