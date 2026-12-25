import Foundation

/// The four places outside: what stands around in them, the water, and the mountains behind. Put together once.
final class PlaceArt: Sendable {
    static func of(_ place: Place) -> PlaceArt { all[place.number - 1] }

    private static let all = Place.allCases.map(PlaceArt.init)

    /// A bit of grass, or something like it, that bends when somebody walks by.
    private struct Tuft: Sendable {
        let spot: Vector
        let letters: [UInt8]
        let color: Glow
        let sways: Bool
    }

    private let place: Place
    private let sky: Sky
    private let ground: Ground
    private let solids: [Solid]
    private let shades: [Diorama.Shade]
    private let tufts: [Tuft]

    private init(_ place: Place) {
        self.place = place
        sky = Sky(Self.look(of: place))
        var ground = Self.ground(of: place)
        ground.remember()
        self.ground = ground
        var dice = Dice(seed: UInt64(place.number * 77))
        var stage = Diorama(eye: Eye(at: .zero, lookingDown: 0, spread: 1))
        Self.plant(place, on: &stage, ground, &dice)
        solids = stage.solids
        shades = stage.shades
        tufts = Self.sow(place, ground, &dice)
    }

    /// Everything that is there before anybody comes.
    func diorama(eye: Eye, clock: Double, passers: [Position] = []) -> Diorama {
        var diorama = Diorama(eye: eye)
        diorama.clock = clock
        diorama.sky = sky
        diorama.skyShift = (Double(eye.place.x) - 75) * 0.0011
        diorama.beacon = 0.32 + 0.68 * Signal.repeating(at: clock)
        diorama.ground = ground
        diorama.haze = sky.look.low
        // Only what can be seen, and not what you would look through.
        func isInSight(_ spot: Vector, _ size: Float) -> Bool {
            let away = eye.place.z - spot.z
            return away > 22 && abs(spot.x - eye.place.x) - size < away * eye.spread * 1.15
        }
        diorama.solids = solids.filter { isInSight($0.middle, $0.right.length + $0.up.length + $0.front.length) }
        diorama.shades = shades.filter { isInSight($0.middle, $0.halfWidth) }
        if place == .productionCave {
            diorama.moonlight = 0.5
            diorama.dusk = 0.24
            for water in ground.waters { diorama.lamp(at: Vector(water.middle.x, 5, water.middle.z), Ink(0xFF8A3D), reach: 24, 0.85 + 0.1 * sin(clock * 2.3 + Double(water.middle.x))) }
        }
        for tuft in tufts where isInSight(tuft.spot, 1) {
            var spot = tuft.spot
            if tuft.sways {
                spot.x += Float(sin(clock * 1.4 + Double(spot.x) * 0.09)) * 0.35
                if passers.contains(where: { ($0.raised() - spot).length < 6 }) { spot.x += Float(sin(clock * 21)) * 0.8 }
            }
            diorama.writings.append(.init(place: spot, letters: tuft.letters, color: tuft.color))
        }
        return diorama
    }

    // MARK: The land

    private static func look(of place: Place) -> Sky.Look {
        switch place {
        case .backlogFields:
            return Sky.Look(top: Glow(0.004, 0.006, 0.012), low: Glow(0.063, 0.084, 0.126), rock: Glow(0.42, 0.47, 0.58), snow: Glow(0.86, 0.92, 1), hills: Glow(0.1, 0.15, 0.17), peak: (0.17, 0.155), seed: 1)
        case .legacyWoods:
            return Sky.Look(top: Glow(0.004, 0.006, 0.012), low: Glow(0.05, 0.097, 0.097), rock: Glow(0.36, 0.47, 0.47), snow: Glow(0.8, 0.94, 0.92), hills: Glow(0.06, 0.14, 0.12), peak: (0.05, 0.16), seed: 5)
        case .dependencySwamp:
            return Sky.Look(top: Glow(0.004, 0.006, 0.012), low: Glow(0.101, 0.071, 0.126), rock: Glow(0.47, 0.41, 0.55), snow: Glow(0.93, 0.87, 1), hills: Glow(0.13, 0.1, 0.18), peak: (-0.08, 0.165), seed: 9)
        case .productionCave:
            return Sky.Look(top: Glow(0.004, 0.006, 0.012), low: Glow(0.071, 0.084, 0.126), rock: Glow(0.44, 0.38, 0.38), snow: Glow(0.9, 0.93, 1), hills: Glow(0.1, 0.11, 0.14), peak: (0.02, 0.17), seed: 12, isCave: true)
        }
    }

    private static func ground(of place: Place) -> Ground {
        let waters = place.pools.enumerated().map { index, pool in
            Ground.Water(middle: pool.middle.raised(), halfWidth: Float(pool.halfWidth), halfDepth: Float(pool.halfWidth) * 0.86, seed: Float(index) * 7)
        }
        // The lake that the mountain looks into.
        let lake: Float = place == .productionCave ? -.infinity : 5
        switch place {
        case .backlogFields: return Ground(kind: .soil, near: Glow(0.2, 0.26, 0.23), far: Glow(0.13, 0.18, 0.2), waters: waters, waterColor: Glow(0.03, 0.05, 0.08), lakeEdge: lake)
        case .legacyWoods: return Ground(kind: .soil, near: Glow(0.2, 0.25, 0.19), far: Glow(0.1, 0.16, 0.15), waters: waters, waterColor: Glow(0.02, 0.06, 0.07), lakeEdge: lake)
        case .dependencySwamp: return Ground(kind: .soil, near: Glow(0.24, 0.21, 0.28), far: Glow(0.17, 0.14, 0.21), waters: waters, waterColor: Glow(0.05, 0.04, 0.09), lakeEdge: lake)
        case .productionCave: return Ground(kind: .stone, near: Glow(0.27, 0.24, 0.24), far: Glow(0.15, 0.13, 0.14), waters: waters, waterColor: Glow(0.1, 0.03, 0.01), heat: 1)
        }
    }

    // MARK: What grows and stands there

    private static func plant(_ place: Place, on stage: inout Diorama, _ ground: Ground, _ dice: inout Dice) {
        let count = place == .legacyWoods ? 46 : (place == .backlogFields ? 24 : 26)
        var spots: [Vector] = []
        for _ in 0..<900 where spots.count < count {
            // Behind the field and on both sides, never in it.
            let isBehind = Int.random(in: 0..<10, using: &dice) < 6
            let x = isBehind ? Float.random(in: -70...220, using: &dice) : (Bool.random(using: &dice) ? .random(in: -45...(-7), using: &dice) : .random(in: 158...196, using: &dice))
            let z = isBehind ? Float.random(in: 9...21, using: &dice) : .random(in: 22...92, using: &dice)
            let spot = Vector(x, 0, z)
            guard spots.allSatisfy({ ($0 - spot).length > 9 }), ground.shore(x, z) > 1.1 else { continue }
            // Leaves a gap to look at the mountain through.
            if isBehind, place != .legacyWoods, (50...118).contains(x), Int.random(in: 0..<4, using: &dice) > 0 { continue }
            spots.append(spot)
        }
        for (index, spot) in spots.enumerated() {
            let size = Double.random(in: 0.8...1.35, using: &dice)
            let model: Model
            switch place {
            case .backlogFields: model = index % 4 == 0 ? Plants.roundTree(&dice) : Plants.pine(&dice)
            case .legacyWoods: model = index % 5 == 0 ? Plants.deadTree(&dice) : Plants.pine(&dice)
            case .dependencySwamp: model = index % 3 == 0 ? Plants.mushroom(&dice) : Plants.deadTree(&dice)
            case .productionCave: model = Plants.spike(&dice)
            }
            stage.add(model, at: spot, facing: Heading(angle: .random(in: 0...6, using: &dice)), size: size)
            stage.shade(at: spot, halfWidth: 6 * size, strength: 0.6)
        }
        if place == .backlogFields { stage.solids += fence().solids }
    }

    private static func fence() -> Model {
        var model = Model()
        let wood = Material(Ink(0x9A9384), 0.6)
        for post in 0..<15 where post != 6 && post != 7 && post != 8 {
            let x = Double(post) * 13 - 18
            model.block(x, 2.6, 22.6, 0.6, 2.8, 0.5, lean: sin(Double(post) * 2.7) * 0.07, wood)
            guard post != 14, post != 5 else { continue }
            for up in [1.9, 4.1] { model.rod(Vector(Float(x), Float(up), 23), Vector(Float(x + 13), Float(up + sin(Double(post)) * 0.3), 23), 0.8, wood) }
        }
        return model
    }

    private static func sow(_ place: Place, _ ground: Ground, _ dice: inout Dice) -> [Tuft] {
        let kinds: [String], color: Glow
        switch place {
        case .backlogFields: (kinds, color) = (["\"", "'", "\\|/", ",", "v", "\\/", ".,", "\"'"], Glow(0.46, 0.62, 0.5))
        case .legacyWoods: (kinds, color) = (["\"", "*", "\\|/", ",.", "v", "%", "'"], Glow(0.4, 0.58, 0.44))
        case .dependencySwamp: (kinds, color) = (["|", "\\|", "|/", ",", "o", "\"", "."], Glow(0.56, 0.47, 0.66))
        case .productionCave: (kinds, color) = (["^", ".", ",", "o", ":", "_"], Glow(0.55, 0.46, 0.44))
        }
        var tufts: [Tuft] = []
        for _ in 0..<430 {
            let x = Float.random(in: -55...205, using: &dice), z = Float.random(in: 2...102, using: &dice)
            guard ground.shore(x, z) > 1.06 else { continue }
            let kind = kinds.randomElement(using: &dice)!
            tufts.append(Tuft(spot: Vector(x, 0.5, z), letters: Array(kind.utf8), color: color * Float.random(in: 0.5...1.05, using: &dice), sways: place != .productionCave && kind.count > 1))
        }
        return tufts
    }
}

enum Plants {
    static func pine(_ dice: inout Dice) -> Model {
        var model = Model()
        let needles = Material(Ink(0x5F8274), 0.62, edge: Ink(0x3A5A55)).rough, tall = Double.random(in: 0.85...1.25, using: &dice)
        model.cone(0, 2.5, 0, 1.1, top: 0.8, 2.6, Material(Ink(0x7D6A5C), 0.5))
        for (up, radius, high) in [(7.0, 6.4, 3.8), (12, 5, 3.6), (16.8, 3.5, 3.4)] { model.cone(0, up * tall, 0, radius, top: 0.12, high * tall, needles) }
        return model
    }

    static func roundTree(_ dice: inout Dice) -> Model {
        var model = Model()
        let leaves = Material(Ink(0x7A947B), 0.6, edge: Ink(0x4B6355)).rough
        model.cone(0, 4, 0, 1.3, top: 0.6, 4.2, Material(Ink(0x86705F), 0.5))
        for (x, up, z, size) in [(0.0, 12.0, 0.0, 5.6), (-4, 9.6, 1, 4), (4, 10, 1.4, 4.2), (1, 15.4, -1, 3.8)] {
            model.ball(x + .random(in: -0.6...0.6, using: &dice), up, z, size, size * 0.86, size, leaves)
        }
        return model
    }

    static func deadTree(_ dice: inout Dice) -> Model {
        var model = Model()
        let bark = Material(Ink(0x958A97), 0.55, edge: Ink(0x4E4658)).rough, bend = Float.random(in: -2...2, using: &dice)
        let fork = Vector(bend, 9, 0), top = Vector(bend * 1.8, 17, 0)
        model.rod(.zero, fork, 3, end: 2, bark)
        model.rod(fork, top, 2, end: 0.5, bark)
        for (side, up) in [(-1.0, 8.0), (1, 10.5), (-1, 13)] {
            let start = fork + (top - fork) * Float(max(0, (up - 9) / 8)), knee = start + Vector(Float(side) * 4.5, 2.6, Float.random(in: -2...2, using: &dice))
            model.rod(start, knee, 1.1, end: 0.8, bark)
            model.rod(knee, knee + Vector(Float(side) * 1.6, 4, 0), 0.8, end: 0.25, bark)
        }
        return model
    }

    static func mushroom(_ dice: inout Dice) -> Model {
        var model = Model()
        let tall = Double.random(in: 5...9, using: &dice)
        model.cone(0, tall / 2, 0, 1.5, top: 0.7, tall / 2, Material(Ink(0xB9ADBF), 0.6))
        model.ball(0, tall, 0, 5.4, 2.8, 5.4, Material(Ink(0x8D6FA3), 0.6, edge: Ink(0xB48BD0)))
        for spot in 0..<4 { model.ball(cos(Double(spot) * 1.7) * 3.2, tall + 1.9, sin(Double(spot) * 1.7) * 3.2, 0.8, 0.5, 0.8, .light(Ink(0xD9C4F0), 0.75)) }
        return model
    }

    static func spike(_ dice: inout Dice) -> Model {
        var model = Model()
        let rock = Material(Ink(0x9A8B88), 0.6, edge: Ink(0x6B4A40)).rough
        for index in 0..<3 {
            let high = Double.random(in: 3...9, using: &dice) / (index == 0 ? 0.7 : 1)
            model.cone(Double(index) * 3.6 - 3.4, high, Double(index % 2) * 2.4, 2.7, top: 0.06, high, lean: .random(in: -0.12...0.12, using: &dice), rock)
        }
        return model
    }
}
