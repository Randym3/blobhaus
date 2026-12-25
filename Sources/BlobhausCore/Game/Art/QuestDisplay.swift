import Foundation

/// The numbers in the corners, the keys at the bottom, and the announcements in between. The middle of the sky stays free for the mountain.
/// It never names an enemy or a place. The drawings are the joke, and players get to work it out.
struct QuestDisplay {
    /// What only the story knows.
    struct Trip {
        let title: String
        let level: Int
        let progress: Double
        let gold: Int
        let potions: Int
    }

    let quest: Quest
    var trip: Trip?

    private var panel: PanelArt { PanelArt(clock: quest.clock) }

    func paint(with pen: inout Pen) {
        paintHealth(with: &pen)
        paintProgress(with: &pen)
        paintPowers(with: &pen)
        paintBossBar(with: &pen)
        paintAnnouncement(with: &pen)
    }

    private func paintHealth(with pen: inout Pen) {
        let hero = quest.hero
        GaugeArt(name: "HP", value: hero.health, full: hero.gear.health, color: GaugeArt.health, width: 38, isBig: true, clock: quest.clock).paint(with: &pen, left: 1.6, y: 1.6)
        GaugeArt(name: "FOCUS", value: hero.focus, full: hero.gear.focus, color: GaugeArt.focus, width: 22, isBig: false, clock: quest.clock, showsNumbers: false).paint(with: &pen, left: 1.6, y: 3.5)
        paintChambers(left: 33, y: 3.5, with: &pen)
    }

    /// Six chambers. They fill up one by one while you reload.
    private func paintChambers(left: Double, y: Double, with pen: inout Pen) {
        let hero = quest.hero
        var loaded = hero.rounds
        if let act = hero.act, act.kind == .reload, !act.hasLanded { loaded = max(loaded, Int(act.progress(at: quest.clock) * Double(Hero.chambers))) }
        pen.shade(left: left - 1, top: y - 0.6, right: left + Double(Hero.chambers) * 1.7 + 0.6, bottom: y + 0.6)
        for chamber in 0..<Hero.chambers {
            pen.write(chamber < loaded ? "@" : "o", x: left + Double(chamber) * 1.7, y: y, size: 1.25, chamber < loaded ? pen.tone.fire : pen.tone.gray(0.35))
        }
    }

    private func paintProgress(with pen: inout Pen) {
        let tone = pen.tone, right = Eye.columns - 1.6
        func line(_ text: String, y: Double, _ color: Ink, size: Double = 1) {
            let left = right - Double(text.count) * size
            pen.shade(left: left - 0.6, top: y - 0.6 * size, right: Eye.columns, bottom: y + 0.6 * size)
            pen.write(text, left: left, y: y, size: size, color)
        }
        if let trip {
            line("\(trip.title)   Lv \(trip.level)   $\(trip.gold)", y: 1.5, tone.gray(0.95), size: 1.2)
            let cells = 20, filled = Int(trip.progress * Double(cells))
            line("next [" + String(repeating: "=", count: filled) + String(repeating: ".", count: cells - filled) + "]", y: 3.3, GaugeArt.growth.dimmed(to: 0.8))
        } else {
            let title = "Level \(quest.place.number)" + (quest.round > 1 ? "  round \(quest.round)" : "")
            line("\(title)   $\(quest.haul.gold)", y: 1.5, tone.gray(0.95), size: 1.2)
        }
        guard !quest.isCleared else { return }
        let wave = quest.isBossFight ? "BOSS" : "wave \(quest.wave + 1) of \(quest.waveCount)"
        line("\(quest.difficulty.name.lowercased())   \(wave)", y: trip == nil ? 3.2 : 4.9, quest.isBossFight ? tone.danger : tone.gray(0.6))
    }

    /// What this class can do, and how soon it can do it again.
    private func paintPowers(with pen: inout Pen) {
        guard Buttons.current.areOnKeyboard else { return }
        let hero = quest.hero, tone = pen.tone, y = Eye.rows - 1.1
        pen.shade(left: 0, top: y - 0.9, right: Eye.columns, bottom: Eye.rows, to: 0.12)
        var left = 1.6
        func key(_ key: String, _ name: String, rest: Double = 0, isReady: Bool = true, _ color: Ink) {
            pen.write("[\(key)]", left: left, y: y, isReady && rest == 0 ? tone.gray(1) : tone.gray(0.4))
            let start = left + Double(key.count) + 2.6, ready = Int((1 - rest) * Double(name.count))
            for (index, code) in name.utf8.enumerated() {
                // The name fills up with color while the power rests.
                pen.put(code, x: start + Double(index) + 0.5, y: y, index < ready ? (isReady ? color : tone.gray(0.4)) : tone.gray(0.25))
            }
            left = start + Double(name.count) + 1.8
        }
        key("CLICK", "shoot", isReady: hero.rounds > 0, tone.fire)
        key("R", "reload", isReady: hero.rounds < Hero.chambers, tone.gray(0.7))
        for slot in Power.Slot.allCases {
            let power = hero.gear.heroClass.power(in: slot)
            if hero.gear.has(slot) {
                key(slot.key, power.name.lowercased(), rest: hero.rest(of: slot, at: quest.clock), isReady: hero.focus >= power.cost, hero.gear.heroClass.color)
            } else {
                key(slot.key, "level \(slot.level)", isReady: false, tone.gray(0.3))
            }
        }
        key("SHIFT", "dash", isReady: quest.clock - hero.dashedAt >= 0.6, tone.gray(0.7))
        if let trip {
            key("1", "potion x\(trip.potions)", isReady: trip.potions > 0, tone.good)
            key("I", "bag", tone.gray(0.7))
            key("ESC", "map", tone.gray(0.7))
        } else {
            key("H", "home", tone.gray(0.7))
        }
    }

    private func paintBossBar(with pen: inout Pen) {
        guard let boss = quest.foes.first(where: \.enemy.isBoss) else { return }
        let width = 66.0, left = (Eye.columns - width) / 2, y = Eye.rows - 3.4
        GaugeArt(name: "", value: boss.health, full: boss.maxHealth, color: GaugeArt.health, width: width, isBig: true, clock: quest.clock, showsNumbers: false).paint(with: &pen, left: left - 1.2, y: y)
        if boss.shield.isUp {
            GaugeArt(name: "", value: boss.shield.left, full: boss.shield.full, color: pen.tone.shield, width: width, isBig: false, clock: quest.clock, showsNumbers: false).paint(with: &pen, left: left - 1.2, y: y - 1.7)
        }
    }

    private func paintAnnouncement(with pen: inout Pen) {
        let age = quest.clock - quest.stageBeganAt, tone = pen.tone
        switch quest.stage {
        case .fighting:
            guard age < 1.8 else { return }
            if quest.isBossFight {
                announce("Boss", bossHint, tone.danger, age, with: &pen)
            } else if quest.foes.contains(where: \.enemy.isHacker) {
                announce("Wave \(quest.wave + 1)", gunfightHint, tone.gray(1), age, with: &pen)
            } else if quest.wave == 0 {
                announce(trip?.title ?? "Level \(quest.place.number)", trip == nil ? "Clear 3 waves to open the way." : "Beat them all to raise the flag.", tone.gray(1), age, with: &pen)
            } else {
                announce("Wave \(quest.wave + 1)", "Here they come.", tone.gray(1), age, with: &pen)
            }
        case .cleared:
            if age < 2.5 { announce("All clear", trip == nil ? "Walk right to go on, or press H to go home." : "Walk to the flag.", tone.fire, age, with: &pen) }
            guard trip == nil else { return }
            let slide = (quest.clock * 5).truncatingRemainder(dividingBy: 3)
            for row in 0..<7 { pen.writeClearly(">>>", x: Eye.columns - 7 + slide - abs(Double(row) - 3), y: Eye.rows / 2 - 3 + Double(row), tone.fire) }
        case .fainted:
            announce("You fainted", trip == nil ? "Your friends carry you home with half of the gold." : "Half of the gold from here is gone. What you learned stays.", tone.danger, age, with: &pen)
        }
    }

    private var bossHint: String { quest.difficulty.bossesRush ? "Stay out of the red lane." : "The last one here." }

    private var gunfightHint: String {
        quest.foes.contains { $0.shield.isUp } ? "Break the blue shields first." : "They hide and shoot. So can you."
    }

    private func announce(_ title: String, _ line: String, _ color: Ink, _ age: Double, with pen: inout Pen) {
        panel.title(title, line, y: 8.6, color, age: age, with: &pen)
    }
}
