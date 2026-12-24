import Foundation

/// Draws an enemy, but soft: it sways, leans, and catches up with itself. The drawings are in EnemyDrawings.swift.
struct EnemyArt {
    let enemy: Enemy
    let clock: Double
    var velocity = Velocity.still
    var growth = 1.0
    var isHit = false
    var isFaint = false
    /// A Flaky Test turns green while it passes.
    var isPassing = false
    /// From 0, still under the ground, to 1, fully out.
    var arrival = 1.0
    /// Height above the ground. The shadow stays down.
    var up = 0.0

    func paint(with brush: inout Brush, at feet: Position) {
        let hop = enemy.isBoss ? 0 : abs(sin(clock * 5)) * 1.6, up = up + hop
        brush.shadow(x: feet.x, y: feet.y, up: up, halfWidth: enemy.drawingWidth / 2 * growth, strength: isFaint ? 0.25 : 1)
        // A Flaky Test only shows that it passes by its color.
        let color = isPassing ? Ink(0x4DF08A) : enemy.color
        if !isFaint { brush.aura(x: feet.x, y: feet.y, up: up + 5 * growth, radius: enemy.drawingWidth * 0.85 * growth * arrival, color) }
        brush.figure(at: feet, up: up, scale: growth) { figure in
            figure.drawAsOutline(color)
            figure.stretch = max(0.05, (1 + 0.05 * sin(clock * 7)) * arrival)
            // Tall ones lean less, or their heads would leave their feet behind.
            let lean = max(-0.24, min(0.24, velocity.x * 0.007)) * (enemy.isBoss ? 0.5 : 1)
            figure.bend = { height in lean * height + sin(clock * 3.2 - height * 0.35) * 0.03 * min(height, 10) }
            if isHit { figure.flash = .white }
            if isFaint { figure.opacity = 0.22 }
            EnemyDrawings(clock: clock, isPassing: isPassing).paint(enemy.id, enemy.color, on: &figure)
        }
    }
}

extension GunslingerArt.Look {
    static func hero(_ tone: Tone) -> Self {
        .init(word: "mochi", color: Ink(0x5B6482), rim: Ink(0xFFC36B), ink: Ink(0xF7F7FA), trim: tone.fire, eye: Ink(0xFBFBFF), isEvil: false, hasHat: false)
    }

    /// Darker than you, and their eyes give them away.
    static func hacker(_ id: Enemy.ID, _ tone: Tone) -> Self {
        let green = Ink(0x4DF08A), red = Ink(0xFF4B4B), gold = Ink(0xFFD23F)
        switch id {
        case .blackHat: return .init(word: "root", color: Ink(0x2C313C), rim: green, ink: green, trim: green, eye: green, isEvil: true, hasHat: true)
        case .ransomer: return .init(word: "$$$", color: Ink(0x47303A), rim: gold, ink: gold, trim: red, eye: gold, isEvil: true, hasHat: false)
        case .zeroDay: return .init(word: "01101", color: Ink(0x3A2430), rim: red, ink: Ink(0xFF9C9C), trim: red, eye: red, isEvil: true, hasHat: false)
        default: return .init(word: "sudo", color: Ink(0x2C3F3A), rim: green, ink: green, trim: green, eye: green, isEvil: true, hasHat: false)
        }
    }
}

extension Enemy {
    /// This enemy on its own, for the enemy list.
    public func portrait() -> Picture {
        let tone = Tone.of(.night)
        var brush = Brush(columns: isBoss ? 38 : 22, rows: isBoss ? 14 : 10, tone: tone)
        // Hackers stand further left, to leave room for the gun.
        let feet = Position(x: brush.picture.columns / 2 - (isHacker ? 2 : 0), y: brush.picture.rows - 1.5)
        brush.glow(x: feet.x, y: feet.y, up: 5, radius: isBoss ? 22 : 13, Ink(0x5A6AA8), 0.35)
        if isHacker {
            var art = GunslingerArt(
                look: .hacker(id, tone), position: feet, velocity: .still, turn: Heading(0.5, 0.8), aim: Heading(1, 0.15), clock: 1
            )
            art.raise = 1
            art.paint(with: &brush)
        } else {
            EnemyArt(enemy: self, clock: 0).paint(with: &brush, at: feet)
        }
        return brush.picture
    }
}
