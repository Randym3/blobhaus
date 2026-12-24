import Foundation

/// The numbers at the top, the keys at the bottom, and the announcements in between.
/// It never names an enemy or a place. The drawings are the joke, and players get to work it out.
struct QuestDisplay {
    let quest: Quest
    let columns: Double
    let rows: Double

    func paint(notice: String?, with brush: inout Brush) {
        paintStatus(with: &brush)
        paintKeys(with: &brush)
        paintBossBar(with: &brush)
        paintAnnouncement(with: &brush)
        if let notice { PanelArt(clock: quest.clock).notice(notice, y: 4.8, brush.tone.fire, with: &brush) }
    }

    private func paintStatus(with brush: inout Brush) {
        let tone = brush.tone, hero = quest.hero
        PanelArt.strip(from: 0, to: 3.2, with: &brush)
        GaugeArt(name: "HP", value: hero.health, full: hero.gear.health, color: GaugeArt.health, width: 40, isBig: true, clock: quest.clock).paint(with: &brush, left: 2, y: 1.6)
        GaugeArt(name: "FOCUS", value: hero.focus, full: hero.gear.focus, color: GaugeArt.mana, width: 20, isBig: false, clock: quest.clock).paint(with: &brush, left: 50, y: 1.6)
        paintChambers(left: 80, with: &brush)
        brush.write("$ \(quest.haul.gold)", left: 101, y: 1.6, tone.fire)
        brush.write(quest.difficulty.name.uppercased(), left: 110, y: 1.6, quest.difficulty == .hard ? tone.danger : tone.gray(0.5))
        let isLastWave = quest.wave == quest.place.waves.count - 1
        let wave = isLastWave ? "BOSS" : "wave \(quest.wave + 1) of \(quest.place.waves.count)"
        let title = "Level \(quest.place.number)  \(wave)" + (quest.round > 1 ? "  round \(quest.round)" : "")
        brush.write(title, left: columns - Double(title.count) - 2, y: 1.6, tone.gray(0.8))
    }

    /// Six chambers. They fill up one by one while you reload.
    private func paintChambers(left: Double, with brush: inout Brush) {
        var loaded = quest.hero.rounds
        if let act = quest.hero.act, act.kind == .reload, !act.hasLanded {
            loaded = max(loaded, Int(act.progress(at: quest.clock) * Double(Hero.chambers)))
        }
        for chamber in 0..<Hero.chambers {
            let isLoaded = chamber < loaded
            let x = left + 1 + Double(chamber) * 2.7
            brush.shape(ovalPoints(x: x, y: 1.6, halfWidth: 1.15, halfHeight: 0.58), isSmooth: true, .flat(Ink(0x0A0B12)))
            guard isLoaded else { continue }
            brush.shape(ovalPoints(x: x, y: 1.6, halfWidth: 0.95, halfHeight: 0.48), isSmooth: true, .round(brush.tone.fire))
            brush.shape(ovalPoints(x: x, y: 1.6, halfWidth: 0.36, halfHeight: 0.18), isSmooth: true, .flat(Ink(0x8A5A12)))
        }
    }

    private func paintKeys(with brush: inout Brush) {
        PanelArt.strip(from: rows - 1.8, to: rows, with: &brush)
        let hero = quest.hero
        let keys: [(key: String, name: String, isReady: Bool)] = [
            ("WASD", "move", true), ("CLICK/J", "shoot", hero.rounds > 0), ("R", "reload", hero.rounds < Hero.chambers), ("SPACE", "sword", true),
            ("F", "fireball", hero.focus >= Hero.cost(of: .fireball)), ("E", "lightning", hero.focus >= Hero.cost(of: .lightning)),
            ("SHIFT", "dash", quest.clock - hero.dashedAt >= 0.9), ("H", "go home", true),
        ]
        var left = 2.5
        for (key, name, isReady) in keys {
            brush.write("[\(key)]", left: left, y: rows - 0.85, brush.tone.gray(isReady ? 1 : 0.35))
            brush.write(name, left: left + Double(key.count) + 3, y: rows - 0.85, brush.tone.gray(isReady ? 0.6 : 0.3))
            left += Double(key.count + name.count) + 6
        }
    }

    private func paintBossBar(with brush: inout Brush) {
        guard let boss = quest.foes.first(where: \.enemy.isBoss) else { return }
        let width = 64.0, left = (columns - width) / 2
        GaugeArt(name: "", value: boss.health, full: boss.maxHealth, color: GaugeArt.health, width: width, isBig: true, clock: quest.clock, showsNumbers: false).paint(with: &brush, left: left - 1.2, y: rows - 3.4)
        if boss.shield.isUp {
            GaugeArt(name: "", value: boss.shield.left, full: boss.shield.full, color: Ink(0x7CC4FF), width: width, isBig: false, clock: quest.clock, showsNumbers: false).paint(with: &brush, left: left - 1.2, y: rows - 5.2)
        }
    }

    private func paintAnnouncement(with brush: inout Brush) {
        let age = quest.clock - quest.stageBeganAt
        let tone = brush.tone
        switch quest.stage {
        case .fighting:
            guard age < 1.8 else { return }
            if quest.wave == quest.place.waves.count - 1, quest.foes.contains(where: \.enemy.isBoss) {
                announce("Boss", bossHint, tone.danger, age, with: &brush)
            } else if quest.foes.contains(where: \.enemy.isHacker) {
                announce("Wave \(quest.wave + 1)", gunfightHint, tone.gray(1), age, with: &brush)
            } else if quest.wave == 0 {
                announce("Level \(quest.place.number)", "Clear 3 waves to open the way.", tone.gray(1), age, with: &brush)
            } else {
                announce("Wave \(quest.wave + 1)", "Here they come.", tone.gray(1), age, with: &brush)
            }
        case .cleared:
            if age < 2.5 { announce("All clear", "Walk right to go on, or press H to go home.", tone.fire, age, with: &brush) }
            let slide = (quest.clock * 5).truncatingRemainder(dividingBy: 3)
            for row in 0..<7 {
                brush.write(">>>", x: columns - 9 + slide - abs(Double(row) - 3), y: rows / 2 - 3 + Double(row), tone.fire)
            }
        case .fainted:
            announce("You fainted", "Your friends carry you home with half of the gold.", tone.danger, age, with: &brush)
        }
    }

    private var bossHint: String {
        quest.difficulty.bossesRush ? "Stay out of the red lane." : "The last one here."
    }

    private var gunfightHint: String {
        quest.foes.contains { $0.shield.isUp } ? "Break the blue shields first. The sword does it twice as fast." : "They hide and shoot. So can you."
    }

    private func announce(_ title: String, _ line: String, _ color: Ink, _ age: Double, with brush: inout Brush) {
        PanelArt(clock: quest.clock).title(title, line, y: 7.4, color, age: age, with: &brush)
    }
}
