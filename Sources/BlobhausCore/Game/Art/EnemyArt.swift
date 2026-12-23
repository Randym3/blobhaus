import Foundation

/// Draws an enemy from its ASCII art, but soft: every line of it sways, leans, and catches up on its own.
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

    func paint(with brush: inout Brush, at feet: Position) {
        if enemy.id == .memoryLeak {
            paintPuddle(with: &brush, at: feet)
        } else {
            paintDrawing(with: &brush, at: feet)
        }
    }

    // MARK: Drawings

    private func paintDrawing(with brush: inout Brush, at feet: Position) {
        let art = isPassing ? enemy.look.art.replacingOccurrences(of: "[X]", with: "[v]") : enemy.look.art
        let lines = art.split(separator: "\n", omittingEmptySubsequences: false).map { Array($0.utf8) }
        let letters = enemy.look.paint.split(separator: "\n", omittingEmptySubsequences: false).map { Array($0.utf8) }
        let width = Double(lines.map(\.count).max() ?? 0) - 1
        let scale = growth
        let squash = 1 + 0.07 * sin(clock * 7)
        let up = enemy.isBoss ? 0 : abs(sin(clock * 5)) * 1.6

        /// The middle of one character.
        func spot(across: Double, down: Double) -> Position {
            let height = (Double(lines.count - 1) - down) * scale * squash * arrival
            let sway = velocity.x * 0.014 * height + sin(clock * 3.2 - height * 0.7) * 0.09 * height
            return Position(x: feet.x + (across - width / 2) * scale / squash + sway, y: feet.y - height - up / 2)
        }

        brush.fill(outline(of: lines, letters, spot))
        brush.letters { strokes in
            for (down, line) in lines.enumerated() {
                guard let first = line.firstIndex(where: { $0 != Brush.space }), let last = line.lastIndex(where: { $0 != Brush.space }) else { continue }
                for across in first...last {
                    let letter = letters[down].indices.contains(across) ? letters[down][across] : UInt8(ascii: "b")
                    let isLeg = letter == UInt8(ascii: "x")
                    let place = spot(across: Double(across) + (isLeg ? sin(clock * 12 + Double(across) * 2) * 0.35 : 0), down: Double(down))
                    if line[across] != Brush.space {
                        strokes.put(line[across], x: place.x, y: place.y, size: scale, color(of: letter, strokes.tone))
                    } else if letter != Brush.space {
                        paintFlesh(with: &strokes, at: place, scale: scale, seed: across * 7 + down * 3)
                    }
                }
            }
        }
    }

    /// Small letters fill the body between the lines, as they do on a ball.
    private func paintFlesh(with strokes: inout Brush.Strokes, at place: Position, scale: Double, seed: Int) {
        let word = Self.words[enemy.place.rawValue.count % Self.words.count]
        let shade = isHit ? 1 : (isFaint ? 0.08 : 0.26)
        for part in 0..<2 {
            strokes.put(
                word[(seed + part) % word.count], x: place.x, y: place.y + (Double(part) - 0.5) * 0.48 * scale,
                size: 0.62 * scale, strokes.gray(shade)
            )
        }
    }

    private static let words = ["null", "NaN0", "0xFF", "void"].map { Array($0.utf8) }

    private func outline(of lines: [[UInt8]], _ letters: [[UInt8]], _ spot: (Double, Double) -> Position) -> [Position] {
        var left: [Position] = [], right: [Position] = []
        for (down, line) in lines.enumerated() {
            // Legs, horns, and arms are thin, so the ground shows between them.
            let body = line.indices.filter { across in
                let letter = letters[down].indices.contains(across) ? letters[down][across] : UInt8(ascii: "b")
                return letter != UInt8(ascii: "x") && letter != UInt8(ascii: "z") && letter != Brush.space
            }
            guard let first = body.first, let last = body.last else { continue }
            left.append(spot(Double(first), Double(down)))
            right.append(spot(Double(last), Double(down)))
        }
        return left + right.reversed()
    }

    /// Gray, apart from what makes this one itself.
    private func color(of letter: UInt8, _ tone: Tone) -> Ink {
        if isHit { return tone.gray(1) }
        if isFaint { return tone.gray(0.2) }
        if isPassing { return tone.hacker }
        switch letter {
        case UInt8(ascii: "e"), UInt8(ascii: "r"), UInt8(ascii: "t"): return tone.tint(enemy.color)
        case UInt8(ascii: "a"), UInt8(ascii: "A"), UInt8(ascii: "z"): return tone.tint(enemy.color, 0.75)
        case UInt8(ascii: "x"): return tone.gray(0.55)
        default: return tone.gray(0.85)
        }
    }

    // MARK: Memory Leak

    /// A drop of water with worried eyes that swells the longer it lives.
    private func paintPuddle(with brush: inout Brush, at feet: Position) {
        var ball = BallArt(word: Array("leak".utf8))
        ball.radius = 5 * growth
        ball.stretch = max(0.2, (0.8 + 0.08 * sin(clock * 5)) * arrival)
        ball.lean = velocity.x * 0.1
        ball.turn = clock * 0.5
        ball.color = isHit ? brush.tone.gray(1) : nil
        ball.paint(with: &brush, at: feet, up: 0)
        brush.letters { strokes in
            for side in [-1.8, 1.8] {
                strokes.put(UInt8(ascii: "O"), x: feet.x + side + ball.lean / 2, y: feet.y, up: ball.halfHeight * 1.2, size: 1.3, strokes.tone.tint(enemy.color))
            }
            for drip in 0..<6 {
                let age = (clock * 1.3 + Double(drip) / 6).truncatingRemainder(dividingBy: 1)
                let side = drip % 2 == 0 ? -1.0 : 1
                strokes.put(UInt8(ascii: "."), x: feet.x + side * (ball.halfWidth + age * 4), y: feet.y, up: 2 * (1 - age), strokes.tone.tint(enemy.color, 1 - age))
            }
        }
    }
}

extension GunslingerArt.Look {
    static func hero(_ tone: Tone) -> Self { .init(word: "mochi", shades: 0.24...1, trim: tone.fire, eye: tone.gray(1), isEvil: false, hasHat: false) }

    /// Darker than you, and their eyes give them away.
    static func hacker(_ id: Enemy.ID, _ tone: Tone) -> Self {
        switch id {
        case .blackHat: return .init(word: "root", shades: 0.06...0.5, trim: tone.hacker, eye: tone.hacker, isEvil: true, hasHat: true)
        case .ransomer: return .init(word: "$$$pay", shades: 0.08...0.6, trim: tone.danger, eye: tone.fire, isEvil: true, hasHat: false)
        case .zeroDay: return .init(word: "01101", shades: 0.06...0.7, trim: tone.danger, eye: tone.danger, isEvil: true, hasHat: false)
        default: return .init(word: "sudo", shades: 0.08...0.55, trim: tone.hacker, eye: tone.hacker, isEvil: true, hasHat: false)
        }
    }
}

extension Enemy {
    /// This enemy on its own, for the enemy list.
    public func portrait() -> Picture {
        let tone = Tone.of(.night)
        var brush = Brush(columns: isBoss ? 38 : 22, rows: isBoss ? 14 : 10, tone: tone)
        let feet = Position(x: brush.picture.columns / 2, y: brush.picture.rows - 1.5)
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
