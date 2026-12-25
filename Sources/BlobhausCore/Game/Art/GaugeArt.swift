import Foundation

/// A bar made of characters that is easy to read in the middle of a fight.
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

    static let health = Ink(0xFF3030), focus = Ink(0x5AA0F0), growth = Ink(0x7CD09A)

    private var share: Double { full > 0 ? min(1, max(0, value / full)) : 0 }

    /// `y` is the middle line.
    func paint(with pen: inout Pen, left: Double, y: Double) {
        let size = isBig ? 1.3 : 1, half = isBig ? 1.05 : 0.6
        let start = left + (name.isEmpty ? 0 : Double(name.count) * size + 0.8), cells = Int(width / size)
        pen.shade(left: left - 0.4, top: y - half, right: start + width + 2.4 * size, bottom: y + half, to: 0.08)
        pen.write(name, left: left, y: y, size: size, color)
        pen.write("[", left: start, y: y, size: size, pen.tone.gray(0.8))
        pen.write("]", left: start + (Double(cells) + 1) * size, y: y, size: size, pen.tone.gray(0.8))
        // Below a quarter it beats like a heart.
        let isLow = share < 0.25 && color == Self.health, beat = isLow ? 0.55 + 0.45 * abs(sin(clock * 6)) : 1
        let filled = Double(cells) * share, text = showsNumbers ? Array(" \(Int(value.rounded(.up)))/\(Int(full)) ".utf8) : [], first = (cells - text.count) / 2
        for cell in 0..<cells {
            let x = start + (Double(cell) + 1.5) * size, part = filled - Double(cell)
            if cell >= first, cell < first + text.count {
                pen.put(text[cell - first], x: x, y: y, size: size, .white)
            } else if part >= 0.75 || (cell == 0 && share > 0) {
                pen.put(UInt8(ascii: "#"), x: x, y: y, size: size, color, opacity: beat)
                // Twice, a little apart, makes it nearly solid.
                if isBig { pen.put(UInt8(ascii: "="), x: x, y: y, size: size, color, opacity: beat) }
            } else {
                pen.put(UInt8(ascii: part >= 0.25 ? "+" : "."), x: x, y: y, size: size, color.dimmed(to: part >= 0.25 ? 0.9 : 0.4))
            }
        }
    }
}
