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
        let tone = brush.tone
        let letterSize = isBig ? 1.4 : 1
        brush.write(name, left: left, y: y, size: letterSize, tone.tint(color))
        let start = left + Double(name.count) * letterSize + 1.2, end = start + width
        box(from: start, to: end, y, tone.tint(color, 0.17), with: &brush)
        // Below a quarter it beats like a heart.
        let isLow = share < 0.25 && color == Self.health
        let beat = isLow ? 0.6 + 0.4 * abs(sin(clock * 6)) : 0.75
        if share > 0 { box(from: start, to: start + width * share, y, tone.tint(color, beat), with: &brush) }
        brush.letters { strokes in
            // Letters on top, so that it is still made of text.
            for x in stride(from: start + 0.5, to: end, by: 1) {
                let isFilled = x - start < width * share
                strokes.put(UInt8(ascii: isFilled ? "/" : "."), x: x, y: y, size: isBig ? 1.5 : 1.05, tone.tint(color, isFilled ? 1 : 0.35))
            }
            for side in [start - 0.4, end + 0.4] {
                strokes.put(UInt8(ascii: side < start ? "[" : "]"), x: side, y: y, size: isBig ? 1.9 : 1.3, tone.gray(0.9))
            }
        }
        guard showsNumbers else { return }
        let text = "\(Int(value.rounded(.up)))/\(Int(full))"
        let size = isBig ? 1.3 : 0.95, half = Double(text.count) * size / 2 + 0.6
        box(from: (start + end) / 2 - half, to: (start + end) / 2 + half, y, tone.background, height: height * 0.86, with: &brush)
        brush.write(text, x: (start + end) / 2, y: y, size: size, tone.gray(1))
    }

    private func box(from left: Double, to right: Double, _ y: Double, _ color: Ink, height: Double? = nil, with brush: inout Brush) {
        let half = (height ?? self.height) / 2
        brush.fill([Position(x: left, y: y - half), Position(x: right, y: y - half), Position(x: right, y: y + half), Position(x: left, y: y + half)], color)
    }
}
