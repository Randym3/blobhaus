import Foundation

/// Boxes, menus, and lines of text. Everything that isn't part of the world.
struct PanelArt {
    let clock: Double

    /// Hides what is behind and draws a frame of letters around it.
    func box(left: Double, top: Double, right: Double, bottom: Double, _ color: Ink? = nil, with brush: inout Brush) {
        brush.fill([Position(x: left, y: top), Position(x: right, y: top), Position(x: right, y: bottom), Position(x: left, y: bottom)])
        let color = color ?? brush.tone.gray(0.55)
        brush.letters { strokes in
            for x in stride(from: left + 1, through: right - 1, by: 1) {
                strokes.put(UInt8(ascii: "="), x: x, y: top, color)
                strokes.put(UInt8(ascii: "="), x: x, y: bottom, color)
            }
            for y in stride(from: top + 0.8, through: bottom - 0.6, by: 0.8) {
                strokes.put(UInt8(ascii: "|"), x: left, y: y, color)
                strokes.put(UInt8(ascii: "|"), x: right, y: y, color)
            }
            for x in [left, right] {
                strokes.put(UInt8(ascii: "+"), x: x, y: top, size: 1.3, color)
                strokes.put(UInt8(ascii: "+"), x: x, y: bottom, size: 1.3, color)
            }
        }
    }

    func paint<Choice>(_ menu: Menu<Choice>, isActive: Bool = true, size: Double = 1.35, with brush: inout Brush) {
        let tone = brush.tone
        for (index, row) in menu.rows.enumerated() {
            let spot = menu.spot(of: index)
            let isHere = index == menu.cursor
            let color = row.isReady ? (isHere ? tone.fire : tone.gray(0.9)) : tone.gray(isHere ? 0.5 : 0.35)
            if isHere {
                let nudge = isActive ? abs(sin(clock * 5)) * 0.6 : 0
                brush.write(">", left: spot.x - 2.2 + nudge, y: spot.y, size: size * 1.1, isActive ? tone.fire : tone.gray(0.5))
            }
            brush.write(row.name, left: spot.x, y: spot.y, size: size, color)
            if !row.detail.isEmpty {
                brush.write(row.detail, left: spot.x + menu.columnWidth - Double(row.detail.count) - 4, y: spot.y, tone.gray(row.isReady ? 0.6 : 0.3))
            }
        }
    }

    /// Slides in from wide apart to close together.
    func title(_ text: String, _ line: String, y: Double, _ color: Ink, age: Double, with brush: inout Brush) {
        let middle = brush.picture.columns / 2
        let letters = Array(text.uppercased().utf8), gap = 3.3 + 3 * exp(-age * 7)
        let half = max(Double(letters.count) * 3.3, Double(line.count) * 1.1) / 2 + 4
        brush.fill([Position(x: middle - half, y: y - 2), Position(x: middle + half, y: y - 2), Position(x: middle + half, y: y + 3.6), Position(x: middle - half, y: y + 3.6)])
        brush.letters { strokes in
            for (index, code) in letters.enumerated() where code != Brush.space {
                strokes.put(code, x: middle + (Double(index) - Double(letters.count - 1) / 2) * gap, y: y, size: 2.3, color)
            }
        }
        brush.write(line, x: middle, y: y + 2.4, size: 1.1, brush.tone.gray(0.8))
    }

    /// One line with room around it.
    func notice(_ text: String, y: Double, _ color: Ink, with brush: inout Brush) {
        let middle = brush.picture.columns / 2, half = Double(text.count) * 0.6 + 2
        brush.fill([Position(x: middle - half, y: y - 0.9), Position(x: middle + half, y: y - 0.9), Position(x: middle + half, y: y + 0.9), Position(x: middle - half, y: y + 0.9)])
        brush.write(text, x: middle, y: y, size: 1.2, color)
    }

    /// What the keys do, along the bottom.
    func keys(_ keys: [(key: String, name: String)], with brush: inout Brush) {
        let y = brush.picture.rows - 0.85, right = brush.picture.columns
        brush.fill([Position(x: 0, y: y - 0.85), Position(x: right, y: y - 0.85), Position(x: right, y: y + 1), Position(x: 0, y: y + 1)])
        var left = 2.5
        for (key, name) in keys {
            brush.write("[\(key)]", left: left, y: y, brush.tone.gray(1))
            brush.write(name, left: left + Double(key.count) + 3, y: y, brush.tone.gray(0.6))
            left += Double(key.count + name.count) + 6
        }
    }

    /// The three bars of the hero.
    func vitals(_ vitals: Vitals, of stats: Stats, left: Double, top: Double, width: Double, with brush: inout Brush) {
        GaugeArt(name: "HP", value: vitals.health, full: stats.health, color: GaugeArt.health, width: width, isBig: true, clock: clock).paint(with: &brush, left: left, y: top)
        GaugeArt(name: "MP", value: vitals.mana, full: stats.mana, color: GaugeArt.mana, width: width + 0.8, isBig: false, clock: clock).paint(with: &brush, left: left, y: top + 2.2)
        GaugeArt(name: "EN", value: vitals.energy, full: Stats.energy, color: GaugeArt.energy, width: width + 0.8, isBig: false, clock: clock).paint(with: &brush, left: left, y: top + 3.9)
    }
}
