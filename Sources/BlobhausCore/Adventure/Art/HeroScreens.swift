import Foundation

/// Three heroes stand in the field and wait to be picked.
struct ClassScreen {
    let menu: Menu<HeroClass>
    let clock: Double

    private static let eye = Eye(at: Vector(75, 9, 106), lookingDown: 0.2, spread: 0.78)
    private static let feet = 20.6

    func painted() -> Pen {
        var pen = Pen(on: world.printed())
        let tone = pen.tone, panel = PanelArt(clock: clock)
        pen.writeClearly("WHO WILL YOU BE?", x: 75, y: 3, size: 2.2, tone.gray(1))
        for (index, row) in menu.rows.enumerated() {
            let left = menu.spot(of: index).x - 3, middle = left + 19.5, isHere = index == menu.cursor, color = isHere ? row.choice.color : tone.gray(0.6)
            pen.box(left: left, top: menu.top - 1.6, right: left + 39, bottom: 43.6, isHere ? color : nil)
            pen.write(row.name.uppercased(), x: middle, y: menu.top, size: 1.9, color)
            pen.write(row.detail, x: middle, y: menu.top + 1.7, tone.gray(0.6))
            for (line, text) in row.hint.wrapped(to: 34).enumerated() { pen.write(text, x: middle, y: menu.top + 3.3 + Double(line) * 1.2, tone.gray(isHere ? 0.9 : 0.5)) }
            paintPowers(of: row.choice, left: left + 2.4, top: menu.top + 6.4, isHere: isHere, with: &pen)
            paintStrengths(of: row.choice, left: left + 5, top: menu.top + 15.2, isHere: isHere, with: &pen)
        }
        panel.keys([("ARROWS", "pick"), ("SPACE", "start"), ("H", "go home")], with: &pen)
        return pen
    }

    private var world: Diorama {
        var world = PlaceArt.of(.backlogFields).diorama(eye: Self.eye, clock: clock)
        for (index, row) in menu.rows.enumerated() {
            let isHere = index == menu.cursor, column = menu.spot(of: index).x + 16.5
            let spot = Self.eye.ground(under: Position(x: column, y: Self.feet), height: 0).raised()
            // The one under the cursor shows what it can do.
            let beat = clock.truncatingRemainder(dividingBy: 1.8)
            HeroFigure(heroClass: row.choice, clock: clock + Double(index), strike: isHere && beat < 0.35 ? beat / 0.35 : 1).add(to: &world, at: spot, facing: Heading(0.2, 1), size: isHere ? 1.12 : 0.95)
            if isHere { world.lamp(at: spot + Vector(0, 16, 12), row.choice.color, reach: 13, 1.6) }
        }
        return world
    }

    /// The four things that only this class can do.
    private func paintPowers(of heroClass: HeroClass, left: Double, top: Double, isHere: Bool, with pen: inout Pen) {
        for slot in Power.Slot.allCases {
            let power = heroClass.power(in: slot), y = top + Double(slot.rawValue) * 2.2
            pen.write(power.name, left: left, y: y, size: 1.05, isHere ? heroClass.color : pen.tone.gray(0.45))
            for (line, text) in power.summary.wrapped(to: 31).prefix(2).enumerated() { pen.write(text, left: left + 9.6, y: y - 0.05 + Double(line) * 0.95, size: 0.9, pen.tone.gray(isHere ? 0.75 : 0.35)) }
        }
    }

    private func paintStrengths(of heroClass: HeroClass, left: Double, top: Double, isHere: Bool, with pen: inout Pen) {
        let build = heroClass.build
        let strengths: [(String, Double, Ink)] = [
            ("Health", build.health / 135, GaugeArt.health), ("Focus ", build.focus / 135, GaugeArt.focus), ("Aim   ", build.aim / 1.15, pen.tone.fire), ("Speed ", (build.speed - 0.6) / 0.55, pen.tone.good),
        ]
        for (index, strength) in strengths.enumerated() {
            let y = top + Double(index) * 1.25, cells = 20, full = Int((strength.1 * Double(cells)).rounded())
            pen.write(strength.0, left: left, y: y, pen.tone.gray(isHere ? 0.8 : 0.4))
            pen.write(String(repeating: "#", count: full), left: left + 8, y: y, strength.2, opacity: isHere ? 1 : 0.4)
            pen.write(String(repeating: ".", count: max(0, cells - full)), left: left + 8 + Double(full), y: y, pen.tone.gray(0.3))
        }
    }
}

/// What you carry, what you wear, and what you can do.
struct BagScreen {
    let journey: Journey
    let menu: Menu<Item>?
    let gold: Int
    let clock: Double

    private var heroClass: HeroClass { journey.heroClass ?? .knight }

    func painted() -> Pen {
        let eye = Eye(at: Vector(75, 13, 98), lookingDown: 0.38, spread: 0.7), spot = Vector(50.5, 0, 54)
        var world = PlaceArt.of(.backlogFields).diorama(eye: eye, clock: clock)
        world.moonlight = 0.3
        world.dusk = 0.08
        world.haze *= 0.4
        HeroFigure(heroClass: heroClass, clock: clock).add(to: &world, at: spot, facing: Heading(0.35, 0.9), size: 1)
        world.lamp(at: spot + Vector(5, 16, 14), Ink(0xF0E4D0), reach: 16, 1.7)
        var pen = Pen(on: world.printed())
        paintHero(with: &pen)
        paintBag(with: &pen)
        paintPowers(with: &pen)
        PanelArt(clock: clock).keys([("ARROWS", "pick"), ("SPACE", "use"), ("ESC", "close")], with: &pen)
        return pen
    }

    private func paintHero(with pen: inout Pen) {
        let tone = pen.tone, color = heroClass.color, gear = journey.gear
        pen.box(left: 31, top: 1.5, right: 72, bottom: 20.5, color)
        pen.write("MOCHI", left: 34, y: 3.8, size: 2, color)
        pen.write("\(heroClass.name), level \(journey.level)", left: 46, y: 3.9, size: 1.1, tone.gray(0.8))
        GaugeArt(name: "next", value: journey.progress, full: 1, color: GaugeArt.growth, width: 27, isBig: false, clock: clock, showsNumbers: false).paint(with: &pen, left: 34, y: 6.4)
        let lines: [(String, String)] = [
            ("Health", "\(Int(gear.health))"), ("Focus", "\(Int(gear.focus))"), ("Revolver", "\(Int(gear.revolverDamage)) a shot"),
            (heroClass.weaponName(tier: journey.weapon), "\(Int(gear.strikeDamage))"), (HeroClass.armorName(tier: journey.armor), gear.softening < 1 ? "-\(Int(((1 - gear.softening) * 100).rounded()))%" : ""),
        ]
        for (index, line) in lines.enumerated() {
            let y = 8.8 + Double(index) * 1.7
            pen.write(line.0, left: 34, y: y, size: 1.1, tone.gray(0.65))
            pen.write(line.1, left: 55, y: y, size: 1.1, tone.gray(1))
        }
        pen.write("$ \(gold)", left: 34, y: 18.3, size: 1.3, tone.fire)
    }

    private func paintBag(with pen: inout Pen) {
        let tone = pen.tone
        pen.box(left: 3, top: 21.5, right: 72, bottom: 43)
        pen.write("BAG", left: 7, y: 23.3, size: 1.6, tone.fire)
        if let menu, !menu.rows.isEmpty {
            PanelArt(clock: clock).paint(menu, with: &pen)
            pen.write(menu.current?.hint ?? "", left: 8, y: 41.4, tone.gray(0.75))
        } else {
            pen.write("Nothing in it. Camps sell things, and chests hold some.", left: 8, y: 27, tone.gray(0.6))
        }
    }

    private func paintPowers(with pen: inout Pen) {
        let tone = pen.tone
        pen.box(left: 75, top: 1.5, right: 147, bottom: 43)
        pen.write("POWERS", left: 79, y: 3.8, size: 1.6, tone.fire)
        pen.write("CLICK", left: 79, y: 8, size: 1.2, tone.gray(0.6))
        pen.write("Revolver", left: 90, y: 8, size: 1.5, tone.gray(1))
        pen.write("Six rounds. A click, a moment, and then it goes off.", left: 90, y: 9.8, tone.gray(0.6))
        for slot in Power.Slot.allCases {
            let power = heroClass.power(in: slot), y = 14.4 + Double(slot.rawValue) * 6.4, isKnown = journey.gear.has(slot)
            pen.write(slot.key, left: 79, y: y, size: 1.2, tone.gray(isKnown ? 0.6 : 0.3))
            pen.write(power.name, left: 90, y: y, size: 1.5, isKnown ? heroClass.color : tone.gray(0.4))
            pen.write(isKnown ? (power.cost > 0 ? "\(Int(power.cost)) focus" : "free") : "level \(slot.level)", left: 132, y: y, size: 1.1, isKnown ? GaugeArt.focus : tone.gray(0.4))
            for (row, line) in power.summary.wrapped(to: 52).enumerated() { pen.write(line, left: 90, y: y + 1.8 + Double(row) * 1.3, tone.gray(isKnown ? 0.6 : 0.3)) }
        }
    }
}

extension String {
    /// Breaks between words.
    func wrapped(to width: Int) -> [String] {
        split(separator: " ").reduce(into: [""]) { lines, word in
            let last = lines[lines.count - 1]
            if last.isEmpty { lines[lines.count - 1] = String(word) } else if last.count + word.count < width { lines[lines.count - 1] += " " + word } else { lines.append(String(word)) }
        }
    }
}
