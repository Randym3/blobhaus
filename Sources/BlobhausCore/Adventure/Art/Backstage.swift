import Foundation

/// The night outside, very dark, behind menus and lists.
enum Backstage {
    static func pen(clock: Double, share: Double = 0.3) -> Pen {
        let eye = Eye(at: Vector(Float(75 + sin(clock * 0.05) * 6), 24, 118), lookingDown: 0.1, spread: 0.74)
        var pen = Pen(on: PlaceArt.of(.backlogFields).diorama(eye: eye, clock: clock).printed())
        pen.sheet.dim(to: share)
        return pen
    }
}

enum Campfire {
    static func add(to world: inout Diorama, at spot: Vector, clock: Double) {
        var model = Model()
        let log = Material(Ink(0x8A6A54), 0.6)
        for turn in 0..<3 {
            let angle = Double(turn) * 1.05 + 0.3, x = Float(cos(angle) * 4.6), z = Float(sin(angle) * 4)
            model.rod(Vector(-x, 0.7, -z), Vector(x, 1.4, z), 1.5, log)
        }
        for stone in 0..<9 { model.ball(cos(Double(stone) * 0.7) * 6.4, 0.6, sin(Double(stone) * 0.7) * 5.6, 1.1, Material(Ink(0x8A8E9A), 0.5)) }
        model.add(Flame.model(clock: clock, size: 1.9), at: Vector(0, 1.2, 0))
        model.add(Flame.model(clock: clock + 3, size: 1.2), at: Vector(-1.8, 1, 0.8))
        world.add(model, at: spot)
        world.lamp(at: spot + Vector(0, 7, 3), Ink(0xFF9A40), reach: 24, 1.9 + 0.2 * sin(clock * 9))
        for spark in 0..<5 {
            let age = (clock * 0.5 + Double(spark) * 0.2).truncatingRemainder(dividingBy: 1)
            world.write(spark % 2 == 0 ? "'" : ".", at: spot + Vector(Float(sin(Double(spark) * 2.4 + age * 3) * 2.5), Float(7 + age * 15), 0), Ink(0xFFB24A), brightness: 1.2 * (1 - age))
        }
    }

    /// Two poles, cloth over them, and a way in.
    static func tent() -> Model {
        var model = Model()
        let cloth = Material(Ink(0xB98A62), 0.55, edge: Ink(0xFFB46E)), stripe = Material(Ink(0xD8CDB6), 0.6), pole = Material(Ink(0x9A7E68), 0.6)
        for side in [-1.0, 1] {
            for part in 0..<5 { model.block(side * 7.4, 9.6, -12 + Double(part) * 4.6, 12.2, 0.4, 2.3, lean: side * -0.92, part % 2 == 0 ? cloth : stripe) }
            model.rod(Vector(Float(side * 15), 0, 9), Vector(0, 20.6, 9), 1, pole)
        }
        model.rod(Vector(0, 19.4, -15), Vector(0, 19.4, 9), 0.9, pole)
        model.block(0, 8, -12, 9, 8, 0.4, Material(Ink(0x3A2A26), 0.5))
        return model
    }
}
