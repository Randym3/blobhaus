import Foundation

/// Every blob is the same round ball with two eyes. Only the color, the pose, and the squash change.
struct BlobArt {
    enum Pose: Sendable {
        case standing, walking, typing, reading, chatting, sleeping, sweeping
    }

    /// In rows, for whatever floats above the head.
    static let height = 5.8
    private static let radius = 5.2

    let persona: Persona
    let position: Position
    let facesLeft: Bool
    let pose: Pose
    let clock: Double
    let palette: Palette

    func paint(with brush: inout Brush) {
        let feet = position.feet, color = persona.color, stretch = stretch, up = isMoving ? abs(sin(steps)) * 1.8 : 0
        let halfWidth = Self.radius / stretch.squareRoot(), halfHeight = Self.radius * 0.94 * stretch
        brush.shadow(x: feet.x, y: feet.y - 0.1, up: up, halfWidth: halfWidth)
        brush.aura(x: feet.x, y: feet.y, up: up + halfHeight, radius: 10, color)
        brush.figure(at: feet, up: up) { figure in
            figure.drawAsOutline(color)
            if pose == .sweeping { paintBroom(on: &figure) }
            // Small feet that peek out.
            for side in [-1.0, 1] { figure.oval(side * 2.1 + (isMoving ? sin(steps + side) * 0.9 : 0), 0.5, 1.5, 0.75, .round(color.shaded(0.3)), weight: 0.3) }
            figure.oval(0, halfHeight + 0.3, halfWidth, halfHeight, .round(color))
            figure.oval(-halfWidth * 0.4, halfHeight * 1.6, halfWidth * 0.26, halfHeight * 0.15, turned: 0.5, .flat(.white, 0.55), weight: 0)
            paintFace(on: &figure, middle: halfHeight * 1.05)
            paintArms(on: &figure, color)
            if pose == .reading { paintBook(on: &figure) }
        }
    }

    // MARK: Moving

    /// Blobs move out of step, because each counts from its own name.
    private var beat: Double { clock + Double(persona.name.count) * 0.37 }
    private var steps: Double { beat * 10 }
    private var isMoving: Bool { pose == .walking || pose == .sweeping }
    private var isBlinking: Bool { beat.truncatingRemainder(dividingBy: 3.9) < 0.13 }

    private var stretch: Double {
        if isMoving { return 1 + (abs(sin(steps)) - 0.5) * 0.2 }
        return pose == .sleeping ? 0.82 + 0.05 * sin(beat * 1.6) : 1 + 0.02 * sin(beat * 2.4)
    }

    // MARK: Parts

    private func paintFace(on figure: inout Figure, middle: Double) {
        let look: Double
        switch pose {
        case .walking, .sweeping: look = facesLeft ? -1.7 : 1.7
        case .typing: look = 1.6
        case .standing, .chatting: look = sin(beat * 0.7) * 0.7
        case .reading, .sleeping: look = 0
        }
        let dark = Ink(0x14141E), up = middle + (pose == .reading ? -0.3 : 0.5)
        for side in [-1.0, 1] {
            let x = look + side * 1.55
            if pose == .sleeping || isBlinking {
                figure.line([(x - 0.8, up), (x, up - 0.4), (x + 0.8, up)], isSmooth: true, width: 0.45, dark)
            } else {
                figure.oval(x, up, 0.72, 1.25, .flat(dark), weight: 0)
                figure.oval(x - 0.2, up + 0.5, 0.27, 0.36, .flat(.white), weight: 0)
            }
            figure.oval(look + side * 2.9, up - 1.5, 0.75, 0.4, .flat(Ink(0xFF6F8E), 0.4), weight: 0)
        }
        if pose == .chatting {
            figure.oval(look, up - 1.9, 0.6, 0.25 + 0.4 * abs(sin(beat * 7)), .flat(dark), weight: 0)
        } else if pose != .sleeping {
            figure.line([(look - 0.6, up - 1.6), (look, up - 1.95), (look + 0.6, up - 1.6)], isSmooth: true, width: 0.3, dark)
        }
    }

    private func paintArms(on figure: inout Figure, _ color: Ink) {
        switch pose {
        case .typing:
            // Both hands on the keys, one after the other.
            for hand in 0..<2 { figure.oval(4.6 + Double(hand) * 1.7, 3.2 + abs(sin(beat * 13 + Double(hand) * 1.6)) * 0.8, 1, 0.85, .round(color.lit(0.08)), weight: 0.3) }
        case .chatting:
            for side in [-1.0, 1] { figure.oval(side * 5, 4.2 + sin(beat * 4 + side) * 0.9, 1, 1, .round(color.lit(0.08)), weight: 0.3) }
        case .standing, .walking, .sleeping, .reading, .sweeping: break
        }
    }

    private func paintBook(on figure: inout Figure) {
        let cover = Ink(0x5B6C9C), page = Ink(0xF4F1E6), up = 0.6 + sin(beat * 1.5) * 0.2
        figure.shape([(-4, up), (0, up - 0.4), (4, up), (4, up + 3), (0, up + 2.6), (-4, up + 3)], .solid(cover), weight: 0.3)
        for side in [-1.0, 1] {
            figure.shape([(0, up + 0.1), (side * 3.5, up + 0.5), (side * 3.5, up + 3.2), (0, up + 2.8)], .solid(page), weight: 0)
            figure.lines([1.2, 1.9, 2.5].map { row in [(side * 0.7, up + row - 0.1), (side * 2.8, up + row + 0.1)] }, width: 0.16, Ink(0x6A6A78), opacity: 0.8)
        }
    }

    private func paintBroom(on figure: inout Figure) {
        let side = facesLeft ? -1.0 : 1, swing = sin(beat * 9) * 1.8, foot = side * 8.4 + swing
        figure.bar([(side * 4.4, 9), (foot, 2.2)], width: 0.5, palette.wood.lit(0.2), weight: 0.25)
        figure.shape([(foot - 0.8, 2.8), (foot + 0.8, 2.8), (foot + 1.9, 0), (foot - 1.9, 0)], .solid(Ink(0xE0B45A)), weight: 0.3)
        figure.lines([-0.9, 0, 0.9].map { x in [(foot + x * 0.6, 2.2), (foot + x, 0.2)] }, width: 0.18, Ink(0x8A6A2E))
        figure.oval(side * 5.4, 6.6, 1, 0.95, .round(persona.color.lit(0.08)), weight: 0.3)
    }
}
