import Foundation

/// One outside place. Everything that never moves is in `backdrop`, which is painted once: the sky, the hills, the trees,
/// the ground, and their shadows. Grass, water, and lights move, so they are painted every time and are kept simple.
struct Scenery: Sendable {
    let place: Place
    let lighting: Lighting
    let land: Land
    let backdrop: Picture
    /// Grass by depth. Each group shares a color, which makes it quick to draw.
    private let grass: [[Blade]]

    /// A stem of grass that leans with the wind.
    private struct Blade: Sendable {
        let x: Double
        let y: Double
        let height: Double
        let lean: Double
    }

    static func of(_ place: Place, _ lighting: Lighting) -> Scenery { all[place.rawValue + lighting.rawValue]! }

    var name: String { place.rawValue + lighting.rawValue }

    private static let all: [String: Scenery] = {
        var all: [String: Scenery] = [:]
        for place in Place.allCases {
            for lighting in [Lighting.night, .day] {
                let scenery = Scenery(place, lighting)
                all[scenery.name] = scenery
            }
        }
        return all
    }()

    private static let horizon = 12.0
    private static let width = Double(FloorPlan.columns), depth = Double(FloorPlan.rows)

    private init(_ place: Place, _ lighting: Lighting) {
        self.place = place
        self.lighting = lighting
        land = .of(place, lighting)
        var dice = Dice(seed: UInt64(place.rawValue.count * 31))
        let isCave = place == .productionCave, pools = place.pools
        let tufts = (0..<(isCave ? 14 : 62)).flatMap { _ -> [Blade] in
            let x = Double.random(in: 2...148, using: &dice), y = Double.random(in: 14...45, using: &dice)
            guard !pools.contains(where: { $0.contains(Position(x: x, y: y)) }) else { return [] }
            // Three stems from one root.
            return [-1.0, 0, 1].map { side in Blade(x: x + side * 0.7, y: y, height: .random(in: 2...3.6, using: &dice) - abs(side) * 0.7, lean: side * 0.28) }
        }
        let border = isCave ? [] : (0..<150).map { index in
            Blade(x: Double(index) + .random(in: -0.5...0.5, using: &dice), y: Self.horizon + .random(in: -0.2...0.9, using: &dice), height: .random(in: 2.4...5, using: &dice), lean: .random(in: -0.25...0.25, using: &dice))
        }
        grass = [border.filter { $0.y < Self.horizon + 0.35 }, border.filter { $0.y >= Self.horizon + 0.35 }, tufts]

        var brush = Brush(columns: Self.width, rows: Self.depth, tone: .of(lighting))
        brush.colorfulness = Calm.places
        let painter = BackdropPainter(place: place, land: land, isNight: lighting == .night, horizon: Self.horizon, width: Self.width, depth: Self.depth)
        painter.paint(with: &brush, &dice)
        backdrop = brush.picture
    }

    // MARK: Moving parts

    /// `passers` push the grass aside as they go through it.
    /// Grass below `lastRow` of the screen is left out, because something covers it.
    func paintMovingParts(with brush: inout Brush, clock: Double, passers: [Position], lastRow: Double = Camera.rows) {
        let lens = brush.lens
        for pool in place.pools { paintWater(of: pool, with: &brush, clock: clock) }
        for (depth, blades) in grass.enumerated() {
            let color = [land.grass.mixed(with: land.nearHill, 0.55), land.grass.mixed(with: land.groundFar, 0.3), land.grass][depth]
            let seen = blades.filter { blade in
                let root = lens.onScreen(Position(x: blade.x, y: blade.y))
                return root.x > -4 && root.x < lens.columns + 4 && root.y > 0 && root.y - blade.height * lens.zoom < lastRow
            }
            brush.shapes(seen.map { shape(of: $0, clock: clock, push: depth == 2 ? Self.push(on: $0, by: passers) : 0) }, .flat(color))
        }
        switch place {
        case .backlogFields: paintSmoke(with: &brush, clock: clock)
        case .legacyWoods, .dependencySwamp: paintFireflies(with: &brush, clock: clock)
        case .productionCave: paintTorches(with: &brush, clock: clock)
        }
    }

    /// Wide at the root, and pointed where the wind has it.
    private func shape(of blade: Blade, clock: Double, push: Double) -> [Position] {
        let wind = sin(clock * 1.4 + blade.x * 0.11) * 0.28 + sin(clock * 2.9 + blade.x * 0.31) * 0.12
        let bend = (wind + push + blade.lean) * blade.height
        return [
            Position(x: blade.x - 0.3, y: blade.y), Position(x: blade.x - 0.2 + bend * 0.32, y: blade.y - blade.height * 0.28),
            Position(x: blade.x + bend, y: blade.y - blade.height / 2 + abs(bend) * 0.08), Position(x: blade.x + 0.22 + bend * 0.3, y: blade.y - blade.height * 0.26), Position(x: blade.x + 0.3, y: blade.y),
        ]
    }

    private static func push(on blade: Blade, by passers: [Position]) -> Double {
        for passer in passers where abs(passer.x - blade.x) < 7 && abs(passer.y - blade.y) < 2.2 {
            let distance = passer.x - blade.x
            return (distance > 0 ? -1.1 : 1.1) * (1 - abs(distance) / 7)
        }
        return 0
    }

    /// Short lines of light that drift over the water, and a few letters that float in it.
    private func paintWater(of pool: Pool, with brush: inout Brush, clock: Double) {
        var bright: [[Position]] = [], faint: [[Position]] = []
        for line in 0..<8 {
            let depth = (Double(line) + 0.5) / 8 * 2 - 1, reach = (1 - depth * depth).squareRoot() * (pool.halfWidth - 2.5)
            for part in 0..<3 {
                let drift = (clock * 0.035 + Double(part) / 3 + Double(line) * 0.37).truncatingRemainder(dividingBy: 1)
                // Longest in the middle of its trip, so none of them pops up or vanishes.
                let middle = -reach + 2 * reach * drift, half = sin(drift * .pi) * (1.4 + 0.6 * sin(Double(line * 3 + part)))
                let y = pool.middle.y + depth * pool.halfWidth / 2 + sin(clock * 1.3 + Double(line)) * 0.12
                let wave = [Position(x: pool.middle.x + middle - half, y: y), Position(x: pool.middle.x + middle, y: y - 0.12), Position(x: pool.middle.x + middle + half, y: y)]
                if (line + part) % 3 == 0 { bright.append(wave) } else { faint.append(wave) }
            }
        }
        brush.lines(faint, isSmooth: true, width: 0.4, land.shine, opacity: 0.28)
        brush.lines(bright, isSmooth: true, width: 0.45, land.shine, opacity: 0.7)
        brush.letters { strokes in
            for index in 0..<5 {
                let angle = Double(index) * 2.5 + clock * 0.05, reach = pool.halfWidth * (0.3 + 0.12 * Double(index))
                strokes.put(UInt8(ascii: index % 2 == 0 ? "0" : "1"), x: pool.middle.x + cos(angle) * reach, y: pool.middle.y + sin(angle) * reach / 2, size: 0.9, land.shine, opacity: 0.4 + 0.2 * sin(clock + angle * 3))
            }
        }
    }

    private func paintSmoke(with brush: inout Brush, clock: Double) {
        for puff in 0..<6 {
            let age = (clock * 0.2 + Double(puff) / 6).truncatingRemainder(dividingBy: 1), size = 0.7 + age * 2
            brush.shape(
                ovalPoints(x: 20.6 + age * 8 + sin(clock + Double(puff) * 2) * age * 1.6, y: 4.6 - age * 4.4, halfWidth: size, halfHeight: size / 2), isSmooth: true,
                .flat(Ink(0xD6DEF2), 0.4 * (1 - age))
            )
        }
    }

    private func paintFireflies(with brush: inout Brush, clock: Double) {
        for index in 0..<16 {
            let phase = Double(index) * 2.4, brightness = sin(clock * 1.7 + phase)
            guard brightness > 0 else { continue }
            let x = 8 + Double((index * 41) % 134) + sin(clock * 0.6 + phase) * 4, y = 14 + Double((index * 7) % 28) + cos(clock * 0.5 + phase) * 1.5
            brush.glow(x: x, y: y, up: 5, radius: 3.2, Ink(0xFFD23F), 0.5 * brightness)
            brush.shape(ovalPoints(x: x, y: y - 2.5, halfWidth: 0.35, halfHeight: 0.18), isSmooth: true, .flat(Ink(0xFFF0B0), brightness))
        }
    }

    private func paintTorches(with brush: inout Brush, clock: Double) {
        for (number, x) in BackdropPainter.torches.enumerated() {
            let flicker = 0.75 + 0.25 * sin(clock * 9 + Double(number) * 2) * sin(clock * 5.3)
            brush.glow(x: x, y: 9, up: 3, radius: 24, brush.tone.ember, 0.4 * flicker)
            FlameArt(clock: clock + Double(number), size: 0.62).paint(with: &brush, x: x, y: 8.8)
        }
    }
}

/// A fire: three tongues inside each other, and sparks.
struct FlameArt {
    let clock: Double
    var size = 1.0

    func paint(with brush: inout Brush, x: Double, y: Double) {
        let colors = [Ink(0xE8481C), Ink(0xFF9A2E), Ink(0xFFE58A)]
        for (layer, color) in colors.enumerated() {
            let share = 1 - Double(layer) * 0.3, tall = (9 + sin(clock * 11 + Double(layer)) * 1.1) * share * size, wide = 2.9 * share * size
            let lean = sin(clock * 7 + Double(layer) * 0.8) * 0.9 * size * share
            brush.shape([
                (x - wide * 0.7, y), (x - wide, y - tall * 0.13), (x - wide * 0.45 + lean * 0.3, y - tall * 0.3), (x + lean, y - tall * 0.54),
                (x + wide * 0.5 + lean * 0.4, y - tall * 0.27), (x + wide, y - tall * 0.12), (x + wide * 0.7, y),
            ], isSmooth: true, .down([.init(color, 0.55), .init(color, at: 0.5)]))
        }
        brush.letters { strokes in
            for spark in 0..<6 {
                let age = (clock * 0.9 + Double(spark) * 0.618).truncatingRemainder(dividingBy: 1)
                strokes.put(UInt8(ascii: age < 0.5 ? "*" : "."), x: x + sin(Double(spark) * 2.2 + clock * 3) * 2.4 * size, y: y, up: (4 + age * 9) * size, size: 0.8 * size, colors[1], opacity: 1 - age)
            }
        }
    }
}
