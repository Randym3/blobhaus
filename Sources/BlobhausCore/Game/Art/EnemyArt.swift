import Foundation

/// Draws an enemy: lit from above, bobbing out of step with the others, and white for a moment when hit.
struct EnemyArt {
    let enemy: Enemy
    var growth = 1.0
    var isHit = false
    var isFaint = false
    /// A Flaky Test turns green while it passes.
    var isPassing = false
    /// From 0, still under the ground, to 1, fully out.
    var arrival = 1.0
    let clock: Double

    private static let dark = Ink(0x171022)
    private static let paper = Ink(0xFFFBF0)

    private var look: EnemyLook { enemy.look }
    private var color: Ink { isPassing ? Ink(0x4CD07D) : look.color }

    func paint(on canvas: inout AsciiCanvas, at feet: Cell) {
        if enemy.id == .memoryLeak {
            paintPuddle(on: &canvas, at: feet)
        } else {
            paintDrawing(on: &canvas, at: feet)
        }
    }

    private func paintDrawing(on canvas: inout AsciiCanvas, at feet: Cell) {
        let art = isPassing ? look.art.replacingOccurrences(of: "[X]", with: "[v]") : look.art
        let lines = art.split(separator: "\n", omittingEmptySubsequences: false).map(Array.init)
        let letters = look.paint.split(separator: "\n", omittingEmptySubsequences: false).map(Array.init)
        let width = lines.map(\.count).max() ?? 0
        let visible = Int((Double(lines.count) * arrival).rounded(.up))
        canvas.darken(to: 0.6, columns: (feet.column - width / 2 + 1)...(feet.column + width / 2 - 1), row: feet.row)
        for (down, line) in lines.prefix(visible).enumerated() {
            guard let first = line.firstIndex(where: { $0 != " " }), let last = line.lastIndex(where: { $0 != " " }) else { continue }
            let light = lines.count > 1 ? Double(down) / Double(lines.count - 1) : 0
            for across in first...last {
                let letter = letters.indices.contains(down) && letters[down].indices.contains(across) ? letters[down][across] : "b"
                // A gap between legs or horns shows what is behind it.
                guard line[across] != " " || letter != " " else { continue }
                let paint = finished(paint(for: letter, light: light))
                canvas.put(
                    line[across], paint.ink, on: paint.fill,
                    column: feet.column - width / 2 + across, row: feet.row - visible + 1 + down - bob
                )
            }
        }
    }

    /// A blob of water with worried eyes that swells the longer it lives.
    private func paintPuddle(on canvas: inout AsciiCanvas, at feet: Cell) {
        let wobble = sin(clock * 5) * 0.4
        let height = max(2, Int((5 * growth * arrival).rounded()))
        let halfWidth = 6 * growth + wobble
        Ball(color: isHit ? .white : color, halfWidth: halfWidth, height: height).paint(on: &canvas, column: feet.column, bottomRow: feet.row)
        for side in [-2, 2] {
            canvas.put("o", .white, on: Self.dark, column: feet.column + side, row: feet.row - height / 2)
        }
        let drip = Int(clock * 4) % 3
        canvas.put(".", look.accent, column: feet.column - Int(halfWidth) - 1 - drip, row: feet.row)
        canvas.put(".", look.accent, column: feet.column + Int(halfWidth) + 1 + drip, row: feet.row)
    }

    private var bob: Int { arrival >= 1 && Int(clock * 4 + Double(enemy.name.count)) % 2 == 0 && !enemy.isBoss ? 1 : 0 }

    /// `light` runs from 0 at the top to 1 at the feet.
    private func paint(for letter: Character, light: Double) -> Drawing.Paint {
        let body = color.mixed(with: .white, 0.12 * (1 - light)).mixed(with: Ink(0x24124A), 0.5 * light)
        let ink = color.mixed(with: Self.dark, 0.72)
        let accent = look.accent.mixed(with: Ink(0x24124A), 0.35 * light)
        let paper = Self.paper.mixed(with: Ink(0x8A7FB0), 0.35 * light)
        switch letter {
        case "e": return .init(ink: .white, fill: Self.dark)
        case "a": return .init(ink: look.accent, fill: body.mixed(with: Self.dark, 0.45))
        case "A": return .init(ink: Self.dark, fill: accent)
        case "k": return .init(ink: color, fill: body.mixed(with: Self.dark, 0.5))
        case "w": return .init(ink: Ink(0x39406B), fill: paper)
        case "r": return .init(ink: Ink(0xE0283F), fill: paper)
        case "t": return .init(ink: .white, fill: Ink(0x5A1230))
        case "x": return .init(ink: color)
        case "z": return .init(ink: look.accent)
        default: return .init(ink: ink, fill: body)
        }
    }

    private func finished(_ paint: Drawing.Paint) -> Drawing.Paint {
        if isHit { return .init(ink: Self.dark, fill: paint.fill.map { $0.mixed(with: .white, 0.85) }) }
        if isFaint { return .init(ink: color.mixed(with: Self.dark, 0.35)) }
        return paint
    }
}

extension EnemyArt {
    /// One enemy on its own, for the enemy list.
    static func portrait(of enemy: Enemy, clock: Double = 0) -> AsciiCanvas {
        let isBoss = enemy.isBoss
        let colors = PlaceColors.of(enemy.place, .night)
        var canvas = AsciiCanvas(columns: isBoss ? 38 : 20, rows: isBoss ? 14 : 9, background: colors.ground)
        canvas.shine(enemy.color, strength: 0.35, column: canvas.columns / 2, row: canvas.rows / 2, radius: Double(canvas.columns) * 0.6)
        EnemyArt(enemy: enemy, clock: clock).paint(on: &canvas, at: Cell(column: canvas.columns / 2, row: canvas.rows - 2))
        return canvas
    }
}

extension Enemy {
    public func portrait() -> AsciiCanvas { EnemyArt.portrait(of: self) }
}
