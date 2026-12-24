import Foundation

/// The hero in one of its three outfits, or without any, the way the story begins.
struct HeroArt {
    enum Pose: Equatable {
        case standing
        /// From 0, relaxed, to 1, ready to strike.
        case windingUp(Double)
        /// From 0, the hit, to 1, done.
        case striking(Double)
        case casting(Double)
        case guarding
        case cheering
        case fainted
        /// On the ground, with nothing in its hands.
        case sitting
    }

    /// Nil before Mochi has picked a coat.
    let heroClass: HeroClass?
    let position: Position
    var up = 0.0
    var velocity = Velocity.still
    /// Toward the right and a little toward you.
    var turn = Heading(0.8, 0.45)
    let clock: Double
    var pose = Pose.standing
    var isHurt = false
    var size = 1.0

    static func color(of heroClass: HeroClass?) -> Ink {
        switch heroClass {
        case nil: return Persona.cast[0].color
        case .knight: return Ink(0xFFB03A)
        case .mage: return Ink(0xB79CFF)
        case .rogue: return Ink(0x3FE0C5)
        }
    }

    private var side: Double { turn.x < 0 ? -1 : 1 }
    private var pace: Double { min(1, velocity.speed / 40) }

    func paint(with brush: inout Brush) {
        let hop = pose == .fainted ? 0 : abs(sin(clock * 11)) * 2.2 * pace + (pose == .cheering ? abs(sin(clock * 6)) * 5 : 0)
        let up = up + hop * size
        let color = Self.color(of: heroClass), ball = body
        brush.shadow(x: position.x, y: position.y, up: up, halfWidth: ball.halfWidth * size)
        brush.aura(x: position.x, y: position.y, up: up + ball.halfHeight * size, radius: 12 * size, color)
        let isWalkingAway = turn.y < -0.3
        let isBlinking = pose == .fainted || clock.truncatingRemainder(dividingBy: 3.7) < 0.11
        func part(_ paint: (inout Figure) -> Void) {
            brush.figure(at: position, up: up, scale: size) { figure in
                figure.drawAsOutline(color)
                if isHurt { figure.flash = Ink(0xFF4B4B) }
                paint(&figure)
            }
        }
        part { figure in
            if !isWalkingAway, heroClass != nil { paintScarf(color, on: &figure) }
            if isWalkingAway || heroClass == .rogue { paintGear(color, isBehind: true, on: &figure) }
        }
        part { figure in
            ball.paint(on: &figure)
            if heroClass == .rogue { paintMask(on: ball, color, with: &figure) }
            ball.paintEyes(on: &figure, color: Ink(0xFBFBFF), isClosed: isBlinking || pose == .cheering)
        }
        part { figure in
            if isWalkingAway, heroClass != nil { paintScarf(color, on: &figure) } else { paintGear(color, isBehind: false, on: &figure) }
        }
    }

    private var body: BallArt {
        var ball = BallArt(word: Array("mochi".utf8))
        var stretch = 1 + sin(clock * 2.6) * 0.025 + (abs(sin(clock * 11)) - 0.5) * 0.2 * pace
        switch pose {
        case .windingUp(let share): stretch -= 0.16 * share
        case .striking(let share): stretch += 0.14 * (1 - share)
        case .guarding: stretch -= 0.12
        case .fainted: stretch = 0.6
        case .sitting: stretch -= 0.2
        case .cheering: stretch += 0.1 * sin(clock * 12)
        case .standing, .casting: break
        }
        ball.stretch = stretch
        ball.lean = velocity.x * 0.07
        ball.turn = turn.angle
        ball.color = Ink(0x5B6482)
        ball.rim = Self.color(of: heroClass).lit(0.15)
        return ball
    }

    // MARK: Clothes

    /// Blows behind the back, longer when running. A knot at the neck holds it.
    private func paintScarf(_ color: Ink, on figure: inout Figure) {
        let knots = (0..<10).map { knot -> (x: Double, up: Double, half: Double) in
            let along = Double(knot) * 1.3
            let wave = sin(clock * 5 - along * 0.55) * along * 0.13
            return (-side * (4.4 + along * (0.75 + 0.25 * pace)), 5.6 + wave - along * 0.22 * (1 - pace), 1.15 - Double(knot) * 0.045)
        }
        func ribbon(_ top: Double, _ bottom: Double) -> [(Double, Double)] {
            knots.map { ($0.x, $0.up + $0.half * top) } + knots.reversed().map { ($0.x, $0.up + $0.half * bottom) }
        }
        figure.shape(ribbon(1, -1), isSmooth: true, .down(color.lit(0.18), color.shaded(0.35)))
        figure.shape(ribbon(-0.25, -0.75), isSmooth: true, .flat(color.shaded(0.5), 0.55), weight: 0)
    }

    /// A band around the eyes.
    private func paintMask(on ball: BallArt, _ color: Ink, with figure: inout Figure) {
        let sides = stride(from: -1.5, through: 1.5, by: 0.3)
        func row(_ height: Double) -> [(Double, Double)] { sides.compactMap { ball.face(side: $0, height: height) }.map { ($0.x, $0.up) } }
        let top = row(0.5), bottom = row(0.3)
        guard top.count > 1, bottom.count > 1 else { return }
        figure.shape(top + bottom.reversed(), .down(color.lit(0.2), color.shaded(0.3)), weight: 0.25)
    }

    // MARK: Weapons

    private func paintGear(_ color: Ink, isBehind: Bool, on figure: inout Figure) {
        guard pose != .fainted, pose != .sitting, let heroClass else { return }
        let middle = 5.6
        switch heroClass {
        case .knight:
            blade(from: hand(ahead: 6.8, up: middle - 1.4), angle: swing, length: 9.5, color, on: &figure)
            paintShield(up: middle, color, on: &figure)
        case .mage: paintStaff(up: middle, color, on: &figure)
        case .rogue:
            // One dagger in front of the body, one behind.
            if isBehind { blade(from: hand(ahead: 3.2, up: middle + 1.4), angle: swing * 0.8 + 0.5, length: 5.5, color, on: &figure) }
            else { blade(from: hand(ahead: 6, up: middle - 1.6), angle: swing, length: 5.5, color, on: &figure) }
        }
    }

    private func hand(ahead: Double, up: Double) -> (x: Double, up: Double) {
        var ahead = ahead
        if case .striking(let share) = pose { ahead += 3 * (1 - share) }
        return (side * ahead, up)
    }

    /// The angle of the weapon. 0 points ahead, a quarter turn points up.
    private var swing: Double {
        switch pose {
        case .standing, .casting: return 1.05 + 0.06 * sin(clock * 2.6)
        case .windingUp(let share): return 1.05 + 1.35 * share
        case .striking(let share): return -0.75 + 1.8 * share * share
        case .guarding: return 1.6
        case .cheering: return 1.45 + 0.2 * sin(clock * 12)
        case .fainted, .sitting: return -0.4
        }
    }

    private func blade(from hand: (x: Double, up: Double), angle: Double, length: Double, _ color: Ink, on figure: inout Figure) {
        let ahead = (x: cos(angle) * side, up: sin(angle))
        /// `along` runs from the hand to the tip, `off` to the side of it.
        func at(_ along: Double, _ off: Double) -> (Double, Double) {
            (hand.x + ahead.x * along - ahead.up * off * side, hand.up + ahead.up * along + ahead.x * off * side)
        }
        let steel = Ink(0xCDD6EA), half = length > 7 ? 0.95 : 0.7
        figure.shape([at(0.8, -half), at(length - 1.6, -half * 0.85), at(length + 0.2, 0), at(length - 1.6, half * 0.85), at(0.8, half)], .flat(steel.shaded(0.35)), weight: 0.35)
        // The upper half of the blade catches the light.
        figure.shape([at(0.8, 0), at(length + 0.2, 0), at(length - 1.6, half * 0.85), at(0.8, half)], .flat(steel.lit(0.55)), weight: 0)
        figure.line([at(-1.1, 0), at(0.4, 0)], width: 1.1, figure.edge)
        figure.line([at(-1, 0), at(0.4, 0)], width: 0.6, Ink(0x8A5A34))
        figure.shape([at(0.3, -half - 1), at(1.2, -half - 1), at(1.2, half + 1), at(0.3, half + 1)], .solid(color), weight: 0.3)
        let end = at(-1.3, 0)
        figure.oval(end.0, end.1, 0.6, 0.6, .round(color), weight: 0.25)
    }

    /// Hangs at the side, and comes up in front when guarding.
    private func paintShield(up middle: Double, _ color: Ink, on figure: inout Figure) {
        let isUp = pose == .guarding
        let x = side * (isUp ? 6.2 : -4.6), center = middle + (isUp ? 0.6 : -1.6)
        let halfWidth = isUp ? 3.6 : 3, halfHeight = isUp ? 5 : 3.8
        // Flat on top, pointed at the bottom.
        func rim(_ size: Double) -> [(Double, Double)] {
            [(-1.0, 0.95), (0, 1.1), (1, 0.95), (1, 0), (0.72, -0.6), (0, -1.05), (-0.72, -0.6), (-1, 0)].map { (x + $0.0 * halfWidth * size, center + $0.1 * halfHeight * size) }
        }
        figure.shape(rim(1), .solid(color))
        figure.shape(rim(0.76), .solid(Ink(0x3A4259)), weight: 0.2)
        figure.lines([[(x, center + halfHeight * 0.78), (x, center - halfHeight * 0.72)], [(x - halfWidth * 0.7, center + halfHeight * 0.2), (x + halfWidth * 0.7, center + halfHeight * 0.2)]], width: 0.65, Ink(0xE8ECF6))
        figure.oval(x, center + halfHeight * 0.2, 0.85, 0.85, .round(color), weight: 0.25)
    }

    private func paintStaff(up middle: Double, _ color: Ink, on figure: inout Figure) {
        var lift = 0.0, tilt = 0.12, glow = 0.35
        switch pose {
        case .windingUp(let share), .casting(let share):
            lift = 3 * share
            glow = 0.35 + 0.5 * share
        case .striking(let share):
            tilt = 0.12 + 0.75 * (1 - share)
            glow = 0.9 * (1 - share) + 0.3
        case .cheering: lift = 3
        case .guarding: tilt = -0.25
        case .standing, .fainted, .sitting: break
        }
        let foot = (x: side * 7, up: middle - 5 + lift), length = 12.5
        func at(_ along: Double, _ off: Double = 0) -> (Double, Double) {
            (foot.x + (sin(tilt) * along + cos(tilt) * off) * side, foot.up + cos(tilt) * along - sin(tilt) * off)
        }
        let head = at(length), wood = Ink(0x8A6242)
        figure.bar([at(0), at(length - 1.8)], width: 0.8, wood, weight: 0.3)
        // Two horns hold the stone.
        figure.bar([at(length - 2.4), at(length - 0.8, -1.9), at(length + 1.4, -1.5)], width: 0.55, wood, weight: 0.25)
        figure.bar([at(length - 2.4), at(length - 0.8, 1.9), at(length + 1.4, 1.5)], width: 0.55, wood, weight: 0.25)
        figure.glow(head.0, head.1, radius: 13, color, glow)
        figure.oval(head.0, head.1, 1.45, 1.45, .round(color.lit(0.1)), weight: 0.25)
        for spark in 0..<4 {
            let angle = clock * 3 + Double(spark) * .pi / 2
            figure.write("*", head.0 + cos(angle) * 2.8, head.1 + sin(angle) * 1.7, size: 0.8, .white, opacity: 0.9)
        }
    }
}
