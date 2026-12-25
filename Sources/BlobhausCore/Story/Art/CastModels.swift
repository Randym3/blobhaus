import Foundation

/// An old lamplighter who is also a candle, and gets shorter all the time.
struct WickFigure {
    static let color = Ink(0xFFD79A)

    /// 1 is a new candle.
    let height: Double
    let clock: Double
    var isWalking = false
    /// From 0, the usual flame, to 1, everything that is left at once.
    var blaze = 0.0

    private var tall: Double { 3.4 + 11 * height }

    func add(to world: inout Diorama, at spot: Vector, facing heading: Heading) {
        let hop = isWalking ? abs(sin(clock * 9)) * 1.4 : 0, lifted = spot + Vector(0, Float(hop), 0)
        world.add(model, at: lifted, facing: heading, lean: sin(clock * 1.7) * 0.02)
        world.shade(at: lifted, halfWidth: 4.6)
        let flicker = 1 + 0.06 * sin(clock * 11) + 0.04 * sin(clock * 17.3)
        world.lamp(at: lifted + Vector(0, Float(tall + 3), 4), Ink(0xFFB24A), reach: 20 + blaze * 60, (1.1 + blaze * 2.2) * flicker)
    }

    private var model: Model {
        var model = Model()
        let wax = Material(Ink(0xE9DCC4), 0.65, edge: Self.color), foot = 4.4 + (1 - height) * 1.6, dark = Material(Ink(0x1A1210), 0.05)
        // Wax that has run down and set. The shorter the candle, the wider the foot.
        model.ball(0, 0.6, 0, foot, 1.4, foot, wax)
        model.cone(0, tall / 2, 0, 3.5, top: 0.95, tall / 2, wax)
        for (turn, length) in [(-0.8, 0.42), (0.3, 0.26), (1.1, 0.56)] { model.ball(sin(turn) * 3.3, tall * (1 - length), cos(turn) * 3.3, 0.7, tall * 0.16, 0.6, wax) }
        let up = max(2.2, tall - 3.6), isBlinking = (clock + 1).truncatingRemainder(dividingBy: 4.6) < 0.14
        for side in [-1.25, 1.25] {
            model.ball(side, up, 3.3, 0.65, isBlinking ? 0.15 : 1.05, 0.5, dark)
            // Heavy old brows.
            model.block(side, up + 1.7, 3.5, 0.95, 0.25, 0.3, lean: side * -0.15, dark)
        }
        model.add(Flame.model(clock: clock, size: 1 + blaze * 1.6), at: Vector(0, Float(tall), 0))
        return model
    }
}

/// A moth who makes maps and keeps away from lanterns.
struct SorrelFigure {
    static let color = Ink(0xC4CCFF)

    let clock: Double
    var isFlying = false

    func add(to world: inout Diorama, at spot: Vector, facing heading: Heading) {
        let up = isFlying ? 7 + sin(clock * 2.3) * 1.6 : 0.2, lifted = spot + Vector(0, Float(up), 0)
        world.add(model, at: lifted, facing: heading)
        world.shade(at: lifted, halfWidth: 5)
    }

    private var model: Model {
        var model = Model()
        let fur = Material(Ink(0x9A96B4), 0.6, edge: Self.color), paper = Material(Ink(0xCFCBE0), 0.6, edge: Self.color)
        let beat = isFlying ? sin(clock * 16) * 0.5 : sin(clock * 1.3) * 0.08
        for side in [-1.0, 1] {
            // Wings like folded maps.
            model.ball(side * 6, 8.6, -1.6, 5, 3.6, 0.5, lean: side * (0.35 + beat), paper)
            model.ball(side * 4.6, 4, -1.4, 3.4, 2.2, 0.5, lean: side * (-0.5 + beat), paper)
            model.path([Vector(Float(side), 10.4, 1), Vector(Float(side * 2.2), 13, 1.4), Vector(Float(side * 4.4 + sin(clock * 2.1 + side) * 0.3), 14.6, 1.6)], 0.45, paper)
            let isBlinking = clock.truncatingRemainder(dividingBy: 3.3) < 0.13
            model.ball(side * 1.3, 8.8, 2.5, 0.95, isBlinking ? 0.15 : 1.25, 0.6, .light(.white, 1))
        }
        model.ball(0, 3.6, 0, 2.5, 3.7, 2.4, fur)
        // A collar of fur.
        model.ball(0, 6.4, 0, 3.5, 1.2, 3.2, Material(Ink(0xD8D4EA), 0.75).rough)
        model.ball(0, 8.7, 0, 3, 2.7, 2.8, fur)
        // A bag full of rolled-up maps.
        model.block(3.4, 1.8, 1.2, 1.7, 1.4, 1, Material(Ink(0x7A6650), 0.6))
        for roll in 0..<3 { model.rod(Vector(Float(2.5 + Double(roll) * 0.9), 2.8, 1.2), Vector(Float(2.8 + Double(roll)), Float(6 - Double(roll) * 0.5), 1), 0.7, Material(Ink(0xE8E2D0), 0.8)) }
        return model
    }
}

/// The lantern from the road.
struct LanternFigure {
    let clock: Double
    /// From 0, out, to 1.
    let flame: Double

    func add(to world: inout Diorama, at spot: Vector, size: Double = 1, reach: Double = 16) {
        var model = Model()
        let iron = Material(Ink(0x9AA0B0), 0.6, edge: Ink(0xFFC45C), polish: 0.6)
        model.cone(0, 0.5, 0, 2.8, top: 0.9, 0.5, iron)
        model.cone(0, 6.6, 0, 2.9, top: 0.2, 1, iron)
        for turn in 0..<4 {
            let x = Float(cos(Double(turn) * .pi / 2 + 0.78) * 2.3), z = Float(sin(Double(turn) * .pi / 2 + 0.78) * 2.3)
            model.rod(Vector(x, 1, z), Vector(x, 5.8, z), 0.4, iron)
        }
        model.path([Vector(-1.4, 7.4, 0), Vector(-0.9, 9, 0), Vector(0.9, 9, 0), Vector(1.4, 7.4, 0)], 0.4, iron)
        if flame > 0.02 { model.add(Flame.model(clock: clock, size: 0.35 + 0.65 * flame), at: Vector(0, 1.4, 0)) }
        world.add(model, at: spot, size: size)
        world.shade(at: spot, halfWidth: 3 * size)
        world.lamp(at: spot + Vector(0, Float(5 * size), 5), Ink(0xFFB24A), reach: reach * size, 1.7 * flame * (1 + 0.06 * sin(clock * 11)))
    }
}

enum Flame {
    /// Teardrops inside each other, the inner one the brightest.
    static func model(clock: Double, size: Double) -> Model {
        var model = Model()
        let sway = sin(clock * 6) * 0.25 + sin(clock * 9.7) * 0.15
        model.ball(sway * 0.4 * size, 1.5 * size, 0, 1.25 * size, 1.6 * size, 1.2 * size, .light(Ink(0xF58A2E), 1.05))
        model.ball(sway * size, 2.9 * size, 0, 0.7 * size, 1.5 * size, 0.7 * size, lean: sway * 0.5, .light(Ink(0xFFC45C), 1.15))
        model.ball(0, 1.3 * size, 0.8 * size, 0.7 * size, 1.1 * size, 0.7 * size, .light(Ink(0xFFF3D0), 1.4))
        return model
    }
}

extension Cinematic.Actor {
    /// Where it is some seconds into the shot.
    func position(at age: Double) -> Position {
        guard let to else { return from }
        // Starts and stops softly.
        let share = min(1, max(0, age / seconds)), soft = share * share * (3 - 2 * share)
        return Position(x: from.x + (to.x - from.x) * soft, y: from.y + (to.y - from.y) * soft)
    }

    private func isMoving(at age: Double) -> Bool { to != nil && age < seconds * 0.93 }

    func add(to world: inout Diorama, at spot: Vector, heroClass: HeroClass?, blaze: Double, age: Double, clock: Double) {
        let heading = Heading(facesLeft ? -0.8 : 0.8, isMoving(at: age) ? 0.3 : 0.75), moves = isMoving(at: age)
        switch role {
        case .mochi: HeroFigure(heroClass: heroClass, clock: clock, pose: moves ? .walking : .standing).add(to: &world, at: spot, facing: heading)
        case .wick(let height): WickFigure(height: height, clock: clock, isWalking: moves, blaze: blaze).add(to: &world, at: spot, facing: heading)
        case .sorrel: SorrelFigure(clock: clock, isFlying: moves).add(to: &world, at: spot, facing: heading)
        case .foe(let id):
            let enemy = Enemy.named(id)
            world.add(EnemyModels(clock: clock).model(of: enemy), at: spot, facing: Heading(-0.5, 0.8), size: 1.1)
            world.shade(at: spot, halfWidth: enemy.halfWidth * 1.1)
        case .lantern(let isLit): LanternFigure(clock: clock, flame: isLit ? 0.8 : 0).add(to: &world, at: spot + Vector(0, moves ? Float(2.5 + sin(clock * 6) * 0.4) : 0, 0))
        }
    }
}
