import Foundation

/// Boxes, menus, and lines of text. Everything that isn't part of the world.
/// Big areas have one flat color, because a fade costs time for every pixel. Thin edges of light and shadow make them look solid.
struct PanelArt {
    let clock: Double

    /// A raised plate with a frame around it and a shadow below.
    func box(left: Double, top: Double, right: Double, bottom: Double, _ color: Ink? = nil, with brush: inout Brush) {
        let frame = color ?? brush.tone.panelEdge
        brush.stamp("box \(right - left) \(bottom - top) \(frame)", left: left - 1, top: top - 1, right: right + 2, bottom: bottom + 1) {
            paintBox(left: left, top: top, right: right, bottom: bottom, frame, with: &$0)
        }
    }

    private func paintBox(left: Double, top: Double, right: Double, bottom: Double, _ frame: Ink, with brush: inout Brush) {
        let tone = brush.tone
        // Only the part of the shadow that sticks out.
        brush.shape([(left + 1, bottom), (right, bottom), (right, top + 1), (right + 1, top + 1.4), (right + 1, bottom + 0.2), (right - 0.2, bottom + 0.75), (left + 1.6, bottom + 0.75)], .flat(tone.shadow, 0.45))
        plate(left - 0.4, top - 0.2, right + 0.4, bottom + 0.2, .flat(frame.shaded(0.25)), with: &brush)
        plate(left, top, right, bottom, .flat(tone.panel.shaded(0.16 * tone.shade)), with: &brush)
        brush.line([(left - 0.2, bottom - 0.6), (left - 0.2, top + 0.45), (left + 1, top - 0.1), (right - 1, top - 0.1)], width: 0.35, frame.lit(0.3))
        brush.box(left: left + 0.2, top: top + 0.5, right: right - 0.2, bottom: top + 2, .down([.init(tone.panel.lit(0.12)), .init(tone.panel.lit(0.12), 0, at: 1)]))
        brush.line([(left + 1.4, top + 0.28), (right - 1.4, top + 0.28)], width: 0.2, .white, opacity: 0.22)
        // The corners are still letters.
        for x in [left + 1, right - 1] {
            for y in [top + 0.6, bottom - 0.6] { brush.write("+", x: x, y: y, size: 0.8, frame, opacity: 0.8) }
        }
    }

    private func plate(_ left: Double, _ top: Double, _ right: Double, _ bottom: Double, _ paint: Paint, with brush: inout Brush) {
        let corner = 1.1
        brush.shape([
            (left + corner, top), (right - corner, top), (right, top + corner / 2), (right, bottom - corner / 2),
            (right - corner, bottom), (left + corner, bottom), (left, bottom - corner / 2), (left, top + corner / 2),
        ], paint)
    }

    /// What is behind menus that fill the screen.
    static func wall(_ tone: Tone) -> Picture {
        var brush = Brush(columns: Camera.columns, rows: Camera.rows, tone: tone)
        brush.box(left: 0, top: 0, right: Camera.columns, bottom: Camera.rows, .down(tone.panel.shaded(0.2 * tone.shade), tone.panel.shaded(0.65 * tone.shade)))
        return brush.picture
    }

    /// A strip along the edge of the screen for bars and keys.
    static func strip(from top: Double, to bottom: Double, with brush: inout Brush) {
        let tone = brush.tone, isAtTop = top < 1, edge = isAtTop ? bottom : top
        brush.box(left: 0, top: top, right: brush.lens.columns, bottom: bottom, .flat(tone.panel))
        brush.box(left: 0, top: bottom - (bottom - top) * 0.3, right: brush.lens.columns, bottom: bottom, .flat(tone.panel.shaded(0.22 * tone.shade)))
        brush.line([(0, top + 0.2), (brush.lens.columns, top + 0.2)], width: 0.2, .white, opacity: 0.15)
        brush.line([(0, edge), (brush.lens.columns, edge)], width: 0.3, tone.panelEdge)
        if isAtTop { brush.box(left: 0, top: bottom + 0.1, right: brush.lens.columns, bottom: bottom + 0.9, .down([.init(tone.shadow, 0.45), .init(tone.shadow, 0, at: 1)])) }
    }

    func paint<Choice>(_ menu: Menu<Choice>, isActive: Bool = true, size: Double = 1.35, with brush: inout Brush) {
        let tone = brush.tone
        for (index, row) in menu.rows.enumerated() {
            let spot = menu.spot(of: index)
            let isHere = index == menu.cursor
            let color = row.isReady ? (isHere ? tone.fire : tone.gray(0.9)) : tone.gray(isHere ? 0.5 : 0.35)
            if isHere {
                if isActive {
                    // A bar of light behind the choice.
                    brush.box(left: spot.x - 2.8, top: spot.y - 0.75 * size / 1.35, right: spot.x + menu.columnWidth - 3, bottom: spot.y + 0.75 * size / 1.35, .across([.init(tone.fire, 0.3), .init(tone.fire, 0, at: 1)]))
                }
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
        // A dark band that fades out to both sides.
        let dark = brush.tone.panel
        brush.box(left: middle - half, top: y - 2, right: middle + half, bottom: y + 3.6, .flat(dark))
        brush.box(left: middle - half - 14, top: y - 2, right: middle - half, bottom: y + 3.6, .across([.init(dark, 0), .init(dark, at: 1)]))
        brush.box(left: middle + half, top: y - 2, right: middle + half + 14, bottom: y + 3.6, .across([.init(dark), .init(dark, 0, at: 1)]))
        for edge in [y - 2, y + 3.6] {
            brush.box(left: middle - half - 14, top: edge - 0.08, right: middle + half + 14, bottom: edge + 0.08, .across([.init(color, 0), .init(color, 0.9, at: 0.5), .init(color, 0, at: 1)]))
        }
        for (across, down, ink) in [(0.22, 0.14, brush.tone.shadow), (0, 0, color)] {
            brush.letters { strokes in
                for (index, code) in letters.enumerated() where code != Brush.space {
                    strokes.put(code, x: middle + (Double(index) - Double(letters.count - 1) / 2) * gap + across, y: y + down, size: 2.3, ink)
                }
            }
        }
        brush.write(line, x: middle, y: y + 2.4, size: 1.1, brush.tone.gray(0.8))
    }

    /// One line with room around it.
    func notice(_ text: String, y: Double, _ color: Ink, with brush: inout Brush) {
        let middle = brush.picture.columns / 2, half = Double(text.count) * 0.6 + 2
        plate(middle - half + 0.4, y - 0.65, middle + half + 0.4, y + 1.25, .flat(brush.tone.shadow, 0.4), with: &brush)
        plate(middle - half - 0.3, y - 1.05, middle + half + 0.3, y + 1.05, .down(color.shaded(0.1), color.shaded(0.6)), with: &brush)
        plate(middle - half, y - 0.9, middle + half, y + 0.9, .down(brush.tone.panel.lit(0.08), brush.tone.panel), with: &brush)
        brush.write(text, x: middle, y: y, size: 1.2, color)
    }

    /// What the keys do, along the bottom.
    func keys(_ keys: [(key: String, name: String)], with brush: inout Brush) {
        guard Buttons.current.areOnKeyboard else { return }
        let y = brush.picture.rows - 0.85
        Self.strip(from: y - 0.95, to: y + 1, with: &brush)
        var left = 2.5
        for (key, name) in keys where key != "H" || Buttons.current == .macKeyboard {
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
