import Foundation

struct EffectArt {
    let effect: Effect
    /// From 0 at the start to 1 at the end.
    let age: Double
    var numberSize = 1.0

    private var x: Double { effect.position.x }
    private var y: Double { effect.position.y }
    /// Bodies are hit in the middle, not at their feet.
    private static let chest = 5.5

    func paint(with brush: inout Brush) {
        switch effect.kind {
        case .number(let text, let tint): paintNumber(text, tint, with: &brush)
        case .swing(let heading): paintSwing(heading, with: &brush)
        case .blast(let radius): paintBlast(radius, with: &brush)
        case .bolt(let source): paintBolt(from: source, with: &brush)
        case .sparks(let color): scatter(count: 12, reach: 12, with: &brush, codes: "*+.", brush.tone.tint(color))
        case .puff: puffs(count: 12, reach: 10, up: Self.chest, size: 2.6, Ink(0xC4CCE0), 0.6, with: &brush)
        case .dust: puffs(count: 6, reach: 8, up: 1, size: 1.3, Ink(0xAEB6CC), 0.35, with: &brush)
        case .click: paintClick(with: &brush)
        case .impact: paintImpact(with: &brush)
        case .muzzle(let heading, let isEvil): paintMuzzle(heading, isEvil: isEvil, with: &brush)
        case .smoke: paintSmoke(with: &brush)
        case .chips(let heading): paintChips(heading, with: &brush)
        case .shatter(let radius): paintShatter(radius, with: &brush)
        case .shell(let toLeft): paintShell(toLeft: toLeft, with: &brush)
        case .ripple: paintRipple(with: &brush)
        case .slash(let isMirrored): paintSlash(isMirrored: isMirrored, with: &brush)
        case .frost: paintFrost(with: &brush)
        case .sparkle: paintSparkle(with: &brush)
        case .ring(let radius): paintRing(radius, with: &brush)
        }
    }

    /// Seeded by when and where it happened, so a spark keeps its path while it lasts.
    private var dice: Dice { Dice(seed: UInt64(effect.startedAt * 1000) &+ UInt64(abs(x * 97 + y * 31))) }
    /// Fast at first, then slower.
    private var spread: Double { 1 - (1 - age) * (1 - age) }

    private func paintNumber(_ text: String, _ tint: Effect.Tint, with brush: inout Brush) {
        let tone = brush.tone
        let color: Ink
        switch tint {
        case .damage: color = tone.gray(1)
        case .pain: color = tone.danger
        case .gold: color = tone.fire
        case .healing: color = tone.tint(Ink(0xFF8AB8))
        case .shield: color = tone.shield
        case .quiet: color = tone.gray(0.6)
        }
        // Pops up, then floats.
        let size = numberSize * (1 + 0.6 * exp(-age * 12))
        brush.writeBold(text, x: x, y: y - 2, up: spread * 5, size: size, color, opacity: min(1, (1 - age) * 4))
    }

    /// A bright blade of light that sweeps from one side of the hero to the other, thick in front and thin behind.
    private func paintSwing(_ heading: Heading, with brush: inout Brush) {
        let sweep = 2.6, side = heading.x < 0 ? -1.0 : 1, tip = min(1, spread * 1.15), tail = max(0, tip - 0.8)
        func edge(_ thickness: Double) -> [(Double, Double)] {
            (0...10).map { step in
                let share = Double(step) / 10, direction = heading.turned(by: (tail + (tip - tail) * share - 0.5) * sweep * side)
                let reach = Hero.swordReach - thickness * share * (1.3 - share * 0.4)
                return (x + direction.x * reach, y + direction.y * reach / 2 - Self.chest / 2)
            }
        }
        let fade = 1 - age * age
        brush.shape(edge(-0.6) + edge(5).reversed(), .flat(brush.tone.shield, 0.3 * fade))
        brush.shape(edge(0) + edge(3).reversed(), .flat(.white, 0.9 * fade))
    }

    /// A ball of fire that turns into smoke, with a ring that runs ahead of it over the ground.
    private func paintBlast(_ radius: Double, with brush: inout Brush) {
        let tone = brush.tone
        brush.glow(x: x, y: y, up: 4, radius: radius * 1.8, tone.ember, 0.8 * (1 - age))
        brush.ring(x: x, y: y, radius: radius * (0.3 + 0.9 * spread), width: 1.4 * (1 - age), Ink(0xFFE9B8), opacity: 1 - age)
        var dice = dice
        let clouds = (0..<11).map { _ in (heading: Heading(angle: .random(in: 0..<(2 * .pi), using: &dice)), reach: Double.random(in: 0.1...0.75, using: &dice), size: Double.random(in: 0.3...0.5, using: &dice)) }
        for (color, share, opacity) in [(Ink(0x3A3340), 1.12, 0.65), (Ink(0xE8481C), 1, 1.0), (Ink(0xFFB03A), 0.72, 1), (Ink(0xFFF3C4), 0.42, 1)] {
            // The hot ones shrink first, and smoke is what stays.
            let size = share * (0.45 + 0.55 * spread) * (color == Ink(0x3A3340) ? 1 : max(0, 1 - age * age * (2.1 - share)))
            guard size > 0.05 else { continue }
            brush.shapes(clouds.map { cloud in
                let reach = cloud.reach * radius * (0.4 + 0.6 * spread)
                return ovalPoints(x: x + cloud.heading.x * reach, y: y + cloud.heading.y * reach / 2 - (4 + age * 6) / 2, halfWidth: cloud.size * radius * size, halfHeight: cloud.size * radius * size / 2).map { Position(x: $0.0, y: $0.1) }
            }, isSmooth: true, .flat(color), opacity: opacity * min(1, (1 - age) * 2.5))
        }
        scatter(count: 14, reach: radius * 1.2, with: &brush, codes: "#*+.", tone.fire)
    }

    /// Zigzags down the screen. The corners depend on where it strikes, so the bolt holds still while it lasts.
    private func paintBolt(from source: Position, with brush: inout Brush) {
        var dice = dice
        let color = Ink(0xBFE2FF), steps = 9
        brush.glow(x: x, y: y, up: 4, radius: 22, color, 0.8 * (1 - age))
        let path = (0...steps).map { step -> (Double, Double) in
            let share = Double(step) / Double(steps), isEnd = step == 0 || step == steps
            return (source.x + (x - source.x) * share + (isEnd ? 0 : .random(in: -4...4, using: &dice)), source.y + (y - 1.5 - source.y) * share)
        }
        let fade = 1 - age * age
        for (width, ink, opacity) in [(4.2, color, 0.22), (1.9, color, 0.75), (0.8, Ink.white, 1)] { brush.line(path, width: width * (1 - age * 0.5), ink, opacity: opacity * fade) }
        for index in [3, 5, 7] {
            let start = path[index], side = index % 2 == 0 ? 1.0 : -1
            brush.line([start, (start.0 + side * 3, start.1 + 1.1), (start.0 + side * 4.4, start.1 + 2.8)], width: 0.6, color, opacity: fade)
        }
        brush.ring(x: x, y: y, radius: 2 + spread * 8, width: 0.8 * (1 - age), color, opacity: fade)
    }

    // MARK: Gunfire

    /// A small word for a small sound.
    private func paintClick(with brush: inout Brush) {
        brush.write("click", x: x, y: y, up: 10 + spread * 1.2, size: 0.85, brush.tone.gray(1 - age * 0.8))
    }

    /// A white star that is gone almost at once.
    private func paintImpact(with brush: inout Brush) {
        brush.glow(x: x, y: y, up: Self.chest, radius: 14, .white, 0.6 * (1 - age))
        star(points: 8, reach: 3 + spread * 5, .white, opacity: 1 - age * age, turned: 0.2, with: &brush)
    }

    /// Long and short points in turns.
    private func star(points: Int, reach: Double, _ color: Ink, opacity: Double, turned: Double, with brush: inout Brush) {
        brush.shape((0..<(points * 2)).map { index in
            let angle = Double(index) / Double(points) * .pi + turned
            let length = index % 2 == 1 ? reach * 0.26 : (index % 4 == 0 ? reach : reach * 0.62)
            return (x + cos(angle) * length, y - (Self.chest + sin(angle) * length) / 2)
        }, .flat(color), opacity: opacity)
    }

    /// The bubble of a shield, flying apart like glass.
    private func paintShatter(_ radius: Double, with brush: inout Brush) {
        let color = brush.tone.shield, middle = radius * 0.85
        brush.glow(x: x, y: y, up: middle, radius: radius * 1.6, color, 0.6 * (1 - age))
        brush.shapes((0..<14).map { index in
            let angle = Double(index) / 14 * 2 * .pi, reach = radius * (1 + spread * (0.5 + 0.4 * Double(index * 7 % 5) / 5))
            let size = (1.2 + Double(index * 3 % 4) * 0.35) * (1 - age * 0.6), spin = angle * 3 + age * 6
            let up = middle + sin(angle) * reach - age * age * 6
            return [0.0, 2.2, 4.1].map { Position(x: x + cos(angle) * reach + cos(spin + $0) * size, y: y - (up + sin(spin + $0) * size) / 2) }
        }, .flat(color.lit(0.3)), opacity: 1 - age * age)
    }

    /// A star of fire at the end of the barrel, and light on everything close by.
    private func paintMuzzle(_ heading: Heading, isEvil: Bool, with brush: inout Brush) {
        let tone = brush.tone, hot = isEvil ? tone.hacker : tone.fire, cool = isEvil ? tone.hacker : tone.ember
        brush.glow(x: x, y: y, up: Self.chest, radius: isEvil ? 16 : 24, cool, 0.9 * (1 - age))
        func flame(_ reach: Double, _ width: Double) -> [(Double, Double)] {
            let side = heading.turned(by: .pi / 2)
            return [(0.0, -0.4), (0.25, -1), (0.5, -0.5), (0.7, -0.7), (1, 0), (0.7, 0.7), (0.5, 0.5), (0.25, 1), (0, 0.4)].map { along, off in
                (x + heading.x * along * reach + side.x * off * width, y + (heading.y * along * reach + side.y * off * width) / 2 - Self.chest / 2)
            }
        }
        let size = (isEvil ? 0.75 : 1) * (0.8 + 0.3 * spread), fade = 1 - age * age
        star(points: 5, reach: 5 * size, cool, opacity: 0.8 * fade, turned: heading.angle, with: &brush)
        brush.shape(flame(9 * size, 2.3 * size), .flat(cool), opacity: fade)
        brush.shape(flame(6.4 * size, 1.4 * size), .flat(hot.lit(0.3)), opacity: fade)
        brush.shape(flame(3.6 * size, 0.8 * size), .flat(.white), opacity: fade)
    }

    private func paintSmoke(with brush: inout Brush) {
        var dice = dice
        for _ in 0..<3 {
            let drift = Double.random(in: -2.5...2.5, using: &dice), lift = Double.random(in: 3...8, using: &dice), size = 0.7 + age * 1.7
            brush.shape(ovalPoints(x: x + drift * spread + sin(age * 5 + lift) * 0.5, y: y - (Self.chest + lift * spread) / 2, halfWidth: size, halfHeight: size / 2), isSmooth: true, .flat(Ink(0xC4CCE0), 0.4 * (1 - age)))
        }
    }

    /// They jump back toward the shooter and fall down.
    private func paintChips(_ heading: Heading, with brush: inout Brush) {
        var dice = dice
        brush.shapes((0..<10).map { _ in
            let direction = heading.turned(by: .random(in: -1.2...1.2, using: &dice)), reach = Double.random(in: 2...9, using: &dice) * age, jump = Double.random(in: 2...7, using: &dice)
            let size = Double.random(in: 0.4...0.9, using: &dice), spin = Double.random(in: 0...6, using: &dice) + age * 9, up = max(0, 4 + jump * age * 2 - 14 * age * age)
            return [0.0, 1.7, 3.6].map { Position(x: x + direction.x * reach + cos(spin + $0) * size, y: y + direction.y * reach / 2 - (up + sin(spin + $0) * size) / 2) }
        }, .flat(Ink(0xC2B8A8)), opacity: 1 - age * 0.7)
    }

    private func paintShell(toLeft: Bool, with brush: inout Brush) {
        var dice = dice
        let reach = Double.random(in: 2...7, using: &dice) * (toLeft ? -1 : 1), up = abs(cos(age * 7)) * (1 - age) * 6, spin = age * 14
        let middle = (x: x + reach * spread, y: y + 1 - up / 2)
        brush.line([(middle.x - cos(spin) * 0.7, middle.y - sin(spin) * 0.35), (middle.x + cos(spin) * 0.7, middle.y + sin(spin) * 0.35)], width: 0.6, Ink(0xF2B63C), opacity: min(1, (1 - age) * 3))
    }

    private func paintRipple(with brush: inout Brush) {
        for ring in 0..<2 {
            let radius = 3 + spread * 11 - Double(ring) * 2.6
            guard radius > 0.5 else { continue }
            brush.ring(x: x, y: y, radius: radius, width: 0.4, Ink(0xD6EEFF), opacity: (0.7 - Double(ring) * 0.3) * (1 - age))
        }
    }

    // MARK: Fights in turns

    /// A bright cut across the body, thick in the middle, with two thinner ones beside it.
    private func paintSlash(isMirrored: Bool, with brush: inout Brush) {
        let side = isMirrored ? -1.0 : 1, reach = min(1, spread * 1.5), fade = 1 - age * age
        brush.glow(x: x, y: y, up: Self.chest, radius: 18, .white, 0.45 * (1 - age))
        func cut(_ size: Double, off: Double) -> [(Double, Double)] {
            // From the lower end up along one side, and back along the other.
            let path = (0...8).map { Double($0) / 8 }
            func point(_ share: Double, _ bulge: Double) -> (Double, Double) {
                let along = (share * reach - 0.5) * 26 * size, belly = sin(share * .pi) * 2.6
                return (x + (along + off - bulge * 0.6) * side, y - (Self.chest + along * 0.62 + belly + bulge) / 2)
            }
            let thick = 1.5 * size * (1 - age * 0.8)
            return path.map { point($0, sin($0 * .pi) * thick) } + path.reversed().map { point($0, -sin($0 * .pi) * thick) }
        }
        brush.shape(cut(1.12, off: 0.8), .flat(brush.tone.shield, 0.4 * fade))
        brush.shape(cut(1, off: 0), .flat(.white, fade))
        for off in [-3.4, 3.6] { brush.shape(cut(0.55, off: off), .flat(.white, 0.65 * fade)) }
    }

    /// Crystals that grow out of the ground and burst.
    private func paintFrost(with brush: inout Brush) {
        let ice = Ink(0x9BE4FF)
        brush.glow(x: x, y: y, up: 4, radius: 24, ice, 0.6 * (1 - age))
        var dice = dice
        let grown = min(1, age * 5), burst = max(0, age - 0.55) * 2.2
        for crystal in [0, 8, 1, 7, 2, 6, 3, 5, 4] {
            let side = (Double(crystal) - 4) * 1.9, tall = Double.random(in: 7...14, using: &dice) * (1 - abs(Double(crystal) - 4) * 0.11) * grown
            let foot = (x: x + side * (1 + burst * 1.6), up: burst * 5), lean = side * 0.3, half = 1.25 * (1 - burst * 0.5)
            func at(_ across: Double, _ up: Double) -> (Double, Double) { (foot.x + across + lean * up / 14, y - (foot.up + up) / 2) }
            brush.shape([at(-half, 0), at(-half * 1.1, tall * 0.7), at(0, tall), at(half * 1.1, tall * 0.7), at(half, 0)], .down(Ink(0xE9FAFF), Ink(0x4A9ED0)), opacity: 1 - burst)
            brush.shape([at(0.1, 0), at(0.1, tall * 0.62), at(0, tall), at(half * 1.1, tall * 0.7), at(half, 0)], .flat(Ink(0x2C6FA6), 0.5), opacity: 1 - burst)
        }
        brush.letters { strokes in
            for index in 0..<9 {
                let side = (Double(index) - 4) * 1.9
                strokes.put(UInt8(ascii: "*"), x: x + side * (1.3 + spread), y: y, up: Double(index * 5 % 12) + age * 4, size: 0.9, .white, opacity: 1 - age)
            }
        }
    }

    private func paintSparkle(with brush: inout Brush) {
        let color = Ink(0x9CF0B0)
        brush.glow(x: x, y: y, up: 5, radius: 18, brush.tone.tint(color), 0.35 * (1 - age))
        brush.letters { strokes in
            for index in 0..<18 {
                let angle = Double(index) * 2.4 + age * 5
                let height = (Double(index) / 18 + age).truncatingRemainder(dividingBy: 1) * 15
                strokes.put(UInt8(ascii: index % 3 == 0 ? "+" : "*"), x: x + cos(angle) * 8.5, y: y + sin(angle) * 1.5, up: height, size: 1.2 - age * 0.5, color, opacity: 1 - age)
            }
        }
    }

    private func paintRing(_ radius: Double, with brush: inout Brush) {
        for ring in 0..<3 {
            let reach = radius * (0.3 + spread) - Double(ring) * 2.2
            guard reach > 1 else { continue }
            brush.ring(x: x, y: y, radius: reach, width: 1.3 - Double(ring) * 0.35, .white, opacity: (1 - age) * (0.9 - Double(ring) * 0.3))
        }
        puffs(count: 9, reach: radius, up: 0.6, size: 1.6, Ink(0xAEB6CC), 0.35, with: &brush)
    }

    /// Round clouds that fly apart and thin out.
    private func puffs(count: Int, reach: Double, up: Double, size: Double, _ color: Ink, _ opacity: Double, with brush: inout Brush) {
        var dice = dice
        brush.shapes((0..<count).map { index in
            let heading = Heading(angle: Double(index) / Double(count) * 2 * .pi + .random(in: -0.3...0.3, using: &dice))
            let distance = 1 + spread * reach * Double.random(in: 0.5...1, using: &dice), half = size * Double.random(in: 0.6...1.1, using: &dice) * (1 - age * 0.45)
            return ovalPoints(x: x + heading.x * distance, y: y + heading.y * distance / 2 - (up + age * 1.5) / 2, halfWidth: half, halfHeight: half / 2).map { Position(x: $0.0, y: $0.1) }
        }, isSmooth: true, .flat(color), opacity: opacity * (1 - age * age))
    }

    private func scatter(count: Int, reach: Double, up: Double = EffectArt.chest, with brush: inout Brush, codes: String, _ color: Ink) {
        var dice = dice
        let codes = Array(codes.utf8), code = codes[min(codes.count - 1, Int(age * Double(codes.count)))]
        var streaks: [[Position]] = []
        brush.letters { strokes in
            for index in 0..<count {
                let heading = Heading(angle: .random(in: 0..<(2 * .pi), using: &dice)), distance = 2 + spread * reach * Double.random(in: 0.4...1, using: &dice)
                // Every other one is a streak of light instead of a letter.
                if index % 2 == 0 {
                    streaks.append([distance, distance + 2.4 * (1 - age)].map { Position(x: x + heading.x * $0, y: y + heading.y * $0 / 2 - up / 2) })
                } else {
                    strokes.put(code, x: x + heading.x * distance, y: y + heading.y * distance / 2, up: up, size: 1.1 - age * 0.4, color, opacity: min(1, (1 - age) * 2))
                }
            }
        }
        brush.lines(streaks, width: 0.5, color.lit(0.3), opacity: min(1, (1 - age) * 2))
    }
}
