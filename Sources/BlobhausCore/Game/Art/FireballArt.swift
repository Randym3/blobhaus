import Foundation

/// A burning ball with a tail of flames that streams out behind it.
struct FireballArt {
    let clock: Double
    var size = 1.0

    /// `back` points to where it came from.
    func paint(with brush: inout Brush, x: Double, y: Double, up: Double, back: Heading) {
        let side = back.turned(by: .pi / 2)
        brush.glow(x: x, y: y, up: up, radius: 22 * size, Ink(0xF2701D), 0.75)
        for (color, length, wide) in [(Ink(0xD8401A), 13.0, 2.9), (Ink(0xFF9A2E), 9.4, 2.2), (Ink(0xFFE58A), 5.4, 1.4)] {
            /// Sideways, with a wave that runs toward the end of the tail.
            func edge(_ share: Double, _ off: Double) -> (Double, Double) {
                let wave = sin(clock * 26 - share * 6 + length) * share * 0.9
                let along = share * length * size, across = (off * wide * (1 - share * share) + wave) * size
                return (x + back.x * along + side.x * across, y - up / 2 + (back.y * along + side.y * across) / 2)
            }
            brush.shape([
                (x - back.x * wide * size, y - up / 2 - back.y * wide * size / 2), edge(0, 1), edge(0.3, 1.05), edge(0.62, 0.75), edge(1, 0), edge(0.62, -0.75), edge(0.3, -1.05), edge(0, -1),
            ], isSmooth: true, .flat(color))
        }
        brush.write("@", x: x, y: y, up: up, size: 1.7 * size, .white)
    }
}
