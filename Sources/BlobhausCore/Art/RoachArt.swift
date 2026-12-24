import Foundation

struct RoachArt {
    let roach: Roach
    let clock: Double
    let palette: Palette

    func paint(with brush: inout Brush) {
        let feet = roach.position.feet
        if case .squashed(let time) = roach.state { return paintSplat(at: feet, age: clock - time, with: &brush) }
        brush.shadow(x: feet.x, y: feet.y - 0.15, halfWidth: 3)
        brush.figure(at: feet) { figure in
            figure.drawAsOutline(color)
            roach.state == .cornered ? paintOnItsBack(on: &figure) : paintRunning(on: &figure)
        }
    }

    private var color: Ink { palette.roach }

    private func paintRunning(on figure: inout Figure) {
        let side = roach.facesLeft ? -1.0 : 1, isScurrying = roach.position != roach.target
        let kick = isScurrying ? sin(clock * 34) * 0.7 : 0
        for leg in 0..<3 {
            let x = Double(leg - 1) * 1.4, swing = leg == 1 ? -kick : kick
            figure.line([(x, 1.5), (x + swing * 0.6 - 0.4, 2.7), (x + swing - 0.9, 3.4)], width: 0.35, color.shaded(0.55))
            figure.line([(x, 1), (x + swing + 0.5, 0.1), (x + swing + 1, -0.5)], width: 0.35, color.shaded(0.4))
        }
        for feeler in [0.4, 1.3] {
            let sway = sin(clock * 9 + feeler * 3) * 0.4
            figure.line([(side * 2.6, 1.7), (side * 4, 2 + feeler), (side * 5.2, 1.6 + feeler * 1.6 + sway)], isSmooth: true, width: 0.25, color.shaded(0.3))
        }
        figure.oval(0, 1.5, 3, 1.35, .round(color), weight: 0.35)
        figure.lines([[(-side * 2.6, 1.6), (side * 1.3, 1.7)], [(side * 1.3, 0.6), (side * 1.5, 1.7), (side * 1.2, 2.6)]], width: 0.25, color.shaded(0.65))
        figure.oval(side * 2.5, 1.6, 1.05, 0.95, .round(color.shaded(0.35)), weight: 0.3)
        figure.oval(side * 2.9, 1.9, 0.32, 0.36, .flat(.white), weight: 0)
        figure.write("#", -side * 0.9, 1.5, size: 0.8, color.shaded(0.6), opacity: 0.8)
    }

    private func paintOnItsBack(on figure: inout Figure) {
        figure.oval(0, 1.4, 3, 1.3, .round(color.lit(0.25)), weight: 0.35)
        figure.lines((0..<4).map { leg in
            let x = Double(leg) * 1.2 - 1.8, kick = sin(clock * 24 + Double(leg) * 2) * 0.6
            return [(x, 2), (x + kick * 0.5, 3.2), (x + kick, 4)]
        }, width: 0.35, color.shaded(0.5))
        figure.lines([-0.3, 0.9].flatMap { x -> [[(Double, Double)]] in [[(x + 1.2, 1.2), (x + 1.8, 1.9)], [(x + 1.2, 1.9), (x + 1.8, 1.2)]] }, width: 0.25, Ink(0x14141E))
    }

    private func paintSplat(at feet: Position, age: Double, with brush: inout Brush) {
        let grown = min(1, age * 9), fade = min(1, max(0, 1.6 - age) * 2.5), color = palette.splat
        let edge = (0..<18).map { step -> (Double, Double) in
            let angle = Double(step) / 18 * 2 * .pi, reach = (step % 2 == 0 ? 4.4 : 2.2) * (1 + 0.25 * sin(Double(step * 5 + roach.id))) * grown
            return (feet.x + cos(angle) * reach, feet.y - 0.8 + sin(angle) * reach * 0.3)
        }
        brush.shape(edge, isSmooth: true, .rings([.init(color.lit(0.35)), .init(color, at: 0.5), .init(color.shaded(0.35), at: 1)]), opacity: fade)
        brush.write("*", x: feet.x, y: feet.y - 0.8, size: 1.4, color.shaded(0.6), opacity: fade)
    }
}
