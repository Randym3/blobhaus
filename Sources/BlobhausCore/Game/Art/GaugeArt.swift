import Foundation

/// A bar that is easy to read in the middle of a fight. Both games use it.
struct GaugeArt {
    let name: String
    let value: Double
    let full: Double
    let color: Ink
    /// Of the bar without its name, in columns.
    let width: Double
    let isBig: Bool
    let clock: Double
    var showsNumbers = true

    static let health = Ink(0xFF3B3B), mana = Ink(0x4DA3FF), energy = Ink(0xFFD23F)

    private var share: Double { full > 0 ? min(1, max(0, value / full)) : 0 }
    private var height: Double { isBig ? 1.9 : 1.2 }

    /// `y` is the middle line.
    func paint(with brush: inout Brush, left: Double, y: Double) {
        brush.with(colorfulness: color == Self.health ? Calm.alarms : Calm.things) { paintBar(with: &$0, left: left, y: y) }
    }

    private func paintBar(with brush: inout Brush, left: Double, y: Double) {
        let tone = brush.tone, letterSize = isBig ? 1.4 : 1
        brush.writeBold(name, x: left + Double(name.count - 1) / 2 * letterSize, y: y, size: letterSize, tone.tint(color), on: tone.panel)
        let start = left + Double(name.count) * letterSize + 1.2, end = start + width, half = height / 2
        // A dark groove in a light frame.
        brush.stamp("gauge \(width) \(height) \(color)", left: start - 1, top: y - half - 1, right: end + 1, bottom: y + half + 1) { brush in
            bar(from: start - 0.35, to: end + 0.35, y, half + 0.18, .down(Ink(0xAEB6CC), Ink(0x4A5168)), with: &brush)
            bar(from: start - 0.1, to: end + 0.1, y, half + 0.05, .flat(Ink(0x0A0B12)), with: &brush)
            bar(from: start, to: end, y, half, .down(color.shaded(0.86), color.shaded(0.72)), with: &brush)
        }
        // Below a quarter it beats like a heart.
        let isLow = share < 0.25 && color == Self.health, beat = isLow ? 0.25 * abs(sin(clock * 6)) : 0
        if share > 0 {
            let reach = start + max(0.5, width * share)
            bar(from: start, to: reach, y, half, .down([.init(color.lit(0.3 + beat)), .init(color.lit(beat), at: 0.45), .init(color.shaded(0.4), at: 1)]), with: &brush)
            // Light along the top, like on glass.
            brush.box(left: start + 0.3, top: y - half * 0.72, right: max(start + 0.3, reach - 0.3), bottom: y - half * 0.3, .flat(.white, 0.32))
        }
        let marks = stride(from: 0.1, to: 0.95, by: 0.1).map { share in
            [Position(x: start + width * share, y: y + half * 0.35), Position(x: start + width * share, y: y + half)]
        }
        brush.lines(marks, width: 0.14, Ink(0x05060F), opacity: 0.55)
        guard showsNumbers else { return }
        brush.writeBold("\(Int(value.rounded(.up)))/\(Int(full))", x: (start + end) / 2, y: y, size: isBig ? 1.35 : 0.98, .white)
    }

    private func bar(from left: Double, to right: Double, _ y: Double, _ half: Double, _ paint: Paint, with brush: inout Brush) {
        // Corners cut off, but never past the middle.
        let corner = min(0.45, (right - left) / 2)
        brush.shape([
            (left + corner, y - half), (right - corner, y - half), (right, y - half + corner / 2), (right, y + half - corner / 2),
            (right - corner, y + half), (left + corner, y + half), (left, y + half - corner / 2), (left, y - half + corner / 2),
        ], paint)
    }
}
