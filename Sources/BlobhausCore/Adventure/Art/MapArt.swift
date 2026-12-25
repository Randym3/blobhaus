import Foundation

/// Both worlds on one map: two islands in the sea with a bridge between them, and the mountain that Mochi walks toward.
struct MapArt {
    let journey: Journey
    let walk: Adventure.Walk
    let clock: Double

    private static let eye = Eye(at: Vector(75, 88, 180), lookingDown: 0.62, spread: 0.5)
    private static let grass = 3.0

    /// Where the stops are, in walking order.
    private static let stops: [Vector] = [
        (10, 74), (27, 88), (43, 68), (27, 52), (10, 34), (33, 22), (54, 38),
        (94, 48), (100, 72), (118, 86), (136, 68), (117, 50), (126, 24), (147, 34),
    ].map { Vector(Float($0.0), Float(grass), Float($0.1)) }

    static func stop(under pointer: Position) -> Int? {
        stops.indices.first { index in eye.onScreen(stops[index]).map { $0.place.distance(to: pointer) < 7 } ?? false }
    }

    func painted() -> Pen {
        var world = Self.empty
        world.clock = clock
        let light = 0.3 + 0.7 * Signal.repeating(at: clock)
        world.lamp(at: Self.peak + Vector(-2, 3, 8), Ink(0xFFD98A), reach: 13, 2 * light)
        var star = Model()
        star.ball(0, 0, 0, 1.3, .light(Ink(0xFFF4D6), Float(0.5 + light)))
        for (x, up) in [(7.0, 0.5), (0.5, 4.6)] { star.ball(0, 0, 0, x * light, up * light, 0.4, .light(Ink(0xFFD98A), Float(light))) }
        world.add(star, at: Self.peak + Vector(0, 1.4, 0))
        for (index, stage) in Stage.all.enumerated() { add(stage, at: Self.stops[index], to: &world) }
        addHero(to: &world)
        var pen = Pen(on: world.printed())
        paintNames(with: &pen)
        return pen
    }

    // MARK: Put together once

    private static let peak = Vector(147, 21, 6)

    private static let empty: Diorama = {
        var world = Diorama(eye: eye), dice = Dice(seed: 12)
        world.ground = Ground(kind: .soil, near: .zero, far: .zero, waterColor: Glow(0.035, 0.055, 0.085), isSea: true)
        world.haze = Glow(0.03, 0.04, 0.065)
        world.hazeStart = 190
        world.hazeLength = 320
        world.solids = land(&dice).solids
        return world
    }()

    private static func land(_ dice: inout Dice) -> Model {
        var model = Model()
        let green = Material(Ink(0x7C9A86), 0.24, edge: Ink(0x3E5C50)).rough, violet = Material(Ink(0x8E829E), 0.25, edge: Ink(0x554A66)).rough
        let sand = Material(Ink(0xB4AC98), 0.42).rough, rock = Material(Ink(0x9298A6), 0.5, edge: Ink(0x4B5568)).rough
        // Each island is a few flat hills on a wide beach.
        for (middle, ground) in [(30.0, green), (120, violet)] {
            model.cone(middle, 0.4, 56, 41, top: 0.94, 0.8, sand)
            for (x, z, size) in [(0.0, 0.0, 34.0), (-14, 18, 22), (12, 20, 22), (-12, -24, 20), (14, -20, 23)] { model.cone(middle + x, 1.5, 56 + z, size, top: 0.95, 1.5, ground) }
        }
        addWay(to: &model)
        for _ in 0..<190 {
            let x = Double.random(in: -8...158, using: &dice), z = Double.random(in: 18...98, using: &dice), isFirst = x < 75, middle = isFirst ? 30.0 : 120
            let spot = Vector(Float(x), Float(grass), Float(z))
            guard hypot(x - middle, z - 56) < 33, stops.allSatisfy({ ($0 - spot).length > 9 }), !isOnTheWay(spot) else { continue }
            let size = Double.random(in: 0.22...0.36, using: &dice)
            model.add(isFirst ? Plants.pine(&dice) : (z < 44 ? Plants.spike(&dice) : Plants.mushroom(&dice)), at: spot, size: size)
        }
        addHome(to: &model)
        // The mountain, far behind the last stop.
        for (x, z, wide, high) in [(0.0, 0.0, 15.0, 10.6), (-13, 2, 11, 5.6), (11, 3, 11, 6.6), (-5, 6, 10, 4.6), (6, 7, 9, 4)] {
            model.cone(147 + x, high, 6 + z, wide, top: 0.04, high, rock)
        }
        model.cone(147, 17.4, 6, 5, top: 0.12, 3.6, Material(Ink(0xE6EDF8), 0.75).rough)
        return model
    }

    /// Stepping stones from stop to stop, and planks over the water.
    private static func addWay(to model: inout Model) {
        let stone = Material(Ink(0xC4BFB0), 0.55), plank = Material(Ink(0xB08C6C), 0.6)
        for (from, to) in zip(stops, stops.dropFirst()) {
            let way = to - from, count = Int(way.length / 4.4)
            for step in 1..<count {
                let spot = from + way * (Float(step) / Float(count)), isBridge = (62...84).contains(spot.x)
                if isBridge { model.block(Double(spot.x), 3.2, Double(spot.z), 1.7, 0.4, 3.6, plank) } else { model.ball(Double(spot.x), 3, Double(spot.z), 1.3, 0.5, 1.1, stone) }
            }
        }
    }

    private static func isOnTheWay(_ spot: Vector) -> Bool {
        zip(stops, stops.dropFirst()).contains { from, to in
            let way = to - from, share = max(0, min(1, (spot - from).dot(way) / way.dot(way)))
            return (from + way * share - spot).length < 4.5
        }
    }

    /// Home, where the way starts.
    private static func addHome(to model: inout Model) {
        let wall = Material(Ink(0xB9BDCB), 0.6)
        model.block(-3, 6, 88, 5, 3, 4, wall)
        model.cone(-3, 11.4, 88, 7.6, top: 0, 2.8, Material(Ink(0x9A6A5C), 0.6))
        model.block(-3, 6, 92.2, 1.4, 1.4, 0.3, .light(Ink(0xFFC98A), 1))
    }

    // MARK: Stops

    private func add(_ stage: Stage, at spot: Vector, to world: inout Diorama) {
        let isOpen = journey.isOpen(stage), isDone = journey.hasCleared(stage), isNext = isOpen && !isDone
        let color = !isOpen ? Ink(0x5A6072) : (isDone ? GaugeArt.growth : (stage.hasBoss ? Tone.night.danger : Tone.night.fire))
        var model = Model()
        // A stone button. The next one is raised, and it breathes.
        let lift = isNext ? 0.7 + 0.4 * sin(clock * 4) : 0
        model.cone(0, 0.5, 0, 5.4, top: 0.95, 0.7, Material(Ink(0x8A8E9A), 0.5))
        model.cone(0, 1.2 + lift, 0, 4.3, top: 0.92, 0.8, Material(color, 0.75, edge: color, shining: isNext ? 0.25 : 0))
        switch stage.kind {
        case .camp: model.add(Campfire.tent(), at: Vector(0, Float(1.8 + lift), -1), size: 0.32)
        case .fights where stage.hasBoss:
            let stone = Material(color.mixed(with: Ink(0x8A8E9A), 0.6), 0.6, edge: color)
            model.cone(0, 6 + lift, -1, 2.6, top: 0.85, 4.4, stone)
            model.cone(0, 11.2 + lift, -1, 3.1, top: 1.05, 1, stone)
            for side in [-1.0, 1] { model.ball(side * 1.1, 9 + lift, 1.4, 0.6, .light(isOpen ? Ink(0xFFD23F) : Ink(0x5A6072), 1)) }
        case .fights: break
        }
        if isDone, stage.kind != .camp {
            model.rod(Vector(4.6, 0.5, 0), Vector(4.6, 9, 0), 0.6, Material(Ink(0xD5DAE6), 0.8))
            for strip in 0..<3 { model.block(5.4 + Double(strip) * 1.3, 7.6 + sin(clock * 5 - Double(strip)) * 0.3, 0, 0.7, 1.5, 0.2, Material(color, 0.8, shining: 0.2)) }
        }
        world.add(model, at: spot)
        if isNext { world.lamp(at: spot + Vector(0, 7, 4), color, reach: 8, 1.4 + 0.4 * sin(clock * 4)) }
    }

    private func addHero(to world: inout Diorama) {
        let share = min(1, (clock - walk.startedAt) / Adventure.Walk.legTime), start = Self.stops[walk.from], end = Self.stops[walk.to], isWalking = share < 1
        let spot = start + (end - start) * Float(share) + Vector(0, Float(2.6 + sin(share * .pi) * 7), 2)
        let turn = isWalking ? Heading(Double(end.x - start.x), 0.5 * Double(abs(end.x - start.x)) + 0.1) : Heading(0.1, 1)
        HeroFigure(heroClass: journey.heroClass ?? .knight, clock: clock, pose: isWalking ? .walking : .standing).add(to: &world, at: spot, facing: turn, size: 0.72)
    }

    private func paintNames(with pen: inout Pen) {
        for (index, stage) in Stage.all.enumerated() where stage.kind != .camp && !stage.hasBoss {
            guard let spot = Self.eye.onScreen(Self.stops[index] + Vector(0, 2, 0))?.place else { continue }
            pen.writeClearly("\(stage.number)", x: spot.x, y: spot.y, size: 1.4, pen.tone.gray(journey.isOpen(stage) ? 1 : 0.45))
        }
        let isSecondOpen = journey.isOpen(Stage.all[7])
        for (world, x) in [(1, 33.0), (2, 100)] { pen.writeClearly("WORLD \(world)", x: x, y: 6, size: 1.8, pen.tone.gray(world == 1 || isSecondOpen ? 1 : 0.5)) }
        if !isSecondOpen { pen.writeClearly("Win the tower in world 1 to cross", x: 100, y: 8, pen.tone.gray(0.7)) }
    }
}
