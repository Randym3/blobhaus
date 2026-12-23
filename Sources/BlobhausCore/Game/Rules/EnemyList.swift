/// The enemy list in words, for the app and for ENEMIES.md.
public enum EnemyList {
    public static var markdown: String {
        var lines = [
            "# Blobhaus enemies", "",
            "\(Enemy.all.count) enemies in \(Place.allCases.count) places. Each place has its own hacker and ends with a boss.",
            "The numbers are for easy. On hard, enemies are quicker and hit harder, bosses charge, and some enemies carry a shield you have to break first.",
            "Written by `swift run blobhaus-frames enemies` from `Bestiary.swift`, so change them there.",
        ]
        for place in Place.allCases {
            lines += ["", "## \(place.name)", "", "| Enemy | Health | Shield on hard | Damage | Speed | Gold | What it is | How to beat it |", "| --- | --- | --- | --- | --- | --- | --- | --- |"]
            for enemy in Enemy.all where enemy.place == place {
                let name = enemy.isBoss ? "**\(enemy.name)** (boss)" : (enemy.isHacker ? "\(enemy.name) (hacker)" : enemy.name)
                lines.append("| \(name) | \(Int(enemy.health)) | \(enemy.shield > 0 ? "\(Int(enemy.shield))" : "") | \(Int(enemy.damage)) | \(Int(enemy.speed)) | \(enemy.goldText) | \(enemy.story) | \(enemy.advice) |")
            }
        }
        return lines.joined(separator: "\n")
    }
}

extension Enemy {
    public var goldText: String { "\(gold.lowerBound) to \(gold.upperBound)" }
}
