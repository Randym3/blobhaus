import Foundation

/// The bars, menus, and announcements of a fight. Like the other game, it never names an enemy.
struct BattleDisplay {
    let battle: Battle
    let spoils: Adventure.Spoils?

    static let panelTop = 34.4
    private var panel: PanelArt { PanelArt(clock: battle.clock) }

    func paint(with brush: inout Brush) {
        paintFoeBars(with: &brush)
        paintPanels(with: &brush)
        paintCaption(with: &brush)
        if let spoils { paintSpoils(spoils, with: &brush) }
        if case .lost = battle.phase {
            panel.title("You fainted", "Your friends carry you back to the map. Half of this trip's gold is gone.", y: 12, brush.tone.danger, age: battle.clock - battle.phaseBeganAt, with: &brush)
        }
    }

    // MARK: Over the foes

    private func paintFoeBars(with brush: inout Brush) {
        let tone = brush.tone
        for foe in battle.foes {
            if foe.isBoss {
                PanelArt.strip(from: 0, to: 4.5, with: &brush)
                GaugeArt(name: "BOSS", value: foe.health, full: foe.stats.health, color: GaugeArt.health, width: 100, isBig: true, clock: battle.clock, showsNumbers: false).paint(with: &brush, left: 20, y: 2)
                paintAilments(of: foe, x: 75, y: 3.8, with: &brush)
                continue
            }
            // Over their heads, where nobody stands in the way.
            let x = foe.home.x * Battle.zoom + battle.offset.x, y = (foe.home.y - 8.4) * Battle.zoom + battle.offset.y
            GaugeArt(name: "Lv\(foe.level)", value: foe.health, full: foe.stats.health, color: GaugeArt.health, width: 14, isBig: false, clock: battle.clock, showsNumbers: false).paint(with: &brush, left: x - 10, y: y)
            brush.line([(x - 5.4, y + 0.95), (x + 8.6, y + 0.95)], width: 0.55, tone.shadow, opacity: 0.6)
            if foe.gauge > 0.02 { brush.line([(x - 5.4, y + 0.95), (x - 5.4 + min(1, foe.gauge) * 14, y + 0.95)], width: 0.35, tone.fire) }
            paintAilments(of: foe, x: x, y: y - 1.4, with: &brush)
        }
    }

    private func paintAilments(of fighter: Fighter, x: Double, y: Double, with brush: inout Brush) {
        let ailments = Ailment.allCases.filter(fighter.has)
        guard !ailments.isEmpty else { return }
        let words = ailments.map(\.rawValue)
        var left = x - Double(words.joined(separator: " ").count) / 2
        for (ailment, word) in zip(ailments, words) {
            // Good for the hero is bad for the player's enemies, but the color says what it does to whoever has it.
            brush.writeBold(word, x: left + Double(word.count - 1) / 2, y: y, ailment.isGood ? brush.tone.fire : brush.tone.tint(Ink(0x9CF06B)))
            left += Double(word.count) + 1
        }
    }

    // MARK: The bottom of the screen

    private func paintPanels(with brush: inout Brush) {
        let top = Self.panelTop, bottom = 45.3
        // The place sinks into the dark behind the boxes.
        let dark = brush.tone.shadow
        brush.stamp("dusk", left: 0, top: top - 2.5, right: 150, bottom: top) { $0.box(left: 0, top: top - 2.5, right: 150, bottom: top, .down([.init(dark, 0), .init(dark, at: 1)])) }
        brush.box(left: 0, top: top, right: 150, bottom: 46, .flat(dark))
        panel.box(left: 1, top: top, right: 27, bottom: bottom, with: &brush)
        panel.box(left: 28.5, top: top, right: 95.5, bottom: bottom, with: &brush)
        panel.box(left: 97, top: top, right: 149, bottom: bottom, with: &brush)

        if let commands = battle.menus.first {
            panel.paint(commands, isActive: battle.menus.count == 1 && battle.aiming == nil, size: 1.5, with: &brush)
        } else {
            for (index, name) in ["Attack", "Skills", "Items", "Defend", "Run"].enumerated() {
                brush.write(name, left: Battle.Layout.commands.left, y: Battle.Layout.commands.top + Double(index) * 2, size: 1.5, brush.tone.gray(0.25))
            }
        }
        paintMiddle(with: &brush)
        paintStatus(with: &brush)
    }

    private func paintMiddle(with brush: inout Brush) {
        let tone = brush.tone, left = 32.0
        if let aiming = battle.aiming {
            let foe = battle[aiming.target]
            brush.write("Whom?", left: left, y: 37, size: 1.5, tone.gray(1))
            brush.write("Level \(foe.level)   \(Int(foe.health))/\(Int(foe.stats.health)) HP", left: left, y: 39.6, size: 1.2, tone.gray(0.8))
            if battle.heroClass == .mage, let weakness = foe.enemy?.book.weakness { brush.write("Weak to \(weakness.rawValue)", left: left, y: 41.4, size: 1.2, tone.shield) }
            brush.write("Arrows pick, SPACE goes, ESC goes back", left: left, y: 43.9, tone.gray(0.5))
            return
        }
        if battle.menus.count > 1, let list = battle.menus.last {
            panel.paint(list, with: &brush)
            brush.write(list.current?.hint ?? "", left: left, y: 44.2, tone.gray(0.7))
            return
        }
        if let commands = battle.menus.first {
            brush.write("What now?", left: left, y: 37, size: 1.5, tone.gray(1))
            brush.write(commands.current?.hint ?? "", left: left, y: 39.8, tone.gray(0.75))
            brush.write("Arrows pick, SPACE goes, ESC goes back", left: left, y: 43.9, tone.gray(0.5))
            return
        }
        if case .acting(let performance) = battle.phase, performance.action.isAttack {
            let isHero = performance.actor == Battle.heroID
            brush.write(isHero ? "SPACE when the circle flashes: harder hit" : "SPACE when the circle flashes: BLOCK", left: left, y: 37, size: 1.3, isHero ? tone.gray(0.8) : tone.fire)
            brush.write(isHero ? "One try for each hit." : "In time, it stops half of the hit or all of it.", left: left, y: 39.6, tone.gray(0.6))
        }
    }

    private func paintStatus(with brush: inout Brush) {
        let hero = battle.hero, tone = brush.tone
        brush.write("Mochi", left: 100, y: 36.1, size: 1.4, tone.tint(HeroArt.color(of: battle.heroClass)))
        brush.write("\(battle.heroClass.name)  Lv \(hero.level)", left: 109, y: 36.1, size: 1.1, tone.gray(0.7))
        if hero.isGuarding { brush.write("defending", left: 134, y: 36.1, tone.shield) }
        panel.vitals(Vitals(health: hero.health, mana: hero.mana, energy: hero.energy), of: hero.stats, left: 100, top: 38.3, width: 40, with: &brush)
        // The turn gauge.
        brush.write("TURN", left: 100, y: 43.8, tone.gray(0.5))
        let isReady = hero.gauge >= 1
        brush.box(left: 105, top: 43.5, right: 145.6, bottom: 44.1, .flat(Ink(0x0A0B12)))
        brush.box(left: 105, top: 43.5, right: 105 + min(1, hero.gauge) * 40.6, bottom: 44.1, .down(isReady ? tone.fire.lit(0.4) : Ink(0xC4CCE0), isReady ? tone.ember : Ink(0x6A7390)))
        paintAilments(of: hero, x: hero.home.x * Battle.zoom + battle.offset.x, y: (hero.home.y + 1.7) * Battle.zoom + battle.offset.y, with: &brush)
    }

    // MARK: Announcements

    private func paintCaption(with brush: inout Brush) {
        let y = battle.isBossFight ? 5.4 : 2.4
        switch battle.phase {
        case .opening: panel.title(battle.isBossFight ? "Boss" : "Fight", battle.isBossFight ? "No running from this one." : "Here they come.", y: 9, battle.isBossFight ? brush.tone.danger : brush.tone.fire, age: battle.clock, with: &brush)
        case .acting(let performance): panel.notice(performance.action.name, y: y, performance.actor == Battle.heroID ? brush.tone.fire : brush.tone.gray(1), with: &brush)
        case .running(let succeeds): panel.notice(!succeeds && battle.clock - battle.phaseBeganAt > 0.45 ? "No way through!" : "Run!", y: y, brush.tone.fire, with: &brush)
        default: break
        }
    }

    private func paintSpoils(_ spoils: Adventure.Spoils, with brush: inout Brush) {
        let tone = brush.tone, age = battle.clock - battle.phaseBeganAt
        guard age > 0.5 else { return }
        let hasGrown = spoils.levelAfter > spoils.levelBefore
        let lines = spoils.learned.count + (spoils.items.isEmpty ? 0 : 1) + (hasGrown ? 1 : 0)
        let bottom = 15.5 + Double(lines) * 1.9
        panel.box(left: 45, top: 5, right: 105, bottom: bottom, tone.fire, with: &brush)
        brush.write("VICTORY", x: 75, y: 7.2, size: 2.4, tone.fire)
        brush.write("+\(spoils.experience) experience     +\(spoils.gold) gold", x: 75, y: 9.7, size: 1.2, tone.gray(0.9))

        // Runs up to the next level, jumps, and goes on.
        let run = min(1, max(0, age - 0.7) / 0.9)
        let isPastLevel = hasGrown && run > 0.5
        let share = hasGrown
            ? (isPastLevel ? spoils.progressAfter * (run - 0.5) * 2 : spoils.progressBefore + (1 - spoils.progressBefore) * run * 2)
            : spoils.progressBefore + (spoils.progressAfter - spoils.progressBefore) * run
        GaugeArt(name: "Lv\(isPastLevel || !hasGrown ? spoils.levelAfter : spoils.levelBefore)", value: share, full: 1, color: Ink(0x7CF09A), width: 44, isBig: true, clock: battle.clock, showsNumbers: false).paint(with: &brush, left: 50, y: 12)

        var y = 14.4
        if hasGrown {
            if isPastLevel { brush.write("LEVEL UP!  Health and mana are full again.", x: 75, y: y, size: 1.25, tone.fire) }
            y += 1.9
        }
        for skill in spoils.learned {
            if isPastLevel { brush.write("New skill: \(skill.name)", x: 75, y: y, size: 1.25, tone.shield) }
            y += 1.9
        }
        if !spoils.items.isEmpty { brush.write("Taken: " + spoils.items.map(\.name).joined(separator: ", "), x: 75, y: y, size: 1.1, tone.gray(0.9)) }
        if age > 1.2, Int(battle.clock * 2.5) % 2 == 0 { brush.write("SPACE", x: 75, y: bottom + 1.4, size: 1.2, tone.gray(0.9)) }
    }
}
