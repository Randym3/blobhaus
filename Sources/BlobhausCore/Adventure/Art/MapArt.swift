import Foundation

/// Both worlds on one map: two islands in the sea with a bridge between them.
struct MapArt {
    let journey: Journey
    let walk: Adventure.Walk
    let clock: Double

    /// Where the stops are, in walking order.
    private static let stops: [Position] = [
        (14, 33), (29, 37), (42, 31), (29, 25), (15, 18), (35, 15), (56, 19),
        (92, 23), (99, 33), (115, 37), (130, 31), (114, 24), (121, 15), (138, 19),
    ].map { Position(x: $0.0, y: $0.1) }

    static func stop(under pointer: Position) -> Int? {
        stops.indices.first { stops[$0].distance(to: pointer) < 7 }
    }

    // MARK: Painted once

    static func backdrop(_ lighting: Lighting) -> Picture { lighting == .night ? night : day }

    private static let night = paintedBackdrop(.night), day = paintedBackdrop(.day)

    private struct Island {
        let middle: Position
        let halfWidth: Double
        let halfHeight: Double
        let ground: Ink
        let leaf: Ink
        let seed: Double

        func edge(_ angle: Double, _ share: Double = 1) -> Position {
            let reach = share * (1 + 0.05 * sin(angle * 3 + seed) + 0.04 * sin(angle * 5 + seed * 2) + 0.02 * sin(angle * 11))
            return Position(x: middle.x + cos(angle) * halfWidth * reach, y: middle.y + sin(angle) * halfHeight * reach)
        }

        func contains(_ spot: Position, margin: Double = 0.93) -> Bool {
            let x = (spot.x - middle.x) / halfWidth, y = (spot.y - middle.y) / halfHeight
            let edge = edge(atan2(y, x)), reach = (pow((edge.x - middle.x) / halfWidth, 2) + pow((edge.y - middle.y) / halfHeight, 2)).squareRoot()
            return (x * x + y * y).squareRoot() < reach * margin
        }
    }

    private static let islands = [
        Island(middle: Position(x: 35, y: 26), halfWidth: 32, halfHeight: 16, ground: Ink(0x4E9A5B), leaf: Ink(0x59B37A), seed: 1),
        Island(middle: Position(x: 115, y: 26), halfWidth: 32, halfHeight: 16, ground: Ink(0x7A5AA8), leaf: Ink(0xB0526B), seed: 4),
    ]

    private static func paintedBackdrop(_ lighting: Lighting) -> Picture {
        var brush = Brush(columns: Camera.columns, rows: Camera.rows, tone: .of(lighting))
        brush.colorfulness = Calm.places
        var dice = Dice(seed: 12)
        let isNight = lighting == .night, sea = isNight ? Ink(0x10305A) : Ink(0x5FAEDC)
        brush.box(left: 0, top: 0, right: Camera.columns, bottom: Camera.rows, .down(sea.shaded(isNight ? 0.45 : 0), sea.lit(isNight ? 0.02 : 0.2)))
        for island in islands { paint(island, isNight: isNight, with: &brush, &dice) }
        paintWay(with: &brush)
        for island in islands { paintTrees(on: island, isNight: isNight, with: &brush, &dice) }
        paintHut(with: &brush)
        paintVolcano(with: &brush)
        let dark = Ink(0x05060F), strength = isNight ? 0.5 : 0.12
        brush.box(left: 0, top: 0, right: 14, bottom: Camera.rows, .across([.init(dark, strength), .init(dark, 0, at: 1)]))
        brush.box(left: Camera.columns - 14, top: 0, right: Camera.columns, bottom: Camera.rows, .across([.init(dark, 0), .init(dark, strength, at: 1)]))
        return brush.picture
    }

    /// A thick slice of land in the water: shallows, cliffs, a beach, and grass on top.
    private static func paint(_ island: Island, isNight: Bool, with brush: inout Brush, _ dice: inout Dice) {
        func edge(_ share: Double, down: Double = 0) -> [(Double, Double)] {
            (0..<48).map { step in
                let spot = island.edge(Double(step) / 48 * 2 * .pi, share)
                return (spot.x, spot.y + down)
            }
        }
        let ground = isNight ? island.ground.shaded(0.38) : island.ground.lit(0.3), rock = isNight ? Ink(0x4A4458) : Ink(0xA89886), sand = isNight ? Ink(0xA8946E) : Ink(0xF2E2B4)
        brush.shape(edge(1.13, down: 2.2), isSmooth: true, .flat(Ink(0x3FA0C8), isNight ? 0.16 : 0.4))
        brush.shape(edge(1.07, down: 2), isSmooth: true, .flat(Ink(0x6FD0E4), isNight ? 0.2 : 0.5))
        brush.line(edge(1.045, down: 2.1), isSmooth: true, isClosed: true, width: 0.4, .white, opacity: 0.4)
        // The cliff is the same edge again, further down.
        brush.shape(edge(1.01, down: 2.1), isSmooth: true, .down(rock.shaded(0.3), rock.shaded(0.62)))
        brush.shape(edge(1.01, down: 1.2), isSmooth: true, .down(rock.shaded(0.1), rock.shaded(0.35)))
        brush.shape(edge(1), isSmooth: true, .down(sand.shaded(0.25), sand))
        brush.shape(edge(0.955, down: -0.15), isSmooth: true, .flat(ground.shaded(0.4)))
        brush.shape(edge(0.945, down: -0.4), isSmooth: true, .solid(ground))
        for _ in 0..<16 {
            let spot = Position(x: .random(in: island.middle.x - 24...island.middle.x + 24, using: &dice), y: .random(in: 14...38, using: &dice)), size = Double.random(in: 3...7, using: &dice)
            guard island.contains(spot, margin: 0.72) else { continue }
            brush.shape(ovalPoints(x: spot.x, y: spot.y, halfWidth: size, halfHeight: size * 0.3), isSmooth: true, .rings([.init(ground.lit(0.25), 0.5), .init(ground.lit(0.25), 0, at: 1)]))
        }
        brush.letters { strokes in
            for _ in 0..<420 {
                let spot = Position(x: .random(in: island.middle.x - 34...island.middle.x + 34, using: &dice), y: .random(in: 9...43, using: &dice))
                guard island.contains(spot, margin: 0.9) else { continue }
                strokes.put(Array(".,:;'\"".utf8).randomElement(using: &dice)!, x: spot.x, y: spot.y, size: 0.85, ground.lit(0.45), opacity: 0.6)
            }
        }
    }

    /// Stepping stones from stop to stop, and planks over the water.
    private static func paintWay(with brush: inout Brush) {
        for (start, end) in zip(stops, stops.dropFirst()) {
            let length = start.distance(to: end)
            guard start.x < 75 && end.x > 75 else {
                let spots = stride(from: 3.0, to: length, by: 2.6).map { start.moved(toward: end, by: $0) }
                brush.lines([[start, end]], width: 3.4, Ink(0x05060F), opacity: 0.16)
                for (down, paint) in [(0.28, Paint.flat(Ink(0x2A2636))), (0, .flat(Ink(0xD8CBB0)))] {
                    brush.shapes(spots.map { spot in ovalPoints(x: spot.x, y: spot.y + down, halfWidth: 0.95, halfHeight: 0.4).map { Position(x: $0.0, y: $0.1) } }, isSmooth: true, paint)
                }
                continue
            }
            let wood = Ink(0xA9744A)
            brush.lines([[Position(x: start.x, y: start.y + 2.6), Position(x: end.x, y: end.y + 2.6)]], width: 3.4, Ink(0x05060F), opacity: 0.3)
            for step in stride(from: 0.0, to: length, by: 1.5) {
                let spot = start.moved(toward: end, by: step)
                brush.box(left: spot.x - 0.62, top: spot.y - 0.9, right: spot.x + 0.62, bottom: spot.y + 1.15, .flat(wood.shaded(0.65)))
                brush.box(left: spot.x - 0.62, top: spot.y - 1, right: spot.x + 0.62, bottom: spot.y + 0.85, .down(wood.lit(0.2), wood.shaded(0.15)))
            }
            for side in [-1.0, 0.9] { brush.lines([[Position(x: start.x, y: start.y + side - 0.7), Position(x: end.x, y: end.y + side - 0.7)]], width: 0.35, Ink(0xE8D8B4)) }
        }
    }

    private static func paintTrees(on island: Island, isNight: Bool, with brush: inout Brush, _ dice: inout Dice) {
        var trees: [Position] = []
        for _ in 0..<400 where trees.count < 26 {
            let spot = Position(x: .random(in: island.middle.x - 30...island.middle.x + 30, using: &dice), y: .random(in: 13...41, using: &dice))
            let isFree = island.contains(spot, margin: 0.85) && stops.allSatisfy { $0.distance(to: spot) > 9.5 } && trees.allSatisfy { $0.distance(to: spot) > 6 }
                && zip(stops, stops.dropFirst()).allSatisfy { start, end in stride(from: 0.0, to: 1, by: 0.1).allSatisfy { start.moved(toward: end, by: start.distance(to: end) * $0).distance(to: spot) > 6 } }
                && spot.distance(to: hut) > 14 && spot.distance(to: volcano) > 20
            if isFree { trees.append(spot) }
        }
        for tree in trees.sorted(by: { $0.y < $1.y }) {
            let leaf = isNight ? island.leaf.shaded(0.15) : island.leaf.lit(0.1), isPine = Int(tree.x) % 3 == 0
            brush.shadow(x: tree.x + 0.8, y: tree.y, halfWidth: 3)
            brush.figure(at: tree) { figure in
                figure.bar([(0, 0), (0, 2.4)], width: 0.7, Ink(0x6A4A38), weight: 0.25)
                if isPine {
                    for (foot, half) in [(1.6, 3.0), (3.7, 2.4), (5.7, 1.7)] { figure.shape([(-half, foot), (half, foot), (0, foot + 3.6)], .solid(leaf), weight: 0.3) }
                } else {
                    figure.oval(0, 4.6, 2.9, 2.8, .round(leaf), weight: 0.35)
                    figure.write("&%", -0.3, 5, size: 0.8, leaf.lit(0.5), opacity: 0.6)
                }
            }
        }
    }

    private static let hut = Position(x: 11, y: 27), volcano = Position(x: 96, y: 14.5)

    /// Home, where the way starts.
    private static func paintHut(with brush: inout Brush) {
        brush.shadow(x: hut.x, y: hut.y, halfWidth: 5.4)
        brush.glow(x: hut.x, y: hut.y, radius: 9, brush.tone.fire, 0.35)
        brush.figure(at: hut) { figure in
            figure.box(1.4, 6, 2.8, 9, .solid(Ink(0x9AA2B8)), weight: 0.25)
            figure.box(-3.8, 0, 3.8, 4.4, .solid(Ink(0xC9BCA4)))
            figure.shape([(-4.8, 4), (4.8, 4), (2.6, 7.6), (-2.6, 7.6)], .solid(Ink(0xB0485E)))
            figure.box(0.6, 0, 2.6, 3, .solid(Ink(0x7A4E34)), weight: 0.2)
            figure.box(-2.8, 1.4, -0.6, 3.1, .down(Ink(0xFFF0B0), Ink(0xF2A03D)), weight: 0.25)
        }
    }

    private static func paintVolcano(with brush: inout Brush) {
        let rock = Ink(0x6A5A6E), lava = Ink(0xFF7A2A)
        brush.shadow(x: volcano.x + 2, y: volcano.y + 2.6, halfWidth: 13)
        brush.glow(x: volcano.x, y: volcano.y - 3, radius: 18, brush.tone.ember, 0.6)
        brush.figure(at: Position(x: volcano.x, y: volcano.y + 3)) { figure in
            figure.shape([(-11.4, 0), (-6.4, 5), (-2.8, 12), (2.8, 12), (6, 5.4), (11.4, 0), (4, -0.8), (-4, -0.8)], .solid(rock))
            figure.shape([(2.8, 12), (6, 5.4), (11.4, 0), (4, -0.8), (2, 5)], .down(rock.shaded(0.35), rock.shaded(0.7)), weight: 0)
            figure.oval(0, 12, 2.8, 0.8, .down(Ink(0xFFE08A), lava), weight: 0.3)
            for path in [[(-0.8, 11.8), (-1.6, 8.4), (-0.6, 5.6), (-2.6, 1.6)], [(1.3, 11.8), (2, 9), (3.4, 6.8)]] {
                figure.line(path, isSmooth: true, width: 1.4, Ink(0xC23A12))
                figure.line(path, isSmooth: true, width: 0.7, Ink(0xFFB84A))
            }
        }
    }

    // MARK: Moving parts

    func paint(with brush: inout Brush) {
        paintSea(with: &brush)
        paintAsh(with: &brush)
        for (index, stage) in Stage.all.enumerated() { paintStop(stage, at: Self.stops[index], isHere: index == walk.to, with: &brush) }
        paintHero(with: &brush)
        paintSigns(with: &brush)
    }

    private func paintSea(with brush: inout Brush) {
        // Waves that drift, in two shades.
        var faint: [[Position]] = [], bright: [[Position]] = []
        for row in 0..<13 {
            let y = 5.2 + Double(row) * 3.1
            for column in 0..<12 {
                let start = Double(column) * 13.6 + Double(row % 3) * 4.4 + (clock * 0.9 + Double(row)).truncatingRemainder(dividingBy: 13.6) - 8, swell = sin(clock * 0.8 + Double(column) * 1.9 + Double(row) * 2.3)
                let spot = Position(x: start, y: y + sin(clock * 0.7 + start * 0.1) * 0.25)
                guard swell > -0.5, !Self.islands.contains(where: { $0.contains(Position(x: spot.x, y: spot.y - 1.2), margin: 1.2) }), !(62...88).contains(spot.x) || !(17...27).contains(y) else { continue }
                let half = 1.2 + swell * 0.9
                let wave = [Position(x: start - half, y: spot.y + 0.15), Position(x: start - half * 0.4, y: spot.y - 0.3), Position(x: start + half * 0.4, y: spot.y + 0.25), Position(x: start + half, y: spot.y - 0.1)]
                if swell > 0.55 { bright.append(wave) } else { faint.append(wave) }
            }
        }
        let foam = Ink(0x9ED8F6)
        brush.lines(faint, isSmooth: true, width: 0.35, foam, opacity: 0.25)
        brush.lines(bright, isSmooth: true, width: 0.4, foam, opacity: 0.6)
    }

    private func paintAsh(with brush: inout Brush) {
        for puff in 0..<6 {
            let age = (clock * 0.28 + Double(puff) / 6).truncatingRemainder(dividingBy: 1), size = 0.9 + age * 2.2
            let x = Self.volcano.x + sin(Double(puff) * 2 + clock) * age * 4, y = Self.volcano.y - 3.4 - age * 5
            brush.shape(ovalPoints(x: x, y: y, halfWidth: size, halfHeight: size / 2), isSmooth: true, .flat(age < 0.25 ? Ink(0xF2701D) : Ink(0x8A8496), 0.5 * (1 - age)))
        }
    }

    // MARK: Stops

    private func paintStop(_ stage: Stage, at spot: Position, isHere: Bool, with brush: inout Brush) {
        let isOpen = journey.isOpen(stage), isDone = journey.hasCleared(stage), tone = brush.tone
        let isNext = isOpen && !isDone
        let color = !isOpen ? tone.gray(0.35) : (isDone ? tone.tint(Ink(0x7CF09A)) : (stage.hasBoss ? tone.danger : tone.fire))
        if isNext { brush.glow(x: spot.x, y: spot.y, radius: 12, color, 0.55 + sin(clock * 4) * 0.15) }
        // A stone button. The next one is raised a little, and it breathes.
        let radius = 4.3, lift = isNext ? 0.25 + 0.15 * sin(clock * 4) : 0
        func disc(_ reach: Double, down: Double) -> [(Double, Double)] { ovalPoints(x: spot.x, y: spot.y + down, halfWidth: radius * reach, halfHeight: radius * reach * 0.42) }
        brush.shape(disc(1.14, down: 1.05), isSmooth: true, .flat(tone.shadow, 0.5))
        brush.shape(disc(1, down: 0.75), isSmooth: true, .down(color.shaded(0.45), color.shaded(0.7)))
        brush.shape(disc(1, down: -lift), isSmooth: true, .down(color.lit(0.35), color.shaded(0.12)))
        brush.shape(disc(0.76, down: -lift), isSmooth: true, .down(Ink(0x1A1E2C), Ink(0x2C3348)))
        switch stage.kind {
        case .camp: paintTent(at: spot, color, with: &brush)
        case .fights where stage.hasBoss: paintTower(at: spot, color, with: &brush)
        case .fights: brush.write("\(stage.number)", x: spot.x, y: spot.y - lift, size: 1.7, isOpen ? .white : Ink(0x7A8298))
        }
        if isDone, stage.kind != .camp { paintFlag(at: spot, color, with: &brush) }
    }

    private func paintTent(at spot: Position, _ color: Ink, with brush: inout Brush) {
        brush.figure(at: Position(x: spot.x, y: spot.y + 0.3)) { figure in
            figure.shape([(-3.4, 0), (0, 6.4), (3.4, 0)], .solid(color))
            figure.shape([(-1.2, 0), (0, 3.4), (1.2, 0)], .flat(Ink(0x1A0E10)), weight: 0.2)
            figure.line([(-0.5, 7.2), (0, 6.2), (0.5, 7.2)], width: 0.35, Ink(0xE8D8B4))
        }
    }

    private func paintTower(at spot: Position, _ color: Ink, with brush: inout Brush) {
        let stone = color.mixed(with: Ink(0x6E7484), 0.45)
        brush.figure(at: Position(x: spot.x, y: spot.y + 0.3)) { figure in
            figure.shape([(-3, 0), (3, 0), (2.7, 6), (3.3, 6.4), (3.3, 8.4), (2.2, 8.4), (2.2, 7.5), (1, 7.5), (1, 8.4), (-1, 8.4), (-1, 7.5), (-2.2, 7.5), (-2.2, 8.4), (-3.3, 8.4), (-3.3, 6.4), (-2.7, 6)], .solid(stone))
            for side in [-1.0, 1] { figure.eye(side * 1.3, 4.9, size: 0.6, Ink(0xFFD23F), isAngry: true) }
            figure.teeth(-1.8, 1.8, top: 3.2, depth: 1.8, count: 4, Ink(0xF3EEDC))
        }
    }

    private func paintFlag(at spot: Position, _ color: Ink, with brush: inout Brush) {
        brush.figure(at: Position(x: spot.x + 4.2, y: spot.y)) { figure in
            figure.bar([(0, 0), (0, 7)], width: 0.35, Ink(0xE8ECF6), weight: 0.2)
            let wave = sin(clock * 5) * 0.4
            figure.shape([(0.2, 7), (2, 6.4 + wave), (3.8, 5.4 - wave), (0.2, 3.9)], .solid(color), weight: 0.25)
        }
    }

    // MARK: The hero and the words

    private func paintHero(with brush: inout Brush) {
        let share = min(1, (clock - walk.startedAt) / Adventure.Walk.legTime)
        let start = Self.stops[walk.from], end = Self.stops[walk.to]
        let isWalking = share < 1
        var art = HeroArt(
            heroClass: journey.heroClass ?? .knight, position: Position(x: start.x + (end.x - start.x) * share, y: start.y + (end.y - start.y) * share - 0.4),
            up: sin(share * .pi) * 5 + (isWalking ? 0 : abs(sin(clock * 3)) * 0.8), clock: clock
        )
        if isWalking { art.turn = Heading(end.x - start.x, 0.5 * abs(end.x - start.x) + 0.1) }
        art.size = 0.62
        art.paint(with: &brush)
    }

    private func paintSigns(with brush: inout Brush) {
        let isSecondOpen = journey.isOpen(Stage.all[7])
        for (world, x) in [(1, 35.0), (2, 115)] {
            let isOpen = world == 1 || isSecondOpen
            brush.writeBold("WORLD \(world)", x: x, y: 6.2, size: 2.1, isOpen ? .white : Ink(0x8E98B4))
        }
        if !isSecondOpen { brush.writeBold("Win the tower in world 1 to cross", x: 124, y: 8.2, Ink(0xC4CCE0)) }
    }
}
