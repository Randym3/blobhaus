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
        case .puff: scatter(count: 22, reach: 10, with: &brush, codes: "Oo.", brush.tone.gray(0.7 * (1 - age)))
        case .dust: scatter(count: 12, reach: 8, up: 1, with: &brush, codes: "o..", brush.tone.gray(0.5 * (1 - age)))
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
        brush.write(text, x: x, y: y - 2, up: spread * 5, size: size, color)
    }

    /// A bright arc that sweeps from one side of the hero to the other, thick in front and thin behind.
    private func paintSwing(_ heading: Heading, with brush: inout Brush) {
        let sweep = 2.6, side = heading.x < 0 ? -1.0 : 1
        let tip = min(1, spread * 1.15)
        brush.letters { strokes in
            for step in 0..<34 {
                let share = tip - Double(step) / 34 * 0.8
                guard share > 0 else { break }
                let direction = heading.turned(by: (share - 0.5) * sweep * side)
                let fade = (1 - Double(step) / 34) * (1 - age * 0.6)
                for layer in 0..<4 where Double(layer) < 4 * fade {
                    let reach = Hero.swordReach - 1 - Double(layer) * 1.1
                    strokes.put(
                        UInt8(ascii: layer == 0 ? "#" : "="), x: x + direction.x * reach, y: y + direction.y * reach / 2,
                        up: Self.chest, size: 0.8, strokes.gray(fade * (1 - Double(layer) * 0.18))
                    )
                }
            }
        }
    }

    private func paintBlast(_ radius: Double, with brush: inout Brush) {
        brush.glow(x: x, y: y, up: 4, radius: radius * 2.4, brush.tone.ember, 0.6 * (1 - age))
        var dice = dice
        let tone = brush.tone
        brush.letters { strokes in
            for _ in 0..<90 {
                let heading = Heading(angle: .random(in: 0..<(2 * .pi), using: &dice))
                let reach = radius * Double.random(in: 0.15...1.1, using: &dice) * (0.35 + 0.65 * spread)
                let heat = 1 - age - reach / radius * 0.35 + .random(in: -0.15...0.15, using: &dice)
                guard heat > 0 else { continue }
                let color = heat > 0.55 ? tone.fire : (heat > 0.25 ? tone.ember : tone.gray(0.35))
                let code = UInt8(ascii: heat > 0.6 ? "#" : (heat > 0.3 ? "*" : "."))
                strokes.put(code, x: x + heading.x * reach, y: y + heading.y * reach / 2, up: 4 + age * 6, size: 0.7 + heat * 0.7, color)
            }
        }
    }

    /// Zigzags down the screen. The corners depend on where it strikes, so the bolt holds still while it lasts.
    private func paintBolt(from source: Position, with brush: inout Brush) {
        var dice = dice
        let color = brush.tone.gray(1 - age * 0.7)
        brush.glow(x: x, y: y, up: 4, radius: 26, brush.tone.gray(1), 0.5 * (1 - age))
        brush.letters { strokes in
            var spot = source
            let steps = 9
            for step in 1...steps {
                let share = Double(step) / Double(steps)
                let isLast = step == steps
                let next = Position(
                    x: source.x + (x - source.x) * share + (isLast ? 0 : .random(in: -4...4, using: &dice)),
                    y: source.y + (y - 1.5 - source.y) * share
                )
                let code = GunslingerArt.stroke(along: spot.heading(to: next))
                let length = spot.distance(to: next)
                for along in stride(from: 0, to: length, by: 0.8) {
                    let place = spot.moved(toward: next, by: along)
                    strokes.put(code, x: place.x, y: place.y, size: 1.1, color)
                }
                spot = next
            }
        }
    }

    // MARK: Gunfire

    /// A small word for a small sound.
    private func paintClick(with brush: inout Brush) {
        brush.write("click", x: x, y: y, up: 10 + spread * 1.2, size: 0.85, brush.tone.gray(1 - age * 0.8))
    }

    /// A white star that is gone almost at once.
    private func paintImpact(with brush: inout Brush) {
        brush.glow(x: x, y: y, up: Self.chest, radius: 12, brush.tone.gray(1), 0.5 * (1 - age))
        brush.letters { strokes in
            for ray in 0..<8 {
                let heading = Heading(angle: Double(ray) / 8 * 2 * .pi + 0.2)
                for step in 0..<3 {
                    let reach = 1 + spread * 4 + Double(step) * 1.1
                    strokes.put(UInt8(ascii: "*"), x: x + heading.x * reach, y: y, up: Self.chest + heading.y * reach, size: 1 - age * 0.4, strokes.gray(1 - age * 0.5))
                }
            }
        }
    }

    /// The ring of a shield, flying apart.
    private func paintShatter(_ radius: Double, with brush: inout Brush) {
        brush.glow(x: x, y: y, up: radius * 0.85, radius: radius * 2, brush.tone.shield, 0.4 * (1 - age))
        brush.letters { strokes in
            for step in 0..<Int(radius * 4) {
                let angle = Double(step) / (radius * 4).rounded(.down) * 2 * .pi
                let reach = radius * (1 + spread * (0.5 + 0.4 * Double(step * 7 % 5) / 5))
                strokes.put(ShieldArt.stroke(at: angle + age * 3), x: x + cos(angle) * reach, y: y, up: radius * 0.85 + sin(angle) * reach - age * 3, size: 1 - age * 0.5, age < 0.6 ? strokes.tone.shield : strokes.gray(0.4))
            }
        }
    }

    /// A star of fire at the end of the barrel, and light on everything close by.
    private func paintMuzzle(_ heading: Heading, isEvil: Bool, with brush: inout Brush) {
        let tone = brush.tone
        let hot = isEvil ? tone.hacker : tone.fire, cool = isEvil ? tone.hacker : tone.ember
        brush.glow(x: x, y: y, up: Self.chest, radius: isEvil ? 16 : 28, cool, 0.75 * (1 - age))
        var dice = dice
        brush.letters { strokes in
            for _ in 0..<(isEvil ? 14 : 34) {
                let isAhead = Int.random(in: 0..<3, using: &dice) > 0
                let direction = heading.turned(by: .random(in: isAhead ? -0.35...0.35 : -1.5...1.5, using: &dice))
                let reach = Double.random(in: 0...(isAhead ? 6 : 4), using: &dice) * (0.8 + 0.2 * spread)
                strokes.put(
                    Array("#*#+".utf8).randomElement(using: &dice)!, x: x + direction.x * reach, y: y + direction.y * reach / 2, up: Self.chest,
                    size: 1.2 - reach * 0.05, reach < 5 ? hot : cool
                )
            }
        }
    }

    private func paintSmoke(with brush: inout Brush) {
        var dice = dice
        brush.letters { strokes in
            for _ in 0..<4 {
                let drift = Double.random(in: -2.5...2.5, using: &dice), lift = Double.random(in: 3...8, using: &dice)
                strokes.put(
                    UInt8(ascii: age < 0.4 ? "o" : "."), x: x + drift * spread + sin(age * 5 + lift) * 0.5, y: y,
                    up: Self.chest + lift * spread, size: 0.7 + age * 0.6, strokes.gray(0.55 * (1 - age))
                )
            }
        }
    }

    /// They jump back toward the shooter and fall down.
    private func paintChips(_ heading: Heading, with brush: inout Brush) {
        var dice = dice
        brush.letters { strokes in
            for _ in 0..<12 {
                let direction = heading.turned(by: .random(in: -1.2...1.2, using: &dice))
                let reach = Double.random(in: 2...9, using: &dice) * age, jump = Double.random(in: 2...7, using: &dice)
                strokes.put(
                    Array("8#%.".utf8).randomElement(using: &dice)!, x: x + direction.x * reach, y: y + direction.y * reach / 2,
                    up: max(0, 4 + jump * age * 2 - 14 * age * age), size: 0.8, strokes.gray(0.9 * (1 - age * 0.7))
                )
            }
        }
    }

    private func paintShell(toLeft: Bool, with brush: inout Brush) {
        var dice = dice
        let reach = Double.random(in: 2...7, using: &dice) * (toLeft ? -1 : 1)
        let height = abs(cos(age * 7)) * (1 - age) * 6
        brush.letters { strokes in
            strokes.put(UInt8(ascii: Int(age * 9) % 2 == 0 ? "=" : "|"), x: x + reach * spread, y: y + 1, up: height, size: 0.75, strokes.tone.fire)
        }
    }

    private func paintRipple(with brush: inout Brush) {
        let radius = 3 + spread * 11
        brush.letters { strokes in
            let count = Int(radius * 5)
            for step in 0..<count where (step / 4) % 5 != 0 {
                let angle = Double(step) / Double(count) * 2 * .pi
                strokes.put(UInt8(ascii: "0"), x: x + cos(angle) * radius, y: y + sin(angle) * radius / 2, size: 0.65, strokes.gray(0.75 * (1 - age)))
            }
        }
    }

    // MARK: Fights in turns

    /// Two bright lines that cross the body, thick in the middle.
    private func paintSlash(isMirrored: Bool, with brush: inout Brush) {
        let side = isMirrored ? -1.0 : 1
        brush.glow(x: x, y: y, up: Self.chest, radius: 16, brush.tone.gray(1), 0.35 * (1 - age))
        brush.letters { strokes in
            for step in 0..<30 {
                let share = Double(step) / 29
                guard share < spread * 1.4 else { break }
                let along = (share - 0.5) * 22, thickness = (1 - abs(share - 0.5) * 2) * (1 - age)
                for layer in 0..<3 where Double(layer) < 0.4 + thickness * 3 {
                    strokes.put(
                        UInt8(ascii: isMirrored ? "\\" : "/"), x: x + along * side + Double(layer) * 0.9, y: y, up: Self.chest + along * 0.62,
                        size: 0.9 + thickness * 0.7, strokes.gray(1 - age * 0.7)
                    )
                }
            }
        }
    }

    /// Crystals that grow out of the ground and burst.
    private func paintFrost(with brush: inout Brush) {
        let ice = Ink(0x9BE4FF)
        brush.glow(x: x, y: y, up: 4, radius: 22, brush.tone.tint(ice), 0.5 * (1 - age))
        var dice = dice
        brush.letters { strokes in
            for crystal in 0..<9 {
                let side = (Double(crystal) - 4) * 1.9, tall = Double.random(in: 6...13, using: &dice) * (1 - abs(Double(crystal) - 4) * 0.11)
                let grown = min(1, age * 5), burst = max(0, age - 0.55) * 2.2
                for step in stride(from: 0, to: tall * grown, by: 1.1) {
                    let isTip = step + 1.1 >= tall * grown
                    strokes.put(
                        UInt8(ascii: isTip ? "^" : (crystal % 2 == 0 ? "|" : "!")), x: x + side * (1 + burst * 1.6) + side * step * 0.05, y: y, up: step + burst * 5,
                        size: 1.15 - burst * 0.5, strokes.tone.tint(ice, 1 - burst)
                    )
                }
                strokes.put(UInt8(ascii: "*"), x: x + side * (1.3 + spread), y: y, up: Double(crystal * 5 % 12) + age * 4, size: 0.9, strokes.tone.tint(ice, 1 - age))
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
                strokes.put(UInt8(ascii: index % 3 == 0 ? "+" : "*"), x: x + cos(angle) * 8.5, y: y + sin(angle) * 1.5, up: height, size: 1.2 - age * 0.5, strokes.tone.tint(color, 1 - age))
            }
        }
    }

    private func paintRing(_ radius: Double, with brush: inout Brush) {
        brush.letters { strokes in
            for ring in 0..<3 {
                let reach = radius * (0.3 + spread) - Double(ring) * 2.2
                guard reach > 1 else { continue }
                for step in 0..<Int(reach * 4) {
                    let angle = Double(step) / (reach * 4).rounded(.down) * 2 * .pi
                    strokes.put(
                        UInt8(ascii: ring == 0 ? "#" : "="), x: x + cos(angle) * reach, y: y + sin(angle) * reach / 2,
                        up: max(0, sin(angle * 9) * 2 * (1 - age)), size: 0.9, strokes.gray((1 - age) * (1 - Double(ring) * 0.25))
                    )
                }
            }
        }
    }

    private func scatter(count: Int, reach: Double, up: Double = EffectArt.chest, with brush: inout Brush, codes: String, _ color: Ink) {
        var dice = dice
        let codes = Array(codes.utf8)
        let code = codes[min(codes.count - 1, Int(age * Double(codes.count)))]
        brush.letters { strokes in
            for _ in 0..<count {
                let heading = Heading(angle: .random(in: 0..<(2 * .pi), using: &dice))
                let distance = 2 + spread * reach * Double.random(in: 0.4...1, using: &dice)
                strokes.put(code, x: x + heading.x * distance, y: y + heading.y * distance / 2, up: up, size: 1.1 - age * 0.4, color)
            }
        }
    }
}
