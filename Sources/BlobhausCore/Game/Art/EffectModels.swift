import Foundation

/// Sparks, smoke, blasts, and everything else that is gone a moment later. `age` runs from 0 to 1.
extension Effect {
    func show(in world: inout Diorama, age: Double, clock: Double) {
        let ground = position.raised(), left = 1 - age
        switch kind {
        case .number: break
        case .swing(let heading, let isMirrored): showSwing(heading, isMirrored, in: &world, age)
        case .blast(let radius):
            world.lamp(at: position.raised(6), Ink(0xFFB24A), reach: radius * 1.6, 2.6 * left)
            let burst = 1 - left * left * left
            for part in 0..<9 {
                let angle = Double(part) * 2.4, away = radius * 0.55 * burst * (part % 3 == 0 ? 0.4 : 1), size = radius * 0.42 * left + 0.4
                var fire = Material.light(age < 0.3 ? Ink(0xFFE9B0) : (age < 0.6 ? Ink(0xF7923C) : Ink(0x8A4A34)), Float(1.25 - age * 0.8))
                fire.isFaint = age > 0.45
                world.add(ball(size, fire), at: position.raised(3 + Double(part % 4) * 1.6 + age * 7) + Vector(Float(cos(angle) * away), 0, Float(sin(angle) * away)))
            }
            ring(radius * (0.4 + 0.75 * burst), "*", Ink(0xFFC45C), left, in: &world)
        case .bolt(let source, let isFromSky):
            guard age < 0.75 else { return }
            let start = isFromSky ? position.raised(60) + Vector(9, 0, -12) : source.raised(6), end = position.raised(5)
            world.lamp(at: position.raised(8), Ink(0xA9D0FF), reach: 26, 2.4 * left)
            let flicker = Double(Int(clock * 30) % 5)
            var model = Model()
            model.path((0...7).map { step in
                let share = Float(step) / 7, off = step == 0 || step == 7 ? 0 : 1.0
                return start + (end - start) * share + Vector(Float(sin(Double(step) * 5.1 + flicker) * 2.6 * off), Float(cos(Double(step) * 3.7 + flicker) * 1.4 * off), 0)
            }, 0.9 * left + 0.3, .light(Ink(0xDCEBFF), 1.4))
            world.add(model, at: .zero)
        case .clang(let heading):
            world.lamp(at: position.raised(6), Ink(0xFFE0A8), reach: 12, 1.6 * left)
            for spark in 0..<7 {
                let way = heading.turned(by: Double(spark - 3) * 0.42)
                world.write(["*", "+", "/", "-"][spark % 4], at: position.moved(way, by: 1 + age * 11).raised(5.5 + sin(Double(spark) * 2) * 3), Ink(0xFFE9B0), brightness: 1.2 * left, isOnTop: true)
            }
        case .sparks(let color):
            for spark in 0..<8 {
                let angle = Double(spark) * 0.8 + position.x, away = 1.5 + age * 9
                world.write(spark % 2 == 0 ? "*" : "'", at: position.raised(5 + sin(Double(spark) * 1.9) * 3 + age * 5 - age * age * 12) + Vector(Float(cos(angle) * away), 0, Float(sin(angle) * away)), color, brightness: 1.3 * left)
            }
        case .puff:
            for part in 0..<6 {
                let angle = Double(part) * 1.05, away = 2.5 + age * 6
                world.add(ball(2.9 * left + 0.3, Material(Ink(0xB9BECB), 0.7).faint), at: position.raised(2.6 + age * 5 + Double(part % 2) * 2) + Vector(Float(cos(angle) * away), 0, Float(sin(angle) * away * 0.7)))
            }
        case .smoke:
            world.add(ball(1.2 + age * 2.6, Material(Ink(0x9298A6), 0.6).faint), at: position.raised(5.5 + age * 9) + Vector(Float(sin(age * 5 + position.x) * 1.2), 0, 0))
        case .click:
            if age < 0.6 { world.write("click", at: position.raised(12 + age * 3), Ink(0xDADDE8), brightness: left, isOnTop: true) }
        case .impact:
            world.lamp(at: position.raised(5), Ink(0xFFD98A), reach: 9, 1.8 * left)
            world.write("\\|/", at: position.raised(7.4), Ink(0xFFF3CF), brightness: 1.4, isOnTop: true)
            world.write("-*-", at: position.raised(5.5), Ink(0xFFF3CF), brightness: 1.4, isOnTop: true)
            world.write("/|\\", at: position.raised(3.6), Ink(0xFFF3CF), brightness: 1.4, isOnTop: true)
        case .muzzle(_, let isEvil):
            world.lamp(at: position.raised(6), isEvil ? Ink(0x9CFFC4) : Ink(0xFFD98A), reach: 17, 2.4 * left)
        case .chips(let heading):
            for chip in 0..<7 {
                let way = heading.turned(by: (Double(chip) - 3) * 0.4), up = 4 + Double(chip % 3) * 2 + age * 13 - age * age * 24
                world.write(["#", "%", "o", "."][chip % 4], at: position.moved(way, by: age * 13).raised(max(0.4, up)), Ink(0xC4C8D4), brightness: 1.1 - age * 0.6)
            }
        case .shatter(let radius):
            for piece in 0..<14 {
                let angle = Double(piece) * 0.45, away = radius * (0.8 + age)
                world.write(["/", "\\", "<", ">", "_"][piece % 5], at: position.raised(6 + sin(Double(piece) * 1.7) * 5 - age * age * 9) + Vector(Float(cos(angle) * away), 0, Float(sin(angle) * away)), Ink(0x9CD4FF), brightness: 1.4 * left, isOnTop: true)
            }
        case .shell(let toLeft):
            let up = 6 + age * 16 - age * age * 26
            world.write("'", at: position.raised(max(0.3, up)) + Vector(Float(toLeft ? -age : age) * 9, 0, 0), Ink(0xE0B050), brightness: 1.2)
        case .ripple: ring(1 + age * 7, "~", Ink(0xA9C4DC), left * 0.8, in: &world)
        case .dust:
            for part in 0..<5 { world.write("o", at: ground + Vector(Float(Double(part) * 2.6 - 5 - age * 3), Float(1 + age * 3 + Double(part % 2)), Float(part % 3)), Ink(0x9DA3B2), brightness: left) }
        case .slash(let isMirrored):
            for step in -3...3 {
                let share = Double(step) / 3
                world.write(isMirrored ? "\\" : "/", at: position.raised(6 + share * 5) + Vector(Float(isMirrored ? -share * 5 : share * 5), 0, 5), .white, brightness: 1.5 * left, isOnTop: true)
            }
        case .frost:
            world.lamp(at: position.raised(5), Ink(0x9CD4FF), reach: 20, 1.8 * left)
            for spike in 0..<14 {
                let angle = Double(spike) / 14 * 2 * .pi + 0.2, away = 9 + Double(spike % 3) * 4, high = (3.4 + Double(spike % 4)) * min(1, age * 9) * min(1, left * 2.6)
                guard high > 0.2 else { continue }
                var model = Model()
                model.cone(0, high, 0, 1.3, top: 0.05, high, lean: cos(angle) * -0.3, Material(Ink(0xBFE0FF), 0.75, edge: Ink(0x7CC4FF), shining: 0.25, polish: 1))
                world.add(model, at: ground + Vector(Float(cos(angle) * away), 0, Float(sin(angle) * away)))
            }
        case .sparkle:
            for spark in 0..<10 {
                let angle = Double(spark) * 2.1 + age * 2
                world.write(spark % 3 == 0 ? "+" : "*", at: position.raised(age * 15 + Double(spark % 4) * 2.4) + Vector(Float(cos(angle) * 6), 0, Float(sin(angle) * 6)), Ink(0x9CF0B4), brightness: 1.3 * left, isOnTop: true)
            }
        case .ring(let radius):
            ring(radius * (1 - left * left), "=", Ink(0xDADDE8), left, in: &world)
            ring(radius * (1 - left * left) * 0.8, "-", Ink(0x9DA3B2), left * 0.7, in: &world)
        }
    }

    private func ball(_ radius: Double, _ material: Material) -> Model {
        var model = Model()
        model.ball(0, 0, 0, radius, material)
        return model
    }

    /// Characters that lie on the ground in a circle.
    private func ring(_ radius: Double, _ letter: String, _ color: Ink, _ strength: Double, in world: inout Diorama) {
        guard radius > 0.5 else { return }
        let count = min(70, max(8, Int(radius * 3)))
        for index in 0..<count {
            let angle = Double(index) / Double(count) * 2 * .pi
            world.write(letter, at: position.raised(0.4) + Vector(Float(cos(angle) * radius), 0, Float(sin(angle) * radius)), color, brightness: strength * 1.2)
        }
    }

    /// A trail of light behind the blade, widest in the middle.
    private func showSwing(_ heading: Heading, _ isMirrored: Bool, in world: inout Diorama, _ age: Double) {
        let reach = 13.5, turn = isMirrored ? -1.0 : 1, end = -1.3 + 2.6 * min(1, age * 1.8), start = max(-1.3, end - 2.2)
        var model = Model()
        let spots = (0...7).map { step -> Vector in
            let way = heading.turned(by: (start + (end - start) * Double(step) / 7) * turn)
            return position.raised(5.5) + way.flat * Float(reach) + Vector(0, Float(sin(Double(step) * 0.45) * 1.4), 0)
        }
        for (index, pair) in zip(spots, spots.dropFirst()).enumerated() {
            let width = 1.9 * sin(Double(index + 1) / 8 * .pi) * (1 - age * 0.7)
            model.rod(pair.0, pair.1, width + 0.2, .light(.white, Float(1.2 - age * 0.7)))
        }
        world.add(model, at: .zero)
    }
}
