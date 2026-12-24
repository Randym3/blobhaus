import Foundation

/// A blue bubble around whoever has a shield. Its rim loses pieces as it wears down.
struct ShieldArt {
    let foe: Foe
    let clock: Double

    func paint(with brush: inout Brush, at feet: Position) {
        let radius = foe.radius(at: clock) + 3, share = foe.shield.left / foe.shield.full
        let isHit = clock - foe.shield.hurtAt < 0.1, color = brush.tone.shield
        brush.figure(at: feet) { figure in
            let middle = radius * 0.85
            for (reach, width, share) in [(0.93, 2.4, 0.1), (0.97, 1.2, 0.16)] {
                figure.line(ovalPoints(x: 0, y: middle, halfWidth: radius * reach, halfHeight: radius * reach), isSmooth: true, isClosed: true, width: width, color, opacity: isHit ? share * 2.4 : share)
            }
            // Ten pieces with even gaps.
            let left = Int((share * 10).rounded(.up)), standing: [Int] = (0..<10).filter { $0 * 7 % 10 < left }
            let pieces = standing.map { piece -> [(Double, Double)] in
                (0...3).map { step in
                    let angle: Double = (Double(piece) + Double(step) * 0.29) * Double.pi / 5
                    return (cos(angle) * radius, middle + sin(angle) * radius)
                }
            }
            figure.lines(pieces, isSmooth: true, width: isHit ? 1 : 0.6, isHit ? .white : color)
            figure.line((0...4).map { step in
                let angle = 2.0 + Double(step) * 0.2
                return (cos(angle) * radius * 0.86, middle + sin(angle) * radius * 0.86)
            }, isSmooth: true, width: 0.7, .white, opacity: 0.45)
        }
    }
}
