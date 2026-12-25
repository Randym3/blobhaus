import Foundation

/// Menus, announcements, and lines of text. Everything that isn't part of the world.
struct PanelArt {
    let clock: Double

    func paint<Choice>(_ menu: Menu<Choice>, isActive: Bool = true, size: Double = 1.35, with pen: inout Pen) {
        let tone = pen.tone
        for (index, row) in menu.rows.enumerated() {
            let spot = menu.spot(of: index)
            let isHere = index == menu.cursor
            let color = row.isReady ? (isHere ? tone.fire : tone.gray(0.9)) : tone.gray(isHere ? 0.5 : 0.35)
            if isHere {
                let nudge = isActive ? abs(sin(clock * 5)) * 0.6 : 0
                pen.write(">", left: spot.x - 2.4 + nudge, y: spot.y, size: size * 1.1, isActive ? tone.fire : tone.gray(0.5))
            }
            pen.write(row.name, left: spot.x, y: spot.y, size: size, color)
            guard !row.detail.isEmpty else { continue }
            let right = spot.x + menu.columnWidth - Double(row.detail.count) - 4, end = spot.x + Double(row.name.count) * size + 1
            // Dots lead the eye across.
            for x in stride(from: (end / 2).rounded(.up) * 2, to: right - 1, by: 2) { pen.put(UInt8(ascii: "."), x: x, y: spot.y, tone.gray(isHere ? 0.5 : 0.2)) }
            pen.write(row.detail, left: right, y: spot.y, isHere && row.isReady ? tone.fire : tone.gray(row.isReady ? 0.65 : 0.3))
        }
    }

    /// Slides in from wide apart to close together.
    func title(_ text: String, _ line: String, y: Double, _ color: Ink, age: Double, with pen: inout Pen) {
        let middle = Eye.columns / 2, letters = Array(text.uppercased().utf8), gap = 3 + 3 * exp(-age * 7), fade = min(1, age * 5)
        let half = max(Double(letters.count) * 3, Double(line.count) * 1.1) / 2 + 5
        pen.shade(left: middle - half, top: y - 2, right: middle + half, bottom: y + 3.6, to: 1 - 0.9 * fade)
        for x in stride(from: -half, through: half, by: 1) {
            let strength = (1 - abs(x) / half) * fade
            for edge in [y - 2, y + 3.6] { pen.put(UInt8(ascii: "-"), x: middle + x, y: edge, color, opacity: strength) }
        }
        for (index, code) in letters.enumerated() {
            pen.put(code, x: middle + (Double(index) - Double(letters.count - 1) / 2) * gap, y: y, size: 2.6, color, opacity: fade)
        }
        pen.write(line, x: middle, y: y + 2.4, size: 1.1, pen.tone.gray(0.85), opacity: fade)
    }

    /// One line with room around it.
    func notice(_ text: String, y: Double, _ color: Ink, with pen: inout Pen) {
        let half = Double(text.count) * 0.6 + 2.5, middle = Eye.columns / 2
        pen.shade(left: middle - half, top: y - 1, right: middle + half, bottom: y + 1, to: 0.08)
        pen.write("[", x: middle - half + 0.6, y: y, size: 1.2, pen.tone.gray(0.6))
        pen.write("]", x: middle + half - 0.6, y: y, size: 1.2, pen.tone.gray(0.6))
        pen.write(text, x: middle, y: y, size: 1.2, color)
    }

    /// What the keys do, along the bottom.
    func keys(_ keys: [(key: String, name: String)], with pen: inout Pen) {
        guard Buttons.current.areOnKeyboard else { return }
        let y = Eye.rows - 0.9
        pen.shade(left: 0, top: y - 0.8, right: Eye.columns, bottom: Eye.rows, to: 0.15)
        var left = 2.0
        for (key, name) in keys where key != "H" || Buttons.current == .macKeyboard {
            pen.write("[\(key)]", left: left, y: y, pen.tone.gray(1))
            pen.write(name, left: left + Double(key.count) + 3, y: y, pen.tone.gray(0.6))
            left += Double(key.count + name.count) + 6
        }
    }
}
