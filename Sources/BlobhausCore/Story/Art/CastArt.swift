import Foundation

/// An old lamplighter who is also a candle, and gets shorter all the time.
struct WickArt {
    static let color = Ink(0xFFD79A)

    let position: Position
    /// 1 is a new candle.
    let height: Double
    let clock: Double
    var facesLeft = false
    var isWalking = false
    /// From 0, the usual flame, to 1, everything that is left at once.
    var blaze = 0.0

    private var tall: Double { 3.4 + 11 * height }

    func paint(with brush: inout Brush) {
        let hop = isWalking ? abs(sin(clock * 9)) * 1.4 : 0
        brush.shadow(x: position.x, y: position.y, up: hop, halfWidth: 4.6)
        brush.aura(x: position.x, y: position.y, up: hop + tall * 0.6, radius: 13, Self.color)
        paintLight(with: &brush, up: hop + tall)
        brush.figure(at: position, up: hop) { figure in
            figure.drawAsOutline(Self.color)
            let sway = sin(clock * 1.7) * 0.02
            figure.bend = { $0 * sway }
            paintBody(on: &figure)
            paintFace(on: &figure)
            figure.bar([(0, tall - 0.1), (0.15, tall + 1.3)], width: 0.35, Ink(0x3A2A24), weight: 0.15)
        }
        brush.with(colorfulness: Calm.lamplight) { FlameArt(clock: clock, size: 0.55 + 0.04 * sin(clock * 6) + blaze * 1.4).paint(with: &$0, x: position.x + sin(clock * 1.7) * 0.2, y: position.y - (hop + tall + 0.9) / 2) }
    }

    private func paintLight(with brush: inout Brush, up: Double) {
        let flicker = 1 + 0.06 * sin(clock * 11) + 0.04 * sin(clock * 17.3)
        brush.with(colorfulness: Calm.lamplight) { $0.glow(x: position.x, y: position.y, up: up + 2, radius: 24 + blaze * 8, $0.tone.ember, (0.5 + 0.5 * blaze) * flicker) }
    }

    /// Wax that has run down and set. The shorter the candle, the wider the foot.
    private func paintBody(on figure: inout Figure) {
        let wax = Ink(0xE9DCC4), half = 3.5, foot = 4.4 + (1 - height) * 1.6
        figure.shape([(-foot, 0.5), (-foot * 0.86, 1.5), (-half, 2.1), (half, 2.1), (foot * 0.86, 1.5), (foot, 0.5), (foot * 0.7, -0.2), (-foot * 0.7, -0.2)], isSmooth: true, .solid(wax.shaded(0.2)))
        figure.shape([
            (-half, 0.8), (-half, tall - 0.8), (-half * 0.8, tall - 0.1), (-1, tall - 0.5), (0.6, tall - 0.3), (half * 0.85, tall + 0.3), (half, tall - 0.6), (half, 0.8),
        ], .across([.init(wax.lit(0.2)), .init(wax, at: 0.35), .init(wax.shaded(0.5), at: 1)]))
        for (x, length, width) in [(-2.7, 0.42, 1.1), (0.9, 0.26, 0.9), (2.7, 0.56, 1.0)] {
            let end = max(1.4, tall - tall * length)
            figure.line([(x, tall - 0.5), (x, end)], width: width, wax.lit(0.12))
            figure.oval(x, end, width * 0.62, width * 0.72, .round(wax.lit(0.2)), weight: 0)
        }
    }

    private func paintFace(on figure: inout Figure) {
        let look = facesLeft ? -0.9 : 0.9, up = max(2.2, tall - 3.6), isBlinking = (clock + 1).truncatingRemainder(dividingBy: 4.6) < 0.14
        let dark = Ink(0x1A1210)
        for side in [-1.25, 1.25] {
            let x = look + side
            if isBlinking {
                figure.line([(x - 0.6, up), (x, up - 0.3), (x + 0.6, up)], isSmooth: true, width: 0.4, dark)
            } else {
                figure.oval(x, up, 0.62, 1, .flat(dark), weight: 0)
                figure.oval(x - 0.15, up + 0.4, 0.22, 0.28, .flat(.white), weight: 0)
            }
            // Heavy old brows.
            figure.line([(x - 0.8, up + 1.5 - (side < 0 ? 0.25 : 0)), (x + 0.8, up + 1.5 - (side > 0 ? 0.25 : 0))], width: 0.45, dark, opacity: 0.7)
        }
    }
}

/// A moth who makes maps and keeps away from lanterns.
struct SorrelArt {
    static let color = Ink(0xC4CCFF)

    let position: Position
    let clock: Double
    var facesLeft = false
    var isFlying = false

    func paint(with brush: inout Brush) {
        let up = isFlying ? 7 + sin(clock * 2.3) * 1.6 : 0.2
        brush.shadow(x: position.x, y: position.y, up: up, halfWidth: 5)
        brush.aura(x: position.x, y: position.y, up: up + 6, radius: 14, Self.color)
        brush.figure(at: position, up: up) { figure in
            figure.drawAsOutline(Self.color)
            for side in [-1.0, 1] { paintWing(side, on: &figure) }
        }
        brush.figure(at: position, up: up) { figure in
            figure.drawAsOutline(Self.color)
            paintBody(on: &figure)
        }
    }

    /// Wings like folded maps, with the lines of hills on them.
    private func paintWing(_ side: Double, on figure: inout Figure) {
        let beat = isFlying ? sin(clock * 16) * 0.35 : sin(clock * 1.3) * 0.06, open = isFlying ? 1.0 : 0.72
        let paper = Ink(0xCFCBE0)
        func at(_ out: Double, _ up: Double) -> (Double, Double) { (side * out * open * (1 - abs(beat) * 0.4), up + out * beat) }
        figure.shape([at(1.4, 3.6), at(6, 1.2), at(8, 2.6), at(6.6, 5)], isSmooth: false, .solid(paper.shaded(0.35)))
        figure.shape([at(1.4, 8), at(6.4, 12.2), at(10.4, 11.4), at(9, 6.6), at(4.4, 4.4)], .solid(paper))
        for ring in 0..<3 {
            let size = 1 - Double(ring) * 0.3
            figure.line((0..<9).map { step in
                let angle = Double(step) / 9 * 2 * .pi
                return at(6.7 + cos(angle) * 2.6 * size + sin(angle * 2) * 0.3, 8.7 + sin(angle) * 1.9 * size)
            }, isSmooth: true, isClosed: true, width: 0.2, Ink(0x2A2A3C), opacity: 0.7)
        }
        // The way, and where it ends.
        figure.line([at(3.2, 6.4), at(5, 7.4), at(6.4, 8.4)], width: 0.25, Self.color, opacity: 0.9)
        figure.write("x", at(6.9, 8.8).0, at(6.9, 8.8).1, size: 0.9, Self.color)
    }

    private func paintBody(on figure: inout Figure) {
        let fur = Ink(0x8E8AA8), look = facesLeft ? -0.8 : 0.8
        for side in [-1.0, 1] {
            let sway = sin(clock * 2.1 + side) * 0.3
            let tip = (side * 4.4 + sway, 14.6)
            figure.line([(side * 1, 10), (side * 2.2, 12.8), tip], isSmooth: true, width: 0.35, Self.color, opacity: 0.9)
            for share in [0.45, 0.65, 0.85] {
                let x: Double = side * (1 + 3 * share), up: Double = 10 + 4 * share
                figure.line([(x, up + 0.4), (x + side * 1.1, up)], width: 0.22, Self.color, opacity: 0.8)
            }
        }
        figure.oval(0, 3.6, 2.5, 3.7, .round(fur))
        // A collar of fur.
        figure.shape((0..<14).map { step in
            let angle = Double(step) / 14 * 2 * .pi, reach = step % 2 == 0 ? 3.7 : 2.9
            return (cos(angle) * reach, 6.6 + sin(angle) * reach * 0.42)
        }, .solid(Ink(0xD8D4EA)), weight: 0.3)
        figure.oval(0, 8.6, 3, 2.7, .round(fur.lit(0.12)))
        let isBlinking = clock.truncatingRemainder(dividingBy: 3.3) < 0.13
        for side in [-1.0, 1] {
            let x = look + side * 1.25
            if isBlinking { figure.line([(x - 0.7, 8.6), (x + 0.7, 8.6)], width: 0.4, Ink(0x101018)) } else {
                figure.oval(x, 8.7, 0.95, 1.2, .flat(Ink(0x0C0C14)), weight: 0)
                figure.oval(x - 0.28, 9.2, 0.3, 0.38, .flat(.white), weight: 0)
            }
        }
        // A bag full of rolled-up maps.
        figure.line([(-2, 6.2), (2.6, 2.6)], width: 0.4, Ink(0x6A5A48))
        for roll in 0..<3 { figure.bar([(2.4 + Double(roll) * 0.8, 2.6), (2.9 + Double(roll) * 1, 6 - Double(roll) * 0.5)], isSmooth: false, width: 0.7, Ink(0xE8E2D0), weight: 0.2) }
        figure.box(1.4, 0.4, 5, 3, corner: 0.4, .solid(Ink(0x7A6650)), weight: 0.35)
    }
}

/// The lantern from the road.
struct LanternArt {
    static let color = Ink(0xE8C27A)

    let position: Position
    let clock: Double
    /// From 0, out, to 1. A flame the size of a seed.
    var flame = 1.0
    var size = 1.0
    var up = 0.0

    func paint(with brush: inout Brush) {
        brush.shadow(x: position.x, y: position.y, up: up, halfWidth: 3 * size)
        if flame > 0 {
            let flicker = 1 + 0.07 * sin(clock * 9.7) + 0.05 * sin(clock * 15.1)
            brush.with(colorfulness: Calm.lamplight) { $0.glow(x: position.x, y: position.y, up: up + 4 * size, radius: 17 * size, $0.tone.ember, 0.6 * flame * flicker) }
        }
        brush.figure(at: position, up: up, scale: size) { figure in
            figure.drawAsOutline(Self.color)
            let brass = Ink(0xB08A4A)
            figure.line([(-1.9, 7), (-1.5, 9.2), (0, 10), (1.5, 9.2), (1.9, 7)], isSmooth: true, width: 0.4, Self.color)
            figure.box(-2.1, 1, 2.1, 6.4, .flat(Ink(0x2A3040), 0.55), weight: 0.35)
            figure.line([(-1.2, 5.6), (-1.2, 2.4)], width: 0.3, .white, opacity: 0.3)
            figure.box(-2.7, 0, 2.7, 1.1, corner: 0.3, .solid(brass), weight: 0.35)
            figure.shape([(-2.6, 6.2), (2.6, 6.2), (1.4, 7.7), (-1.4, 7.7)], .solid(brass), weight: 0.35)
        }
        if flame > 0 { brush.with(colorfulness: Calm.lamplight) { FlameArt(clock: clock, size: 0.3 * size * (0.4 + 0.6 * flame)).paint(with: &$0, x: position.x, y: position.y - (up + 1.3 * size) / 2) } }
    }
}

extension Cinematic.Actor {
    /// Where it is some seconds into the shot.
    func position(at age: Double) -> Position {
        guard let to else { return from }
        // Starts and stops softly.
        let share = min(1, max(0, age / seconds)), soft = share * share * (3 - 2 * share)
        return Position(x: from.x + (to.x - from.x) * soft, y: from.y + (to.y - from.y) * soft)
    }

    func velocity(at age: Double) -> Velocity {
        guard let to, age < seconds else { return .still }
        let share = max(0, age / seconds), pace = 6 * share * (1 - share) * (to.x - from.x) / seconds
        return Velocity(Heading(pace, 0), speed: abs(pace))
    }

    func paint(heroClass: HeroClass?, blaze: Double, age: Double, clock: Double, with brush: inout Brush) {
        let position = position(at: age), velocity = velocity(at: age), isMoving = velocity.speed > 1.5
        switch role {
        case .mochi:
            var art = HeroArt(heroClass: heroClass, position: position, velocity: Velocity(x: velocity.x * 2.2, y: 0), clock: clock)
            art.turn = Heading(facesLeft ? -0.8 : 0.8, 0.45)
            art.paint(with: &brush)
        case .wick(let height): WickArt(position: position, height: height, clock: clock, facesLeft: facesLeft, isWalking: isMoving, blaze: blaze).paint(with: &brush)
        case .sorrel: SorrelArt(position: position, clock: clock, facesLeft: facesLeft, isFlying: isMoving).paint(with: &brush)
        case .foe(let id):
            var art = EnemyArt(enemy: .named(id), clock: clock)
            art.growth = 1.25
            art.paint(with: &brush, at: position)
        case .lantern(let isLit): LanternArt(position: position, clock: clock, flame: isLit ? 0.7 : 0, up: isMoving ? 2.5 + sin(clock * 6) * 0.4 : 0).paint(with: &brush)
        }
    }
}

extension Velocity {
    init(x: Double, y: Double) { self.init(Heading(x, y), speed: (x * x + y * y).squareRoot()) }
}
