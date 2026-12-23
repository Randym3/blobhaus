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
        var dice = Dice(seed: 12)
        for island in islands {
            brush.fill((0..<60).map { island.edge(Double($0) / 60 * 2 * .pi) })
            brush.letters { strokes in
                for y in stride(from: 8.0, to: 44, by: 0.78) {
                    for x in stride(from: island.middle.x - 36, to: island.middle.x + 36, by: 0.95) {
                        guard island.contains(Position(x: x, y: y)) else { continue }
                        let patch = 0.5 + 0.5 * sin(x * 0.21 + island.seed) * cos(y * 0.5 + x * 0.05)
                        strokes.put(Array(".,:;'\"".utf8).randomElement(using: &dice)!, x: x, y: y, size: 0.85, strokes.tone.tint(island.ground, 0.25 + 0.3 * patch))
                    }
                }
                // Two rows of beach.
                for step in 0..<300 {
                    let angle = Double(step) / 300 * 2 * .pi
                    for ring in 0..<2 {
                        let spot = island.edge(angle, 1 - Double(ring) * 0.025)
                        strokes.put(UInt8(ascii: ring == 0 ? "#" : "o"), x: spot.x, y: spot.y, size: 0.8, strokes.tone.tint(island.ground, ring == 0 ? 0.95 : 0.7))
                    }
                }
            }
        }
        paintWay(with: &brush)
        for island in islands { paintTrees(on: island, with: &brush, &dice) }
        paintHut(with: &brush)
        paintVolcano(with: &brush)
        return brush.picture
    }

    /// Dots from stop to stop, and planks over the water.
    private static func paintWay(with brush: inout Brush) {
        for (start, end) in zip(stops, stops.dropFirst()) {
            let isBridge = start.x < 75 && end.x > 75
            let length = start.distance(to: end)
            brush.letters { strokes in
                for step in stride(from: 0.0, to: length, by: isBridge ? 1.1 : 2) {
                    let spot = start.moved(toward: end, by: step)
                    if isBridge {
                        for plank in -1...1 { strokes.put(UInt8(ascii: plank == 0 ? "H" : "="), x: spot.x, y: spot.y + Double(plank) * 0.75, size: 0.95, strokes.gray(plank == 0 ? 0.45 : 0.75)) }
                    } else {
                        strokes.put(UInt8(ascii: "o"), x: spot.x, y: spot.y, size: 0.95, strokes.gray(0.8))
                    }
                }
            }
        }
    }

    private static func paintTrees(on island: Island, with brush: inout Brush, _ dice: inout Dice) {
        var trees: [Position] = []
        for _ in 0..<400 where trees.count < 26 {
            let spot = Position(x: .random(in: island.middle.x - 30...island.middle.x + 30, using: &dice), y: .random(in: 13...41, using: &dice))
            let isFree = island.contains(spot, margin: 0.85) && stops.allSatisfy { $0.distance(to: spot) > 9.5 } && trees.allSatisfy { $0.distance(to: spot) > 6 }
                && zip(stops, stops.dropFirst()).allSatisfy { start, end in stride(from: 0.0, to: 1, by: 0.1).allSatisfy { start.moved(toward: end, by: start.distance(to: end) * $0).distance(to: spot) > 6 } }
                && spot.distance(to: hut) > 14 && spot.distance(to: volcano) > 20
            if isFree { trees.append(spot) }
        }
        for tree in trees.sorted(by: { $0.y < $1.y }) {
            brush.fillOval(x: tree.x, y: tree.y, up: 4.6, halfWidth: 2.9, halfHeight: 3)
            brush.letters { strokes in
                strokes.put(UInt8(ascii: "|"), x: tree.x, y: tree.y, up: 0.6, size: 0.9, strokes.gray(0.5))
                for row in -2...2 {
                    let height = Double(row) / 2.4
                    let reach = (1 - height * height).squareRoot() * 2.7
                    for across in stride(from: -reach, through: reach, by: 0.8) {
                        strokes.put(Array("&%8@".utf8).randomElement(using: &dice)!, x: tree.x + across, y: tree.y, up: 4.6 + height * 3, size: 0.75, strokes.tone.tint(island.leaf, 0.62 + 0.3 * height - across * 0.05))
                    }
                }
            }
        }
    }

    private static let hut = Position(x: 11, y: 27), volcano = Position(x: 96, y: 14.5)

    /// Home, where the way starts.
    private static func paintHut(with brush: inout Brush) {
        for (row, line) in ["   _[]_ ", "  /    \\", " /______\\", " | [] n |"].enumerated() {
            brush.write(line, x: hut.x, y: hut.y - 3 + Double(row) * 0.95, size: 0.95, brush.tone.gray(0.9))
        }
        brush.glow(x: hut.x, y: hut.y, radius: 6, brush.tone.fire, 0.25)
    }

    private static func paintVolcano(with brush: inout Brush) {
        brush.letters { strokes in
            for row in 0..<8 {
                let half = 2.2 + Double(row) * 1.25
                for across in stride(from: -half, through: half, by: 0.85) {
                    let isLava = abs(across + sin(Double(row)) * 1.2) < 0.7
                    strokes.put(UInt8(ascii: isLava ? "S" : (across < 0 ? "/" : "\\")), x: volcano.x + across, y: volcano.y - 3 + Double(row) * 0.75, size: 0.85, isLava ? strokes.tone.ember : strokes.gray(0.3 + 0.03 * Double(row) - across * 0.015))
                }
            }
        }
        brush.glow(x: volcano.x, y: volcano.y - 3, radius: 14, brush.tone.ember, 0.5)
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
        let blue = Ink(0x3F8FD0)
        brush.letters { strokes in
            for row in 0..<22 {
                let y = 4.5 + Double(row) * 1.85
                for column in 0..<76 {
                    let x = Double(column) * 2 + (row % 2 == 0 ? 0 : 1)
                    let wave = sin(x * 0.16 + clock * 0.9 + Double(row) * 1.7) + sin(x * 0.07 - clock * 0.5 + Double(row))
                    let spot = Position(x: x, y: y)
                    guard wave > 0.15, !Self.islands.contains(where: { $0.contains(spot, margin: 1.05) }), !(66...84).contains(x) || !(17...25).contains(y) else { continue }
                    strokes.put(UInt8(ascii: wave > 1.3 ? "~" : "-"), x: x, y: y, size: 1.1, strokes.tone.tint(blue, 0.2 + wave * 0.32))
                }
            }
        }
    }

    private func paintAsh(with brush: inout Brush) {
        brush.letters { strokes in
            for spark in 0..<9 {
                let age = (clock * 0.35 + Double(spark) / 9).truncatingRemainder(dividingBy: 1)
                strokes.put(UInt8(ascii: age < 0.4 ? "*" : "o"), x: Self.volcano.x + sin(Double(spark) * 2 + clock) * age * 5, y: Self.volcano.y - 3.4 - age * 5, size: 0.7 + age * 0.5, age < 0.4 ? strokes.tone.ember : strokes.gray(0.5 * (1 - age)))
            }
        }
    }

    // MARK: Stops

    private func paintStop(_ stage: Stage, at spot: Position, isHere: Bool, with brush: inout Brush) {
        let isOpen = journey.isOpen(stage), isDone = journey.hasCleared(stage), tone = brush.tone
        let isNext = isOpen && !isDone
        let color = !isOpen ? tone.gray(0.35) : (isDone ? tone.tint(Ink(0x7CF09A)) : (stage.hasBoss ? tone.danger : tone.fire))
        if isNext { brush.glow(x: spot.x, y: spot.y, radius: 10 + sin(clock * 4) * 2, color, 0.45) }
        let radius = 3.9
        brush.fillOval(x: spot.x, y: spot.y, up: 0, halfWidth: radius + 0.4, halfHeight: radius * 0.8)
        brush.letters { strokes in
            for step in 0..<20 {
                let angle = Double(step) / 20 * 2 * .pi + (isNext ? clock : 0)
                strokes.put(UInt8(ascii: isOpen ? "#" : "."), x: spot.x + cos(angle) * radius, y: spot.y + sin(angle) * radius * 0.42, size: 0.95, color)
            }
        }
        switch stage.kind {
        case .camp: paintTent(at: spot, color, with: &brush)
        case .fights where stage.hasBoss: paintTower(at: spot, color, with: &brush)
        case .fights: brush.write("\(stage.number)", x: spot.x, y: spot.y, size: 1.6, isOpen ? tone.gray(1) : tone.gray(0.4))
        }
        if isDone, stage.kind != .camp { paintFlag(at: spot, color, with: &brush) }
    }

    private func paintTent(at spot: Position, _ color: Ink, with brush: inout Brush) {
        brush.fill([Position(x: spot.x - 4, y: spot.y + 0.6), Position(x: spot.x, y: spot.y - 3.4), Position(x: spot.x + 4, y: spot.y + 0.6)])
        for (row, line) in ["/\\", "/  \\", "/ /\\ \\", "/_/  \\_\\"].enumerated() { brush.write(line, x: spot.x, y: spot.y - 2.6 + Double(row), size: 1, color) }
    }

    private func paintTower(at spot: Position, _ color: Ink, with brush: inout Brush) {
        brush.fill([Position(x: spot.x - 3.6, y: spot.y + 0.6), Position(x: spot.x - 3.6, y: spot.y - 4), Position(x: spot.x + 3.6, y: spot.y - 4), Position(x: spot.x + 3.6, y: spot.y + 0.6)])
        for (row, line) in ["n_n_n_n", "|     |", "| o o |", "| VVV |", "|_____|"].enumerated() { brush.write(line, x: spot.x, y: spot.y - 3.6 + Double(row) * 0.95, size: 1, color) }
    }

    private func paintFlag(at spot: Position, _ color: Ink, with brush: inout Brush) {
        brush.letters { strokes in
            for step in 0..<4 { strokes.put(UInt8(ascii: "|"), x: spot.x + 4.4, y: spot.y, up: Double(step) * 1.3, size: 0.9, strokes.gray(0.9)) }
            for step in 0..<3 { strokes.put(UInt8(ascii: ">"), x: spot.x + 5.2 + Double(step) * 0.8, y: spot.y, up: 4.3 + sin(clock * 5 - Double(step)) * 0.3, size: 1, color) }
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
            brush.write("WORLD \(world)", x: x, y: 6.4, size: 1.9, isOpen ? brush.tone.gray(1) : brush.tone.gray(0.4))
        }
        if !isSecondOpen { brush.write("Win the tower in world 1 to cross", x: 124, y: 8.4, brush.tone.gray(0.5)) }
    }
}
