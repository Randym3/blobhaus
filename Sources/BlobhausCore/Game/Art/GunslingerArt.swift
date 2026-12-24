import Foundation

/// A blob with a revolver. You are one, and so are the hackers.
struct GunslingerArt {
    struct Look {
        let word: String
        let color: Ink
        /// The light along the dark side, and the letters.
        let rim: Ink
        let ink: Ink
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
    /// Height above the ground, on top of its own hops.
    var up = 0.0

    func paint(with brush: inout Brush) {
        let up = up + hop
        let ball = body(brush.tone)
        brush.shadow(x: position.x, y: position.y, up: up, halfWidth: ball.halfWidth)
        brush.aura(x: position.x, y: position.y, up: up + ball.halfHeight, radius: 12 * arrival, look.rim)
        let isAimingAway = aim.y < -0.15
        if isAimingAway { paintRevolver(with: &brush, up: up) }
        let isBlinking = isAsleep || (clock + position.x * 0.01).truncatingRemainder(dividingBy: 3.7) < 0.11
        brush.figure(at: position, up: up) { figure in
            figure.drawAsOutline(look.rim)
            if isHit { figure.flash = .white }
            if look.isEvil && !look.hasHat { paintHood(on: ball, with: &figure) }
            ball.paint(on: &figure)
            ball.paintEyes(on: &figure, color: look.eye, isClosed: isBlinking, isEvil: look.isEvil)
            if look.hasHat { paintHat(on: ball, with: &figure) }
        }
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
        ball.color = look.color
        ball.rim = look.rim
        ball.ink = look.ink
        return ball
    }

    // MARK: Hat and hood

    private func paintHat(on ball: BallArt, with figure: inout Figure) {
        // The brim floats a little behind every hop.
        let brim = ball.halfHeight * 1.8 + abs(sin(steps - 0.6)) * 0.7 * pace
        let tilt = -velocity.x * 0.006 + aim.x * 0.1 * exp(-sinceShot * 7)
        let felt = Ink(0x23262F)
        figure.oval(0, brim, 7.8, 1.9, turned: tilt, .solid(felt.lit(0.1)))
        figure.shape([(-4, brim + 0.4), (-3.6, brim + 4), (-1.6, brim + 5), (0, brim + 4.3), (1.6, brim + 5), (3.6, brim + 4), (4, brim + 0.4), (0, brim - 0.5)], isSmooth: true, .solid(felt.lit(0.16)))
        figure.line([(-3.8, brim + 1), (0, brim + 0.3), (3.8, brim + 1)], isSmooth: true, width: 1, look.trim)
    }

    /// A pointed hood behind the head. Its tip lags behind.
    private func paintHood(on ball: BallArt, with figure: inout Figure) {
        let width = ball.halfWidth, tall = ball.halfHeight * 2, lag = -velocity.x * 0.05
        let cloth = look.color.shaded(0.35)
        figure.shape([
            (-width * 1.13, tall * 0.26), (-width * 1.17, tall * 0.62), (-width * 0.78, tall * 1.02), (lag - 0.4, tall + 3.6), (lag + 0.9, tall + 3.2),
            (width * 0.78, tall * 1.02), (width * 1.17, tall * 0.62), (width * 1.13, tall * 0.26), (0, tall * 0.1),
        ], isSmooth: true, .solid(cloth))
        figure.line([(-width * 1.05, tall * 0.4), (-width * 1.02, tall * 0.74), (-width * 0.5, tall * 1.06), (lag, tall + 2.2)], isSmooth: true, width: 0.35, look.trim, opacity: 0.55)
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
        let hand = (x: along.x * reach, up: 5 * (1 - 0.4 * duck) - along.y * reach * 0.8)
        let grip = along.turned(by: side * 1.9), over = along.turned(by: -side * .pi / 2)
        func at(_ ahead: Double, _ above: Double) -> (Double, Double) {
            (hand.x + along.x * ahead + over.x * above, hand.up - along.y * ahead - over.y * above)
        }
        let steel = Ink(0xA9B4CC), wood = Ink(0x8A5A34)
        brush.figure(at: position, up: up) { figure in
            figure.drawAsOutline(look.rim)
            figure.shape([at(-0.5, -0.4), at(0.7, -0.4), (hand.x + grip.x * 2.3 + along.x * 0.5, hand.up - grip.y * 2.3 - along.y * 0.5), (hand.x + grip.x * 2.4 - along.x * 0.8, hand.up - grip.y * 2.4 + along.y * 0.8)], .solid(wood), weight: 0.3)
            figure.shape([at(0.4, -0.15), at(5.4, -0.05), at(5.4, 0.85), at(0.4, 0.95)], .down(steel.lit(0.5), steel.shaded(0.35)), weight: 0.3)
            // The hammer, which goes back until the click.
            figure.line([at(-0.4, 0.6), at(sinceClick < 0.24 ? -1.3 : -0.9, sinceClick < 0.24 ? 0.7 : 1.5)], width: 0.5, steel)
            figure.shape([at(0.1, -0.65), at(1.9, -0.65), at(1.9, 1.05), at(0.1, 1.05)], .solid(steel.shaded(0.15)), weight: 0.3)
            // The drum turns one chamber with the click.
            let chamber = sinceClick < 0.12 ? 0.5 : 0.1
            figure.lines([[at(0.2, chamber), at(1.8, chamber)]], width: 0.22, figure.edge)
            figure.line([at(1.9, 0.75), at(5.2, 0.65)], width: 0.18, .white, opacity: 0.8)
        }
    }
}
