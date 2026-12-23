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
        if let notice { paintLine(notice, y: 3, brush.tone.fire, with: &brush) }
    }

    private func paintStatus(with brush: inout Brush) {
        let tone = brush.tone, hero = quest.hero
        fillRow(from: 0, to: 1.7, with: &brush)
        let isWeak = hero.health < hero.gear.health * 0.35
        bar("HEALTH", hero.health, of: hero.gear.health, isWeak ? tone.danger : tone.gray(1), left: 2.5, with: &brush)
        bar("FOCUS", hero.focus, of: hero.gear.focus, tone.gray(0.7), left: 36.5, with: &brush)
        paintChambers(left: 70, with: &brush)
        brush.write("$ \(quest.haul.gold)", left: 91, y: 0.8, tone.fire)
        brush.write(quest.difficulty.name.uppercased(), left: 102, y: 0.8, quest.difficulty == .hard ? tone.danger : tone.gray(0.5))
        let isLastWave = quest.wave == quest.place.waves.count - 1
        let wave = isLastWave ? "BOSS" : "wave \(quest.wave + 1) of \(quest.place.waves.count)"
        let title = "Level \(quest.place.number)  \(wave)" + (quest.round > 1 ? "  round \(quest.round)" : "")
        brush.write(title, left: columns - Double(title.count) - 2, y: 0.8, tone.gray(0.8))
    }

    private func bar(_ name: String, _ value: Double, of full: Double, _ color: Ink, left: Double, with brush: inout Brush) {
        let width = 20
        let filled = Int((value / full * Double(width)).rounded(.up))
        brush.write(name, left: left, y: 0.8, brush.tone.gray(0.5))
        let start = left + Double(name.count) + 1
        brush.write(String(repeating: "|", count: filled), left: start, y: 0.8, color)
        brush.write(String(repeating: ".", count: width - filled), left: start + Double(filled), y: 0.8, brush.tone.gray(0.35))
    }

    /// Six chambers. They fill up one by one while you reload.
    private func paintChambers(left: Double, with brush: inout Brush) {
        var loaded = quest.hero.rounds
        if let act = quest.hero.act, act.kind == .reload, !act.hasLanded {
            loaded = max(loaded, Int(act.progress(at: quest.clock) * Double(Hero.chambers)))
        }
        for chamber in 0..<Hero.chambers {
            let isLoaded = chamber < loaded
            brush.write(isLoaded ? "(o)" : "( )", left: left + Double(chamber) * 3, y: 0.8, isLoaded ? brush.tone.fire : brush.tone.gray(0.35))
        }
    }

    private func paintKeys(with brush: inout Brush) {
        fillRow(from: rows - 1.7, to: rows, with: &brush)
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
        let width = 64
        let filled = Int((boss.health / boss.maxHealth * Double(width)).rounded(.up))
        let left = (columns - Double(width)) / 2
        if boss.shield.isUp {
            let shielded = Int((boss.shield.left / boss.shield.full * Double(width)).rounded(.up))
            brush.write(String(repeating: "=", count: shielded), left: left, y: rows - 2.2, brush.tone.shield)
        }
        brush.write(String(repeating: "|", count: filled), left: left, y: rows - 3, brush.tone.danger)
        brush.write(String(repeating: ".", count: width - filled), left: left + Double(filled), y: rows - 3, brush.tone.gray(0.35))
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

    /// Slides in from wide apart to close together.
    private func announce(_ title: String, _ line: String, _ color: Ink, _ age: Double, with brush: inout Brush) {
        let letters = Array(title.uppercased())
        let gap = 3 + 3 * exp(-age * 7)
        let width = max(Double(letters.count) * 3, Double(line.count)) / 2 + 4
        brush.fill([
            Position(x: columns / 2 - width, y: 5.5), Position(x: columns / 2 + width, y: 5.5),
            Position(x: columns / 2 + width, y: 10.5), Position(x: columns / 2 - width, y: 10.5),
        ])
        for (index, letter) in letters.enumerated() where letter != " " {
            brush.write(String(letter), x: columns / 2 + (Double(index) - Double(letters.count - 1) / 2) * gap, y: 7, size: 2, color)
        }
        brush.write(line, x: columns / 2, y: 9.4, brush.tone.gray(0.75))
    }

    private func paintLine(_ text: String, y: Double, _ color: Ink, with brush: inout Brush) {
        let half = Double(text.count) / 2 + 2
        brush.fill([
            Position(x: columns / 2 - half, y: y - 0.6), Position(x: columns / 2 + half, y: y - 0.6),
            Position(x: columns / 2 + half, y: y + 0.6), Position(x: columns / 2 - half, y: y + 0.6),
        ])
        brush.write(text, x: columns / 2, y: y, color)
    }

    private func fillRow(from top: Double, to bottom: Double, with brush: inout Brush) {
        brush.fill([Position(x: 0, y: top), Position(x: columns, y: top), Position(x: columns, y: bottom), Position(x: 0, y: bottom)])
    }
}
