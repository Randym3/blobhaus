import Foundation

/// The places of the story that nobody walks through: two windows, a desk, black water, and the top of the mountain.
enum SetArt {
    /// The mountain, clear and high, as it looks when you wait for its light.
    static let night = Sky(Sky.Look(
        top: Glow(0.004, 0.006, 0.012), low: Glow(0.06, 0.08, 0.125), rock: Glow(0.42, 0.47, 0.58), snow: Glow(0.86, 0.92, 1), hills: Glow(0.09, 0.13, 0.16), peak: (0.17, 0.185), seed: 1
    ))

    private static let wood = Material(Ink(0x9A7E68), 0.5), wall = Material(Ink(0x7D8296), 0.42), trim = Material(Ink(0xA9AFC0), 0.6)

    static func boards(_ near: Glow = Glow(0.3, 0.24, 0.2), upTo backEdge: Float = -.infinity) -> Ground {
        Ground(kind: .planks, near: near, far: near * 0.6, backEdge: backEdge)
    }

    // MARK: A window from inside

    /// The wall is where `z` is 0, and the window is in its middle.
    static func window(eye: Eye, clock: Double, signal: Double) -> Diorama {
        var world = Diorama(eye: eye)
        world.clock = clock
        world.sky = night
        world.beacon = signal
        world.ground = boards(upTo: 0)
        world.moonlight = 0.55
        world.dusk = 0.16
        var room = Model()
        for side in [-1.0, 1] { room.block(side * 68, 24, -1, 36, 24, 1, wall) }
        room.block(0, 4, -1, 33, 4, 1, wall)
        room.block(0, 44, -1, 33, 6, 1, wall)
        // A frame, a cross in it, and a sill to put things on.
        for x in [-32.0, 0, 32] { room.block(x, 23, 0.4, x == 0 ? 0.6 : 1.2, 15, 0.8, trim) }
        for up in [8.4, 23, 37.6] { room.block(0, up, 0.4, 33, up == 23 ? 0.6 : 1.2, 0.8, trim) }
        room.block(0, 8.6, 2.6, 36, 0.7, 3, wood)
        world.add(room, at: Vector(75, 0, 0))
        return world
    }

    // MARK: Mochi's desk

    static let lampHead = Vector(52, 24, 1)

    static func desk(clock: Double, signal: Double) -> Diorama {
        var world = Diorama(eye: Eye(at: Vector(75, 40, 74), lookingDown: 0.5, spread: 0.66))
        world.clock = clock
        world.moonlight = 0.22
        world.dusk = 0.08
        // The top of the desk fills the picture, so it is the ground.
        world.ground = boards(Glow(0.42, 0.31, 0.24), upTo: -14)
        var things = Model()
        things.block(75, 26, -15, 90, 30, 1, wall)
        // The lamp with the bad wire.
        let metal = Material(Ink(0xB9BFCC), 0.65, polish: 0.6)
        things.cone(40, 0.8, -2, 5, top: 0.9, 0.8, metal)
        things.path([Vector(40, 1, -2), Vector(36, 14, -2), Vector(47, 25, 0)], 1, metal)
        things.cone(51, 24.6, 1, 5.2, top: 0.4, 3, lean: 0.5, Material(Ink(0xD9A25A), 0.7, edge: Ink(0xFFC45C)))
        things.ball(52.4, 21.8, 1.4, 2.1, .light(Ink(0xFFE9B8), Float(0.25 + 1.1 * signal)))
        // The laptop sleeps.
        things.block(100, 0.5, -4, 10, 0.5, 6.4, turn: -0.25, metal)
        things.block(101.6, 6.6, -10.2, 10, 6.2, 0.5, tip: -0.2, turn: -0.25, metal)
        things.block(101.5, 6.6, -9.6, 9, 5.4, 0.3, tip: -0.2, turn: -0.25, Material(Ink(0x1A1D28), 0.4))
        things.cone(26, 2.6, 6, 2.6, top: 1.1, 2.6, Material(Ink(0xE4E7F0), 0.7))
        world.add(things, at: .zero)
        world.lamp(at: lampHead + Vector(4, -2, 6), Ink(0xFFC98A), reach: 22, 0.25 + 1.9 * signal)
        world.shade(at: Vector(100, 1, -2), halfWidth: 11)
        return world
    }

    // MARK: The old house

    /// The house with the one lit window. Somebody behind it does sums.
    static func litWindow(clock: Double) -> Diorama {
        var world = Diorama(eye: Eye(at: Vector(75, 17, 76), lookingDown: 0.1, spread: 0.72))
        world.clock = clock
        world.sky = night
        world.skyShift = -0.62
        world.ground = Ground(kind: .soil, near: Glow(0.2, 0.26, 0.23), far: Glow(0.13, 0.18, 0.2))
        world.moonlight = 0.7
        let stone = Material(Ink(0x8A8E9C), 0.4).rough, flicker = 0.9 + 0.1 * sin(clock * 7) * sin(clock * 3.1)
        var house = Model()
        for (x, up, wide, high) in [(-32.0, 19.0, 15.0, 19.0), (32, 19, 15, 19), (0, 4, 18, 4), (0, 35, 18, 4)] { house.block(x, up, 0, wide, high, 1.6, stone) }
        for x in [-17.4, 0, 17.4] { house.block(x, 19.5, 1.4, x == 0 ? 0.5 : 1, 12, 0.8, trim) }
        for up in [7.6, 31.4] { house.block(0, up, 1.4, 18.4, 0.9, 1.2, trim) }
        house.block(0, 43, -6, 52, 3, 12, tip: 0.4, Material(Ink(0x6A5F5C), 0.45).rough)
        // The back of the room, and papers up to the ceiling.
        house.block(0, 20, -20, 24, 22, 0.6, Material(Ink(0xB98A5C), 0.42))
        for (pile, x) in [-14.5, -9.5, 10.5, 15].enumerated() {
            for sheet in 0..<(9 - pile % 3) { house.block(x + Double((sheet * 7 + pile) % 3) * 0.4, 9 + Double(sheet) * 1.5, -12, 2.4, 0.55, 2, turn: Double(sheet % 4) * 0.1, Material(Ink(0xD8CDB6), 0.6)) }
        }
        house.block(0, 7.4, -6, 17, 0.7, 4, wood)
        house.cone(9, 9.2, -4, 0.8, top: 0.9, 1.4, Material(Ink(0xE9DCC4), 0.8))
        house.add(Flame.model(clock: clock, size: 0.8), at: Vector(9, 10.4, -4))
        var old = BlobModel(color: Ink(0xE8C08A), body: Ink(0x8A7A68), radius: 6)
        if clock.truncatingRemainder(dividingBy: 2.6) < 1.2 { old.eyes = .closed }
        var sitter = old.model()
        for side in [-1.0, 1] { sitter.ball(side * 2.3, old.middle + 1.2, 5.6, 2, 2, 0.5, .bubble(Ink(0xFFE0A8), 1.1)) }
        house.add(sitter, at: Vector(-2, 7.4, -9))
        world.add(house, at: Vector(82, 0, 0))
        world.lamp(at: Vector(91, 14, -3), Ink(0xFFB24A), reach: 17, 2.2 * flicker)
        world.lamp(at: Vector(82, 14, 10), Ink(0xFFB24A), reach: 14, 0.9 * flicker)
        return world
    }

    // MARK: The crossing

    static let bridgeHeight = 1.6

    /// Water that looks like nothing, and a shore on both sides.
    static func water(clock: Double, signal: Double) -> Diorama {
        var world = Diorama(eye: Eye(at: Vector(75, 17, 138), lookingDown: 0.11, spread: 0.74))
        world.clock = clock
        world.sky = night
        world.beacon = 0.1 + 0.9 * signal
        world.ground = Ground(kind: .soil, near: .zero, far: .zero, waterColor: Glow(0.015, 0.02, 0.035), isSea: true)
        world.moonlight = 0.5
        world.dusk = 0.14
        let rock = Material(Ink(0x7A8190), 0.45, edge: Ink(0x4B5568)).rough
        var shores = Model()
        for (x, wide) in [(-2.0, 26.0), (152, 26)] { shores.ball(x, -2.6, 62, wide, 4.6, 16, rock) }
        for (x, z, size) in [(-4.0, 52.0, 5.0), (8, 48, 3), (150, 50, 6), (139, 47, 3.4)] { shores.ball(x, 1.6, z, size, rock) }
        world.add(shores, at: .zero)
        return world
    }

    // MARK: On the mountain

    static let glass = Vector(75, 25, 4)

    /// The round room, and the mirror that fills it.
    static func mirror(clock: Double, signal: Double) -> Diorama {
        var world = Diorama(eye: Eye(at: Vector(75, 17, 84), lookingDown: 0.05, spread: 0.68))
        world.clock = clock
        world.ground = Ground(kind: .stone, near: Glow(0.24, 0.25, 0.3), far: Glow(0.14, 0.15, 0.2), backEdge: -6)
        world.moonlight = 0.35
        world.dusk = 0.1
        world.haze = .zero
        let stone = Material(Ink(0x7D8190), 0.42).rough, brass = Material(Ink(0xD8B070), 0.7, edge: Ink(0xFFC45C), polish: 0.8)
        var room = Model()
        room.block(75, 28, -9, 80, 34, 1, stone)
        for x in [26.0, 38, 112, 124] { room.cone(x, 24, -4, 3, top: 0.9, 26, stone) }
        // The rim, and glass that somebody carried up in forty trips.
        for step in 0..<30 {
            let angle = Double(step) / 30 * 2 * .pi, next = Double(step + 1) / 30 * 2 * .pi
            func rim(_ angle: Double) -> Vector { glass + Vector(Float(cos(angle) * 21), Float(sin(angle) * 21), 0.6) }
            room.rod(rim(angle), rim(next), 1.8, brass)
        }
        room.ball(75, 25, 2, 20.4, 20.4, 1.6, Material(Ink(0x9FB0C8), Float(0.3 + 0.25 * signal), edge: Ink(0xFFD98A), shining: Float(0.05 + 0.4 * signal), polish: 1))
        for (from, to) in [((-9.0, 14.0), (4.0, 2.0)), ((4, 2), (-3, -13)), ((4, 2), (17, 6)), ((-3, -13), (12, -12)), ((-9, 14), (-18, 0))] {
            room.rod(glass + Vector(Float(from.0), Float(from.1), 0.4), glass + Vector(Float(to.0), Float(to.1), 0.4), 0.4, Material(Ink(0x2A2E3A), 0.3))
        }
        for side in [-1.0, 1] { room.rod(Vector(Float(75 + side * 14), 0, 8), Vector(Float(75 + side * 14), 11, 4), 2, brass) }
        world.add(room, at: .zero)
        // What the glass borrows, it gives away again.
        world.lamp(at: glass + Vector(0, 0, 14), Ink(0xFFD98A), reach: 26, 2.4 * signal)
        return world
    }

    /// Where home is, seen from the mountain.
    static let home = Vector(75, 1, -330)

    /// The whole way at once: caves, water, woods, fields, and the edge of what Mochi knew.
    static func below(clock: Double, signal: Double) -> Diorama {
        var world = Diorama(eye: Eye(at: Vector(75, 96, 130), lookingDown: 0.24, spread: 0.7))
        world.clock = clock
        world.sky = below
        world.ground = Ground(kind: .soil, near: .zero, far: .zero, waterColor: Glow(0.02, 0.028, 0.045), isSea: true)
        world.moonlight = 0.8
        world.hazeStart = 200
        world.hazeLength = 900
        world.solids = land
        world.lamp(at: home + Vector(0, 6, 10), Ink(0xFFB24A), reach: 26, 2.6 * signal)
        return world
    }

    private static let below = Sky(Sky.Look(
        top: Glow(0.004, 0.006, 0.012), low: Glow(0.05, 0.068, 0.11), rock: Glow(0.2, 0.24, 0.3), snow: Glow(0.4, 0.45, 0.5), hills: Glow(0.05, 0.07, 0.09), peak: (-3, 0.05), seed: 21
    ))

    private static let land: [Solid] = {
        var dice = Dice(seed: 8), model = Model()
        let ground = Material(Ink(0x6F8478), 0.4, edge: Ink(0x3F5550)).rough, trees = Material(Ink(0x5F7F74), 0.5, edge: Ink(0x37504C)).rough, rock = Material(Ink(0x8A8E9C), 0.45).rough
        let islands: [(x: Double, z: Double, wide: Double, deep: Double)] = [(75, -330, 190, 70), (10, -190, 80, 40), (160, -170, 90, 42), (70, -70, 70, 26), (190, -60, 50, 26), (-40, -60, 56, 30)]
        for island in islands {
            model.ball(island.x, -4, island.z, island.wide, 8, island.deep, ground)
            for _ in 0..<Int(island.wide / 5) {
                let angle = Double.random(in: 0...6.28, using: &dice), share = Double.random(in: 0.1...0.8, using: &dice), size = Double.random(in: 3.4...6, using: &dice)
                let x = island.x + cos(angle) * island.wide * share, z = island.z + sin(angle) * island.deep * share
                guard hypot(x - 75, z + 330) > 26 else { continue }
                model.cone(x, 3 + size, z, size * 0.8, top: 0.05, size * 1.5, Int.random(in: 0..<4, using: &dice) == 0 ? rock : trees)
            }
        }
        model.block(75, 7, -334, 7, 4, 5, Material(Ink(0x9A7E68), 0.6))
        model.cone(75, 13.6, -334, 9, top: 0, 3, Material(Ink(0x6A5F5C), 0.6))
        // The ledge you stand on.
        model.ball(75, 63, 80, 44, 9, 17, rock)
        return model.solids
    }()
}
