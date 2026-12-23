import Foundation

/// The bars at the top, the keys at the bottom, and the announcements in between.
struct QuestDisplay {
    let quest: Quest
    let palette: Palette

    private static let strip = Ink(0x0F0C1C)
    private static let text = Ink(0xEEF0FF)
    private static let quiet = Ink(0x9AA3D0)
    private static let gold = Ink(0xFFD23F)

    func paint(notice: String?, on canvas: inout AsciiCanvas) {
        paintStatus(on: &canvas)
        paintKeys(on: &canvas)
        paintBossBar(on: &canvas)
        paintAnnouncement(on: &canvas)
        if let notice { center("  \(notice)  ", palette.label, on: palette.alarm, row: 2, canvas: &canvas) }
    }

    private func paintStatus(on canvas: inout AsciiCanvas) {
        canvas.write(String(repeating: " ", count: canvas.columns), Self.strip, on: Self.strip, column: 0, row: 0)
        let hero = quest.hero
        bar("HEALTH", hero.health, of: hero.gear.health, Ink(0xFF5468), column: 2, canvas: &canvas)
        bar("FOCUS", hero.focus, of: hero.gear.focus, Ink(0x5CBEFF), column: 38, canvas: &canvas)
        canvas.write("($) \(quest.haul.gold)", Self.gold, on: Self.strip, column: 74, row: 0)
        let isLastWave = quest.wave == quest.place.waves.count - 1
        let wave = isLastWave ? "BOSS" : "wave \(quest.wave + 1) of \(quest.place.waves.count)"
        let title = "\(quest.place.name)  \(wave)" + (quest.round > 1 ? "  round \(quest.round)" : "")
        canvas.write(title, Self.text, on: Self.strip, column: canvas.columns - title.count - 2, row: 0)
    }

    private func bar(_ name: String, _ value: Double, of full: Double, _ color: Ink, column: Int, canvas: inout AsciiCanvas) {
        let width = 20
        canvas.write(name, Self.quiet, on: Self.strip, column: column, row: 0)
        let number = Array("\(Int(value.rounded(.up)))/\(Int(full))")
        for step in 0..<width {
            let isFull = Double(step) < value / full * Double(width)
            let digit = step - (width - number.count) / 2
            canvas.put(
                number.indices.contains(digit) ? number[digit] : " ", isFull ? Self.strip : Self.text,
                on: isFull ? color : color.dimmed(to: 0.25), column: column + name.count + 1 + step, row: 0
            )
        }
    }

    private func paintKeys(on canvas: inout AsciiCanvas) {
        let row = canvas.rows - 1
        canvas.write(String(repeating: " ", count: canvas.columns), Self.strip, on: Self.strip, column: 0, row: row)
        let focus = quest.hero.focus
        let keys: [(key: String, name: String, isReady: Bool)] = [
            ("WASD", "move", true), ("SPACE", "sword", true),
            ("F", "fireball", focus >= Hero.cost(of: .fireball)), ("E", "lightning", focus >= Hero.cost(of: .lightning)),
            ("SHIFT", "dash", quest.clock - quest.hero.dashedAt >= 0.9), ("H", "go home, keep the gold", true),
        ]
        var column = 2
        for (key, name, isReady) in keys {
            canvas.write(" \(key) ", Self.strip, on: isReady ? Self.gold : Self.quiet.dimmed(to: 0.6), column: column, row: row)
            canvas.write(name, isReady ? Self.text : Self.quiet.dimmed(to: 0.7), on: Self.strip, column: column + key.count + 3, row: row)
            column += key.count + name.count + 7
        }
    }

    private func paintBossBar(on canvas: inout AsciiCanvas) {
        guard let boss = quest.foes.first(where: \.enemy.isBoss) else { return }
        let width = 60, left = (canvas.columns - width) / 2, row = canvas.rows - 3
        let name = Array(boss.enemy.name.uppercased())
        for step in 0..<width {
            let isFull = Double(step) < boss.health / boss.maxHealth * Double(width)
            let letter = step - (width - name.count) / 2
            canvas.put(
                name.indices.contains(letter) ? name[letter] : " ", Self.text,
                on: isFull ? Ink(0xC2243F) : Ink(0x3A1226), column: left + step, row: row
            )
        }
    }

    private func paintAnnouncement(on canvas: inout AsciiCanvas) {
        let age = quest.clock - quest.stageBeganAt
        switch quest.stage {
        case .fighting:
            guard age < 1.8 else { return }
            if quest.wave == quest.place.waves.count - 1, let boss = quest.foes.first(where: \.enemy.isBoss)?.enemy {
                announce(boss.name.uppercased(), boss.story, Ink(0xFF6B7A), canvas: &canvas)
            } else if quest.wave == 0 {
                announce(quest.place.name.uppercased(), "Clear 3 waves to open the way.", Self.gold, canvas: &canvas)
            } else {
                announce("WAVE \(quest.wave + 1)", "Here they come.", Self.gold, canvas: &canvas)
            }
        case .cleared:
            if age < 2.5 { announce("ALL CLEAR", "Walk right to go on, or press H to go home.", Ink(0x7CF5B0), canvas: &canvas) }
            let step = Int(quest.clock * 6) % 4
            for (index, row) in (24...30).enumerated() {
                canvas.write(">>", Self.strip, on: Self.gold, column: canvas.columns - 12 + step + 3 - abs(index - 3), row: row)
            }
        case .fainted:
            announce("YOU FAINTED", "Your friends carry you home with half of the gold.", Ink(0xFF6B7A), canvas: &canvas)
        }
    }

    private func announce(_ title: String, _ line: String, _ color: Ink, canvas: inout AsciiCanvas) {
        let wide = title.map(String.init).joined(separator: " ")
        let width = max(wide.count, line.count) + 8
        for row in 5...9 { center(String(repeating: " ", count: width), color, on: Self.strip, row: row, canvas: &canvas) }
        center(wide, color, on: Self.strip, row: 6, canvas: &canvas)
        center(line, Self.text, on: Self.strip, row: 8, canvas: &canvas)
    }

    private func center(_ text: String, _ color: Ink, on fill: Ink, row: Int, canvas: inout AsciiCanvas) {
        canvas.write(text, color, on: fill, column: (canvas.columns - text.count) / 2, row: row)
    }
}
