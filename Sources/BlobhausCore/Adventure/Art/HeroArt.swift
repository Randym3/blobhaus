import Foundation

/// The hero in one of its three outfits.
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
    }

    let heroClass: HeroClass
    let position: Position
    var up = 0.0
    var velocity = Velocity.still
    /// Toward the right and a little toward you.
    var turn = Heading(0.8, 0.45)
    let clock: Double
    var pose = Pose.standing
    var isHurt = false
    var size = 1.0

    static func color(of heroClass: HeroClass) -> Ink {
        switch heroClass {
        case .knight: return Ink(0xFFB03A)
        case .mage: return Ink(0xB79CFF)
        case .rogue: return Ink(0x3FE0C5)
        }
    }

    private var side: Double { turn.x < 0 ? -1 : 1 }
    private var pace: Double { min(1, velocity.speed / 40) }

    func paint(with brush: inout Brush) {
        let hop = pose == .fainted ? 0 : abs(sin(clock * 11)) * 2.2 * pace + (pose == .cheering ? abs(sin(clock * 6)) * 5 : 0)
        let up = up + hop
        let color = brush.tone.tint(Self.color(of: heroClass))
        paintShadow(with: &brush, up: up)
        let isWalkingAway = turn.y < -0.3
        if !isWalkingAway { paintScarf(up: up, color, with: &brush) }
        if isWalkingAway || heroClass == .rogue { paintGear(up: up, color, isBehind: true, with: &brush) }
        let ball = body(brush.tone)
        ball.paint(with: &brush, at: position, up: up)
        if heroClass == .rogue { paintMask(on: ball, up: up, color, with: &brush) }
        let isBlinking = pose == .fainted || clock.truncatingRemainder(dividingBy: 3.7) < 0.11
        ball.paintEyes(with: &brush, at: position, up: up, color: brush.tone.gray(1), isClosed: isBlinking || pose == .cheering)
        if isWalkingAway { paintScarf(up: up, color, with: &brush) } else { paintGear(up: up, color, isBehind: false, with: &brush) }
    }

    private func body(_ tone: Tone) -> BallArt {
        var ball = BallArt(word: Array("mochi".utf8), radius: 6 * size)
        var stretch = 1 + sin(clock * 2.6) * 0.025 + (abs(sin(clock * 11)) - 0.5) * 0.2 * pace
        switch pose {
        case .windingUp(let share): stretch -= 0.16 * share
        case .striking(let share): stretch += 0.14 * (1 - share)
        case .guarding: stretch -= 0.12
        case .fainted: stretch = 0.6
        case .cheering: stretch += 0.1 * sin(clock * 12)
        case .standing, .casting: break
        }
        ball.stretch = stretch
        ball.lean = velocity.x * 0.07
        ball.turn = turn.angle
        ball.shades = 0.24...1
        ball.color = isHurt ? tone.danger : nil
        return ball
    }

    private func paintShadow(with brush: inout Brush, up: Double) {
        brush.letters { strokes in
            for step in -5...5 {
                strokes.put(UInt8(ascii: "_"), x: position.x + Double(step) * max(0.3, 1 - up * 0.04) * size, y: position.y - 0.1, size: 0.9, strokes.gray(0.16))
            }
        }
    }

    // MARK: Clothes

    /// Blows behind the back, longer when running.
    private func paintScarf(up: Double, _ color: Ink, with brush: inout Brush) {
        brush.letters { strokes in
            for knot in 0..<13 {
                let along = Double(knot)
                let wave = sin(clock * 5 - along * 0.55) * along * 0.13
                let drop = along * 0.22 * (1 - pace)
                for layer in 0..<(knot < 5 ? 3 : 2) {
                    strokes.put(
                        UInt8(ascii: "~"), x: position.x - side * (4.6 + along * (0.75 + 0.25 * pace)) * size, y: position.y,
                        up: up + (5 + wave - drop + Double(layer) * 0.75) * size, size: 0.95 * size, knot % 4 == 3 ? strokes.gray(0.6) : color
                    )
                }
            }
        }
    }

    /// A band around the eyes.
    private func paintMask(on ball: BallArt, up: Double, _ color: Ink, with brush: inout Brush) {
        brush.letters { strokes in
            for step in -9...9 {
                for row in 0..<2 {
                    guard let spot = ball.face(side: Double(step) * 0.16, height: 0.36 + Double(row) * 0.13, at: position, up: up) else { continue }
                    strokes.put(UInt8(ascii: "="), x: spot.x, y: position.y, up: spot.up, size: 0.85 * size, color)
                }
            }
        }
    }

    // MARK: Weapons

    private func paintGear(up: Double, _ color: Ink, isBehind: Bool, with brush: inout Brush) {
        guard pose != .fainted else { return }
        let middle = up + 5.6 * size
        switch heroClass {
        case .knight:
            blade(from: hand(ahead: 5.6, up: middle - 1), angle: swing, length: 9.5, color, with: &brush)
            paintShield(up: middle, color, with: &brush)
        case .mage: paintStaff(up: middle, color, with: &brush)
        case .rogue:
            // One dagger in front of the body, one behind.
            if isBehind { blade(from: hand(ahead: 3.2, up: middle + 1.4), angle: swing * 0.8 + 0.5, length: 5.5, color, with: &brush) }
            else { blade(from: hand(ahead: 6, up: middle - 1.6), angle: swing, length: 5.5, color, with: &brush) }
        }
    }

    private func hand(ahead: Double, up: Double) -> (x: Double, up: Double) {
        var ahead = ahead
        if case .striking(let share) = pose { ahead += 3 * (1 - share) }
        return (position.x + side * ahead * size, up)
    }

    /// The angle of the weapon. 0 points ahead, a quarter turn points up.
    private var swing: Double {
        switch pose {
        case .standing, .casting: return 1.05 + 0.06 * sin(clock * 2.6)
        case .windingUp(let share): return 1.05 + 1.35 * share
        case .striking(let share): return -0.75 + 1.8 * share * share
        case .guarding: return 1.6
        case .cheering: return 1.45 + 0.2 * sin(clock * 12)
        case .fainted: return -0.4
        }
    }

    private func blade(from hand: (x: Double, up: Double), angle: Double, length: Double, _ color: Ink, with brush: inout Brush) {
        let ahead = (x: cos(angle) * side, up: sin(angle))
        let code = GunslingerArt.stroke(along: Heading(ahead.x, -ahead.up))
        brush.letters { strokes in
            for step in stride(from: 1.0, through: length, by: 0.62) {
                let isTip = step > length - 0.8
                // Two lines side by side make it look solid.
                for edge in isTip ? [0.0] : [-0.32, 0.32] {
                    strokes.put(
                        code, x: hand.x + (ahead.x * step - ahead.up * edge * side) * size, y: position.y, up: hand.up + (ahead.up * step + ahead.x * edge * side) * size,
                        size: 1.05 * size, strokes.gray(1)
                    )
                }
            }
            for guardStep in -1...1 {
                strokes.put(
                    UInt8(ascii: "#"), x: hand.x + (ahead.x * 0.6 - ahead.up * Double(guardStep) * 0.9 * side) * size, y: position.y,
                    up: hand.up + (ahead.up * 0.6 + ahead.x * Double(guardStep) * 0.9 * side) * size, size: 0.9 * size, color
                )
            }
            strokes.put(UInt8(ascii: "o"), x: hand.x, y: position.y, up: hand.up, size: 1.1 * size, strokes.gray(0.9))
        }
    }

    /// Hangs at the side, and comes up in front when guarding.
    private func paintShield(up middle: Double, _ color: Ink, with brush: inout Brush) {
        let isUp = pose == .guarding
        let x = position.x + side * (isUp ? 6.2 : -3.4) * size, center = middle + (isUp ? 0.6 : -1.6) * size
        let halfWidth = (isUp ? 3.6 : 3) * size, halfHeight = (isUp ? 5 : 3.8) * size
        // Flat on top, pointed at the bottom.
        func reach(_ height: Double) -> Double { height > 0 ? 1 : (1 - height * height).squareRoot() }
        let rim = [(-1.0, 1.0), (1, 1), (1, 0), (0.75, -0.6), (0, -1), (-0.75, -0.6), (-1, 0)]
        brush.fill(rim.map { Position(x: x + $0.0 * halfWidth, y: position.y - (center + $0.1 * halfHeight) / 2) })
        brush.letters { strokes in
            for height in stride(from: -0.95, through: 1, by: 0.24) {
                let width = reach(height) * halfWidth
                for across in stride(from: -width, through: width, by: 0.8 * size) {
                    let isRim = abs(across) > width - 0.8 * size || height > 0.85
                    let isCross = abs(across) < 0.5 * size || abs(height - 0.25) < 0.13
                    strokes.put(
                        UInt8(ascii: isRim ? "#" : (isCross ? "+" : ":")), x: x + across, y: position.y, up: center + height * halfHeight, size: 0.8 * size,
                        isRim ? color : strokes.gray(isCross ? 1 : 0.4)
                    )
                }
            }
        }
    }

    private func paintStaff(up middle: Double, _ color: Ink, with brush: inout Brush) {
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
        case .standing, .fainted: break
        }
        let foot = (x: position.x + side * 7 * size, up: middle - 5 * size + lift)
        let length = 12.5 * size
        let head = (x: foot.x + sin(tilt) * side * length, up: foot.up + cos(tilt) * length)
        brush.letters { strokes in
            for step in stride(from: 0.0, to: length - 1.4, by: 0.85) {
                let share = step / length
                strokes.put(UInt8(ascii: tilt > 0.4 ? (side > 0 ? "/" : "\\") : "|"), x: foot.x + (head.x - foot.x) * share, y: position.y, up: foot.up + (head.up - foot.up) * share, size: 1.05 * size, strokes.gray(0.75))
            }
        }
        brush.glow(x: head.x, y: position.y, up: head.up, radius: 13 * size, color, glow)
        brush.letters { strokes in
            strokes.put(UInt8(ascii: "@"), x: head.x, y: position.y, up: head.up, size: 2.1 * size, color)
            for spark in 0..<4 {
                let angle = clock * 3 + Double(spark) * .pi / 2
                strokes.put(UInt8(ascii: "*"), x: head.x + cos(angle) * 2.6 * size, y: position.y, up: head.up + sin(angle) * 1.6 * size, size: 0.8 * size, strokes.gray(0.9))
            }
        }
    }
}
