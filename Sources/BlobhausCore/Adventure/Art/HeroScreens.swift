import Foundation

/// Three outfits next to each other. Pick one.
struct ClassScreen {
    let menu: Menu<HeroClass>
    let clock: Double

    func paint(on scene: inout Adventure.Scene) {
        let tone = scene.tone, panel = PanelArt(clock: clock)
        scene.look(at: PanelArt.wall(tone), named: "wall \(tone.name)")
        scene.display.write("WHO WILL YOU BE?", x: 75, y: 4, size: 2.4, tone.gray(1))
        for (index, row) in menu.rows.enumerated() {
            let left = menu.spot(of: index).x - 3, middle = left + 19.5, isHere = index == menu.cursor
            let color = tone.tint(HeroArt.color(of: row.choice))
            panel.box(left: left, top: 7.5, right: left + 39, bottom: 42, isHere ? color : nil, with: &scene.display)
            if isHere { scene.display.glow(x: middle, y: 16, radius: 20, color, 0.35) }
            // Something to stand on.
            for (down, reach, paint) in [(0.9, 11.4, Paint.flat(tone.shadow, 0.5)), (0.5, 11, .down(tone.panelEdge.shaded(0.4), tone.panelEdge.shaded(0.7))), (0, 11, .down(tone.panelEdge.shaded(0.25), tone.panelEdge))] {
                scene.display.shape(ovalPoints(x: middle, y: 20.5 + down, halfWidth: reach, halfHeight: reach * 0.17), isSmooth: true, paint)
            }
            var art = HeroArt(heroClass: row.choice, position: Position(x: middle, y: 20.5), clock: clock + Double(index))
            art.size = isHere ? 1.45 : 1.25
            // The one under the cursor shows what it can do.
            let beat = clock.truncatingRemainder(dividingBy: 1.8)
            if isHere, beat < 0.5 { art.pose = .windingUp(beat / 0.5) } else if isHere, beat < 0.8 { art.pose = .striking((beat - 0.5) / 0.3) }
            art.paint(with: &scene.display)
            scene.display.write(row.name.uppercased(), x: middle, y: menu.top, size: 2.1, isHere ? color : tone.gray(0.6))
            scene.display.write(row.detail, x: middle, y: menu.top + 1.9, tone.gray(0.6))
            for (line, text) in row.hint.wrapped(to: 34).enumerated() { scene.display.write(text, x: middle, y: menu.top + 3.8 + Double(line) * 1.2, tone.gray(isHere ? 0.9 : 0.5)) }
            paintStrengths(of: row.choice, left: left + 5, top: menu.top + 8.4, isHere: isHere, with: &scene.display)
            let first = row.choice.skills[0]
            scene.display.write("Starts with \(first.name)", x: middle, y: 40.2, isHere ? color : tone.gray(0.4))
        }
        panel.keys([("ARROWS", "pick"), ("SPACE", "start"), ("H", "go home")], with: &scene.display)
    }

    private func paintStrengths(of heroClass: HeroClass, left: Double, top: Double, isHere: Bool, with brush: inout Brush) {
        let stats = heroClass.stats(at: 10)
        let strengths: [(String, Double, Ink)] = [
            ("Health ", stats.health / 230, GaugeArt.health), ("Power  ", max(stats.attack, stats.magic) / 44, GaugeArt.energy),
            ("Mana   ", stats.mana / 95, GaugeArt.mana), ("Defense", stats.defense / 37, Ink(0xA9B4CC)), ("Speed  ", stats.speed / 21, Ink(0x3FE0C5)),
        ]
        for (index, strength) in strengths.enumerated() {
            let y = top + Double(index) * 1.55
            brush.write(strength.0, left: left, y: y, brush.tone.gray(isHere ? 0.8 : 0.4))
            brush.box(left: left + 9, top: y - 0.32, right: left + 29, bottom: y + 0.32, .flat(Ink(0x0A0B12)))
            brush.box(left: left + 9, top: y - 0.32, right: left + 9 + 20 * min(1, strength.1), bottom: y + 0.32, .down(strength.2.lit(0.25), strength.2.shaded(0.3)), opacity: isHere ? 1 : 0.4)
        }
    }
}

/// What you carry, what you wear, and what you know.
struct BagScreen {
    let journey: Journey
    let vitals: Vitals
    let menu: Menu<Item>?
    let gold: Int
    let clock: Double

    func paint(on scene: inout Adventure.Scene) {
        let tone = scene.tone, panel = PanelArt(clock: clock), heroClass = journey.heroClass ?? .knight
        let color = tone.tint(HeroArt.color(of: heroClass))
        scene.look(at: PanelArt.wall(tone), named: "wall \(tone.name)")
        panel.box(left: 3, top: 1.5, right: 72, bottom: 20.5, color, with: &scene.display)
        var art = HeroArt(heroClass: heroClass, position: Position(x: 17, y: 16.5), clock: clock)
        art.size = 1.3
        art.paint(with: &scene.display)
        scene.display.write("MOCHI", left: 33, y: 3.8, size: 2, color)
        scene.display.write("\(heroClass.name), level \(journey.level)", left: 45, y: 3.9, size: 1.1, tone.gray(0.8))
        panel.vitals(vitals, of: journey.stats, left: 33, top: 6.6, width: 31, with: &scene.display)
        GaugeArt(name: "XP", value: journey.progress, full: 1, color: Ink(0x7CF09A), width: 31.8, isBig: false, clock: clock, showsNumbers: false).paint(with: &scene.display, left: 33, y: 12.3)
        scene.display.write(heroClass.weaponName(tier: journey.weapon), left: 33, y: 14.8, tone.gray(0.9))
        scene.display.write(HeroClass.armorName(tier: journey.armor), left: 53, y: 14.8, tone.gray(0.9))
        let stats = journey.stats
        scene.display.write("Attack \(Int(stats.attack))  Magic \(Int(stats.magic))  Defense \(Int(stats.defense))", left: 33, y: 16.6, tone.gray(0.6))
        scene.display.write("$ \(gold)", left: 33, y: 18.5, size: 1.3, tone.fire)

        panel.box(left: 3, top: 21.5, right: 72, bottom: 43, with: &scene.display)
        scene.display.write("BAG", left: 7, y: 23.3, size: 1.6, tone.fire)
        if let menu, !menu.rows.isEmpty {
            panel.paint(menu, with: &scene.display)
            scene.display.write(menu.current?.hint ?? "", left: 8, y: 41.4, tone.gray(0.75))
        } else {
            scene.display.write("Nothing in it. Camps sell things, and chests hold some.", left: 8, y: 27, tone.gray(0.6))
        }
        paintSkills(of: heroClass, color, with: &scene.display)
        panel.keys([("ARROWS", "pick"), ("SPACE", "use"), ("ESC", "close")], with: &scene.display)
    }

    private func paintSkills(of heroClass: HeroClass, _ color: Ink, with brush: inout Brush) {
        let tone = brush.tone
        PanelArt(clock: clock).box(left: 75, top: 1.5, right: 147, bottom: 43, with: &brush)
        brush.write("SKILLS", left: 79, y: 3.8, size: 1.6, tone.fire)
        for (index, skill) in heroClass.skills.enumerated() {
            let y = 7.2 + Double(index) * 4.5, isKnown = skill.level <= journey.level
            brush.write(isKnown ? "*" : "-", left: 79, y: y, size: 1.6, isKnown ? color : tone.gray(0.3))
            brush.write(skill.name, left: 82, y: y, size: 1.4, isKnown ? tone.gray(1) : tone.gray(0.4))
            brush.write(isKnown ? skill.price : "level \(skill.level)", left: 128, y: y, size: 1.1, isKnown ? tone.fire : tone.gray(0.4))
            brush.write(skill.summary, left: 82, y: y + 1.7, tone.gray(isKnown ? 0.6 : 0.3))
        }
    }
}

private extension String {
    /// Breaks between words.
    func wrapped(to width: Int) -> [String] {
        split(separator: " ").reduce(into: [""]) { lines, word in
            let last = lines[lines.count - 1]
            if last.isEmpty { lines[lines.count - 1] = String(word) } else if last.count + word.count < width { lines[lines.count - 1] += " " + word } else { lines.append(String(word)) }
        }
    }
}
