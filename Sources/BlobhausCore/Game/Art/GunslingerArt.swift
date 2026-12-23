import Foundation

/// A blob with a revolver. You are one, and so are the hackers.
struct GunslingerArt {
    struct Look {
        let word: String
        let shades: ClosedRange<Double>
        let trim: Ink
        let eye: Ink
        let isEvil: Bool
        let hasHat: Bool
    }

    let look: Look
    let position: Position
    let velocity: Velocity
    /// Which way the body faces, and which way the revolver points.
    let turn: Heading
    let aim: Heading
    let clock: Double
    /// 0 is holstered, 1 is pointed at somebody.
    var raise = 0.0
    /// Seconds since the last shot.
    var sinceShot = 10.0
    /// Seconds since the hammer clicked into place.
    var sinceClick = 10.0
    /// 0 stands tall, 1 is ducked.
    var duck = 0.0
    var isHit = false
    var isAsleep = false
    /// From 0, still under the ground, to 1, fully out.
    var arrival = 1.0

    func paint(with brush: inout Brush) {
        let up = hop
        let ball = body(brush.tone)
        paintShadow(with: &brush, up: up)
        let isAimingAway = aim.y < -0.15
        if isAimingAway { paintRevolver(with: &brush, up: up) }
        ball.paint(with: &brush, at: position, up: up)
        paintEyes(on: ball, with: &brush, up: up)
        if look.hasHat { paintHat(on: ball, with: &brush, up: up) } else if look.isEvil { paintHood(on: ball, with: &brush, up: up) }
        if !isAimingAway { paintRevolver(with: &brush, up: up) }
    }

    // MARK: Body

    private var pace: Double { min(1, velocity.speed / 40) }
    private var steps: Double { clock * 11 }
    private var hop: Double { isAsleep ? 0 : abs(sin(steps)) * 2.2 * pace }

    private func body(_ tone: Tone) -> BallArt {
        var ball = BallArt(word: Array(look.word.utf8))
        let breath = sin(clock * 2.6 + position.x) * 0.02
        // Flat when it lands, tall in the air, and pressed down by the kick of the revolver.
        let bounce = (abs(sin(steps)) - 0.5) * 0.22 * pace
        let kick = 0.16 * exp(-sinceShot * 9)
        ball.stretch = max(0.2, (1 + breath + bounce - kick - 0.42 * duck - (isAsleep ? 0.35 : 0)) * arrival)
        ball.lean = velocity.x * 0.075 - aim.x * 2.4 * exp(-sinceShot * 8)
        ball.turn = turn.angle
        ball.shades = look.shades
        ball.color = isHit ? tone.gray(1) : nil
        return ball
    }

    private func paintShadow(with brush: inout Brush, up: Double) {
        brush.letters { strokes in
            for step in -5...5 {
                strokes.put(UInt8(ascii: "_"), x: position.x + Double(step) * (1 - up * 0.06), y: position.y - 0.1, size: 0.9, strokes.gray(0.13))
            }
        }
    }

    // MARK: Face

    private func paintEyes(on ball: BallArt, with brush: inout Brush, up: Double) {
        let isBlinking = isAsleep || (clock + position.x * 0.01).truncatingRemainder(dividingBy: 3.7) < 0.11
        for side in [-0.36, 0.36] {
            guard let spot = ball.face(side: side, height: 0.02, at: position, up: up) else { continue }
            let height = isBlinking ? 0.25 : 1.75 * ball.stretch
            brush.fillOval(x: spot.x, y: position.y, up: spot.up, halfWidth: 1.75 * spot.width, halfHeight: 2.6 * ball.stretch)
            // Hackers squint down toward the nose, because they mean it.
            let slant = look.isEvil ? side * 1.6 : 0
            brush.fillOval(
                x: spot.x, y: position.y, up: spot.up, halfWidth: (look.isEvil ? 1.3 : 1.05) * spot.width,
                halfHeight: look.isEvil ? height * 0.5 : height, tilt: slant, look.eye
            )
        }
    }

    // MARK: Hat and hood

    private func paintHat(on ball: BallArt, with brush: inout Brush, up: Double) {
        let x = position.x + ball.lean * 0.95, y = position.y
        // The brim floats a little behind every hop.
        let brim = up + ball.halfHeight * 1.86 + abs(sin(steps - 0.6)) * 0.7 * pace
        let tilt = -velocity.x * 0.006 + aim.x * 0.1 * exp(-sinceShot * 7)
        let halfWidth = 7.6, halfHeight = 2.1

        brush.fillOval(x: x, y: y, up: brim, halfWidth: halfWidth, halfHeight: halfHeight, tilt: tilt)
        brush.letters { strokes in
            for row in -2...2 {
                let down = Double(row) / 2.5
                let reach = (1 - down * down).squareRoot() * (halfWidth - 1)
                for across in stride(from: -reach, through: reach, by: 1.1) {
                    strokes.put(UInt8(ascii: "+"), x: x + across, y: y, up: brim + down * halfHeight + across * tilt, size: 0.6, strokes.gray(0.42))
                }
            }
            for step in 0..<46 {
                let angle = Double(step) / 46 * 2 * .pi + turn.angle * 0.5
                let across = cos(angle) * halfWidth
                strokes.put(UInt8(ascii: "o"), x: x + across, y: y, up: brim + sin(angle) * halfHeight + across * tilt, size: 0.7, look.trim)
            }
        }
        let crown = brim + 1.9
        brush.fillOval(x: x, y: y, up: crown, halfWidth: 3.8, halfHeight: 2.5, tilt: tilt)
        brush.letters { strokes in
            for row in 0..<4 {
                let height = Double(row) * 1.1 - 1.2
                let reach = 3.6 - Double(row) * 0.45
                for across in stride(from: -reach, through: reach, by: 0.8) {
                    let light = 0.35 + 0.12 * Double(row) - across * 0.04
                    strokes.put(UInt8(ascii: row == 0 ? "=" : "#"), x: x + across, y: y, up: crown + height + across * tilt, size: 0.75, row == 0 ? look.trim : strokes.gray(light))
                }
            }
        }
    }

    /// Two rows around the head with a tip that lags behind.
    private func paintHood(on ball: BallArt, with brush: inout Brush, up: Double) {
        let middle = up + ball.halfHeight
        brush.letters { strokes in
            for ring in 0..<2 {
                let reach = 1.04 + Double(ring) * 0.13
                for step in 0...22 {
                    let angle = (-0.15 + Double(step) / 22 * 1.3) * .pi
                    let height = sin(angle)
                    // Pointed at the top.
                    let tip = pow(max(0, height), 6) * 2.4
                    strokes.put(
                        UInt8(ascii: ring == 0 ? "%" : "/"), x: position.x + cos(angle) * ball.halfWidth * reach + ball.lean * (height + 1) / 2 - velocity.x * 0.03 * tip,
                        y: position.y, up: middle + height * ball.halfHeight * reach + tip, size: 0.75, strokes.gray(ring == 0 ? 0.62 : 0.34)
                    )
                }
            }
        }
    }

    // MARK: Revolver

    /// Held low until it is raised. The barrel jumps up with each shot and settles again.
    private func paintRevolver(with brush: inout Brush, up: Double) {
        guard !isAsleep, arrival >= 1 else { return }
        let side = aim.x < 0 ? -1.0 : 1.0
        let kick = 0.95 * exp(-sinceShot * 8) + 0.22 * exp(-sinceClick * 14)
        // On screen, down is toward the viewer. Mixing with "hanging down" lets the arm swing up.
        let ease = raise * raise * (3 - 2 * raise)
        let along = Heading(aim.x * ease + side * 0.25 * (1 - ease), aim.y * ease + (1 - ease)).turned(by: -side * kick)
        let reach = 5.2 + 1.4 * ease - kick * 2
        let hand = (x: position.x + along.x * reach, up: up + 5 * (1 - 0.4 * duck) - along.y * reach * 0.8)
        let grip = along.turned(by: side * 1.9)
        let metal = brush.tone.gray(1), barrel = Self.stroke(along: along)

        brush.letters { strokes in
            for step in 0..<2 {
                let down = Double(step) * 0.8 + 0.5
                strokes.put(UInt8(ascii: "o"), x: hand.x + grip.x * down, y: position.y, up: hand.up - grip.y * down, size: 0.8, strokes.gray(0.6))
            }
            // The drum turns one chamber with the click.
            strokes.put(UInt8(ascii: sinceClick < 0.12 ? "0" : "8"), x: hand.x, y: position.y, up: hand.up, size: 1.05, metal)
            for step in 1...5 {
                let ahead = Double(step) * 0.85
                strokes.put(barrel, x: hand.x + along.x * ahead, y: position.y, up: hand.up - along.y * ahead, size: 0.95, metal)
            }
        }
    }

    /// The character that points along a direction.
    static func stroke(along heading: Heading) -> UInt8 {
        if abs(heading.y) < 0.4 { return UInt8(ascii: "=") }
        if abs(heading.x) < 0.4 { return UInt8(ascii: "|") }
        return UInt8(ascii: heading.x * heading.y > 0 ? "\\" : "/")
    }
}
