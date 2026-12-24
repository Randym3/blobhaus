import Foundation

/// The pictures behind the story. Whatever stands still is painted once, and the light is painted every time.
enum SetArt {
    /// Where the light on the mountain is, in the pictures that show it from home.
    static let farLight = Position(x: 101, y: 9.4)

    private static let columns = Camera.columns, rows = Camera.rows

    /// Painted when it is first needed, and then kept.
    private struct Still {
        let night: Picture, day: Picture

        init(_ paint: (inout Brush) -> Void) {
            func painted(_ lighting: Lighting) -> Picture {
                var brush = Brush(columns: columns, rows: rows, tone: .of(lighting))
                brush.colorfulness = Calm.places
                paint(&brush)
                return brush.picture
            }
            night = painted(.night)
            day = painted(.day)
        }

        func of(_ tone: Tone) -> Picture { tone.name == Tone.of(.night).name ? night : day }
    }

    private static let window = Still(paintWindow)
    private static let desk = Still(paintDesk)
    private static let litWindow = Still(paintOldHouse)
    private static let water = Still(paintSea)
    private static let mirror = Still(paintRoundRoom)
    private static let below = Still(paintLand)
    private static let hills = Still { paintNight(with: &$0) }

    static func backdrop(of set: Cinematic.StageSet, _ tone: Tone) -> (picture: Picture, name: String)? {
        switch set {
        case .workroom, .place, .dark: return nil
        case .window, .sill: return (window.of(tone), "story window \(tone.name)")
        case .desk: return (desk.of(tone), "story desk \(tone.name)")
        case .litWindow: return (litWindow.of(tone), "story old house \(tone.name)")
        case .water: return (water.of(tone), "story water \(tone.name)")
        case .mirror: return (mirror.of(tone), "story mirror \(tone.name)")
        case .below: return (below.of(tone), "story below \(tone.name)")
        }
    }

    static func titleBackdrop(_ tone: Tone) -> (picture: Picture, name: String) { (hills.of(tone), "title \(tone.name)") }

    // MARK: Night, a mountain, and hills

    /// The story always happens at night, also in the light room. Its light wouldn't show otherwise.
    static let skyTop = Ink(0x0A0C16), skyLow = Ink(0x343A4E), stone = Ink(0x2C303E), black = Ink(0x07080D)

    private static func paintNight(horizon: Double = 30, with brush: inout Brush) {
        var dice = Dice(seed: 41)
        brush.box(left: 0, top: 0, right: columns, bottom: rows, .down([.init(skyTop), .init(skyLow, at: 0.62), .init(skyLow, at: 1)]))
        brush.letters { strokes in
            for _ in 0..<130 {
                strokes.put(Array(".'.*+.".utf8).randomElement(using: &dice)!, x: .random(in: 0...columns, using: &dice), y: .random(in: 0.5...horizon - 12, using: &dice), size: .random(in: 0.5...0.95, using: &dice), Ink(0xE6EAF6), opacity: .random(in: 0.2...0.7, using: &dice))
            }
        }
        // The mountain. Light from the moon falls on its left side.
        let peak = farLight, foot = horizon + 1
        brush.shape([(peak.x - 44, foot), (peak.x - 27, 21), (peak.x - 19, 19.6), (peak.x - 8, 13), (peak.x - 1.5, peak.y + 0.6), (peak.x + 2, peak.y + 0.5), (peak.x + 9, 14.6), (peak.x + 17, 17), (peak.x + 31, 24), (peak.x + 46, foot)], .down(Ink(0x5A6076), Ink(0x2C3040)))
        brush.shape([(peak.x + 2, peak.y + 0.5), (peak.x + 9, 14.6), (peak.x + 17, 17), (peak.x + 31, 24), (peak.x + 46, foot), (peak.x + 4, foot), (peak.x + 7, 22), (peak.x - 1, 16.5), (peak.x + 1.4, 13)], .down(Ink(0x333848), Ink(0x1E212D)))
        brush.line([(peak.x - 27, 21), (peak.x - 19, 19.6), (peak.x - 8, 13), (peak.x - 1.5, peak.y + 0.6)], width: 0.35, Ink(0xB4BCD4), opacity: 0.5)
        for layer in 0..<3 {
            let share = Double(layer) / 2, base = horizon - (horizon - 9) / 4 + share * 5.5, color = Ink(0x2E3342).mixed(with: Ink(0x12141D), share)
            let ridge = stride(from: -4.0, through: columns + 4, by: 4).map { x -> (Double, Double) in
                (x, base - sin(x * 0.05 + share * 5) * 1.5 - sin(x * 0.13 + share * 9) * 0.7)
            }
            brush.shape(ridge + [(columns + 4, rows), (-4, rows)], .down(color.lit(0.08), color.shaded(0.35)))
            brush.line(ridge, isSmooth: true, width: 0.3, Ink(0x9AA4C0), opacity: 0.25 - share * 0.08)
            brush.letters { strokes in
                for _ in 0..<40 {
                    let x = Double.random(in: 0...columns, using: &dice)
                    strokes.put(Array("^|&%".utf8).randomElement(using: &dice)!, x: x, y: base + .random(in: 0.6...3, using: &dice), size: 0.9 + share * 0.5, color.lit(0.3), opacity: 0.6)
                }
            }
        }
    }

    // MARK: At home

    /// The big window from inside. The night is behind it.
    private static func paintWindow(with brush: inout Brush) {
        paintNight(horizon: 29, with: &brush)
        let wall = Ink(0x232631), frame = Ink(0x5E6478), left = 30.0, right = 122.0, top = 3.6, bottom = 30.0
        for (a, b, c, d) in [(0.0, 0.0, columns, top), (0, bottom, columns, rows), (0, top, left, bottom), (right, top, columns, bottom)] {
            brush.box(left: a, top: b, right: c, bottom: d, .flat(wall))
        }
        // Boards on the wall.
        brush.lines((0..<12).map { row in [Position(x: 0, y: 2 + Double(row) * 4), Position(x: columns, y: 2 + Double(row) * 4)] }.filter { $0[0].y < top || $0[0].y > bottom + 3 }, width: 0.3, wall.shaded(0.5))
        for (x, y) in stride(from: 2.0, to: bottom, by: 4).flatMap({ y in [(left / 2, y), ((right + columns) / 2, y)] }) {
            let half = 14.2
            brush.line([(x - half, y), (x + half, y)], width: 0.3, wall.shaded(0.5))
        }
        for (a, b, c, d) in [(left - 2, top - 1, right + 2, top + 0.6), (left - 2, top, left + 0.6, bottom), (right - 0.6, top, right + 2, bottom), (74.8, top, 77.2, bottom), (left, 16.2, right, 17.1)] {
            brush.box(left: a, top: b, right: c, bottom: d, .solid(frame))
        }
        brush.box(left: left - 5, top: bottom - 0.3, right: right + 5, bottom: bottom + 1.6, .solid(frame.lit(0.15)))
        brush.box(left: left - 4, top: bottom + 1.6, right: right + 4, bottom: bottom + 3, .down([.init(black, 0.6), .init(black, 0, at: 1)]))
    }

    /// Mochi's desk: an empty wall, wood, and a laptop that sleeps.
    private static func paintDesk(with brush: inout Brush) {
        let wall = Ink(0x20232D), wood = Ink(0x565161)
        brush.box(left: 0, top: 0, right: columns, bottom: 26, .down(wall.shaded(0.5), wall))
        for row in 0..<7 {
            for column in 0..<8 {
                let left = Double(column) * 20 + (row % 2 == 0 ? -4 : -14), top = Double(row) * 3.8
                brush.line([(left, top), (left + 19, top), (left + 19, top + 3.4)], width: 0.25, wall.lit(0.1), opacity: 0.6)
            }
        }
        brush.box(left: 0, top: 24.4, right: columns, bottom: rows, .down(wood.shaded(0.25), wood.shaded(0.6)))
        brush.line([(0, 24.4), (columns, 24.4)], width: 0.4, wood.lit(0.3))
        brush.lines((0..<4).map { row in [Position(x: 0, y: 27.6 + Double(row) * 3), Position(x: columns, y: 27.4 + Double(row) * 3)] }, width: 0.25, wood.shaded(0.6), opacity: 0.8)
        // The board with everybody's slips, out of reach.
        brush.box(left: 84, top: 3.6, right: 142, bottom: 17, .solid(Ink(0x4A4552)))
        brush.box(left: 85.4, top: 4.3, right: 140.6, bottom: 16.3, .flat(Ink(0x2B2833)))
        for (index, spot) in [(88.0, 5.4), (102, 6.2), (116, 5.2), (129, 6), (90, 11), (103, 11.6), (117, 10.8)].enumerated() {
            brush.box(left: spot.0, top: spot.1, right: spot.0 + 10, bottom: spot.1 + 4, .solid(Ink(0xA8A6A0)))
            brush.lines((0..<3).map { row in [Position(x: spot.0 + 1, y: spot.1 + 1 + Double(row) * 0.9), Position(x: spot.0 + 8.6 - Double((index + row) % 3) * 2, y: spot.1 + 1 + Double(row) * 0.9)] }, width: 0.3, Ink(0x3A3A44))
        }
        // The lamp, without its light.
        brush.shadow(x: 34, y: 30.6, halfWidth: 9)
        brush.figure(at: Position(x: 34, y: 30.4)) { figure in
            let metal = Ink(0x8A90A4)
            figure.oval(0, 0.9, 6.4, 1.8, .solid(metal))
            figure.bar([(0, 1.4), (-5, 16), (6, 30)], isSmooth: false, width: 1.1, metal)
            figure.oval(-5, 16, 1.3, 1.3, .round(metal))
            figure.shape([(3.4, 33), (8.6, 33.8), (16, 25), (4.6, 22)], .solid(metal.lit(0.1)))
        }
    }

    // MARK: On the road

    /// The house with the one lit window.
    private static func paintOldHouse(with brush: inout Brush) {
        let wall = Ink(0x1E2029)
        brush.box(left: 0, top: 0, right: columns, bottom: rows, .down(wall.shaded(0.3), wall.shaded(0.6)))
        var dice = Dice(seed: 3)
        for row in 0..<16 {
            for column in 0..<13 {
                let left = Double(column) * 12 - (row % 2 == 0 ? 0 : 6), top = Double(row) * 2.4
                brush.box(left: left + 0.3, top: top + 0.12, right: left + 11.7, bottom: top + 2.28, .solid(wall.lit(.random(in: 0.02...0.1, using: &dice))), opacity: 0.8)
            }
        }
        for x in [12.0, 116] {
            brush.box(left: x - 1, top: 8.6, right: x + 23, bottom: 25.4, .solid(Ink(0x3C404E)))
            brush.box(left: x, top: 9.2, right: x + 22, bottom: 24.8, .flat(black))
            brush.lines([[Position(x: x + 11, y: 9.2), Position(x: x + 11, y: 24.8)], [Position(x: x, y: 17), Position(x: x + 22, y: 17)]], width: 1, Ink(0x3C404E))
            brush.line([(x + 3, 21), (x + 9, 12)], width: 0.3, .white, opacity: 0.12)
        }
    }

    /// Water that looks like nothing, and two shores.
    private static func paintSea(with brush: inout Brush) {
        paintNight(horizon: 17, with: &brush)
        brush.box(left: 0, top: 18.6, right: columns, bottom: rows, .down([.init(Ink(0x1A1D29)), .init(black, at: 0.5), .init(black, at: 1)]))
        brush.line([(0, 18.6), (columns, 18.6)], width: 0.25, Ink(0x8A94B0), opacity: 0.4)
        let earth = Ink(0x2C2F3A)
        brush.shape([(-2, 28.6), (12, 28.9), (22, 29.8), (26, 31.6), (22, 34), (10, 36.4), (-2, 37)], isSmooth: true, .down(earth.lit(0.16), earth.shaded(0.4)))
        brush.shape([(152, 28.4), (138, 28.8), (128, 29.8), (123, 31.6), (128, 34), (140, 36.4), (152, 37)], isSmooth: true, .down(earth.lit(0.16), earth.shaded(0.4)))
        for x in [24.0, 126] {
            brush.figure(at: Position(x: x, y: 31.4)) { $0.bar([(0, 0), (0, 7)], width: 1, Ink(0x6A6470)) }
            brush.figure(at: Position(x: x, y: 34)) { $0.bar([(0, 0), (0, 7)], width: 1, Ink(0x7A7480)) }
        }
    }

    // MARK: On the mountain

    static let glass = (middle: Position(x: 75, y: 16.6), radius: 28.0)

    /// The round room, and the mirror that fills it.
    private static func paintRoundRoom(with brush: inout Brush) {
        paintNight(horizon: 44, with: &brush)
        // Only the sky shows between the pillars.
        brush.box(left: 0, top: 27, right: columns, bottom: rows, .down(stone.lit(0.05), black))
        for x in [4.0, 26, 124, 146] {
            brush.box(left: x - 4, top: 0, right: x + 4, bottom: 30, .across([.init(stone.lit(0.2)), .init(stone, at: 0.4), .init(stone.shaded(0.6), at: 1)]))
            brush.box(left: x - 5.4, top: 28.6, right: x + 5.4, bottom: 30.6, .solid(stone.lit(0.12)))
        }
        brush.box(left: 0, top: 0, right: columns, bottom: 2.4, .solid(stone))
        for ring in 0..<4 { brush.line(ovalPoints(x: 75, y: 35, halfWidth: 30 + Double(ring) * 16, halfHeight: 3 + Double(ring) * 1.9), isSmooth: true, isClosed: true, width: 0.35, stone.lit(0.25), opacity: 0.4) }
        let x = glass.middle.x, y = glass.middle.y, frame = Ink(0x8E8676)
        brush.shadow(x: x, y: 31.4, halfWidth: 24)
        for side in [-1.0, 1] { brush.shape([(x + side * 13, 26), (x + side * 18, 26), (x + side * 23, 31.6), (x + side * 16, 31.6)], .solid(frame.shaded(0.4))) }
        brush.shape(circle(1.12), isSmooth: true, .solid(frame))
        brush.shape(circle(1.03), isSmooth: true, .solid(frame.shaded(0.5)))
        brush.shape(circle(1), isSmooth: true, .down(Ink(0x59617A), Ink(0x1A1D2A)))
        // Old glass, put together from pieces.
        for path in [[(-0.98, 0.1), (-0.3, -0.2), (0.2, -0.95)], [(-0.3, -0.2), (0.1, 0.3), (0.95, 0.15)], [(0.1, 0.3), (-0.2, 0.98)]] {
            brush.line(path.map { (x + $0.0 * glass.radius, y + $0.1 * glass.radius / 2) }, width: 0.2, Ink(0xC8D0E4), opacity: 0.3)
        }
        brush.shape([(-0.62, -0.62), (-0.42, -0.78), (0.32, 0.72), (0.06, 0.88)].map { (x + $0.0 * glass.radius, y + $0.1 * glass.radius / 2) }, .flat(.white, 0.05))
        func circle(_ share: Double) -> [(Double, Double)] {
            (0..<40).map { step in
                let angle: Double = Double(step) / 40 * 2 * .pi, reach: Double = glass.radius * share
                return (glass.middle.x + cos(angle) * reach, glass.middle.y + sin(angle) * reach / 2)
            }
        }
    }

    /// Where home is, seen from the mountain.
    static let crumb = Position(x: 70, y: 8.8)

    /// The whole way at once: caves, water, woods, fields, and the edge of what Mochi knew.
    private static func paintLand(with brush: inout Brush) {
        var dice = Dice(seed: 19)
        brush.box(left: 0, top: 0, right: columns, bottom: rows, .down([.init(skyTop), .init(skyLow, at: 0.2), .init(black, at: 0.24), .init(black, at: 1)]))
        brush.letters { strokes in
            for _ in 0..<60 { strokes.put(Array(".'*".utf8).randomElement(using: &dice)!, x: .random(in: 0...columns, using: &dice), y: .random(in: 0.3...6.4, using: &dice), size: 0.7, Ink(0xE6EAF6), opacity: .random(in: 0.2...0.6, using: &dice)) }
        }
        // Each band is nearer, wider, and rougher than the last.
        let bands: [(y: Double, color: Ink, letters: String, count: Int)] = [(8.2, Ink(0x262A36), "..,'", 120), (12.4, Ink(0x1E232B), "^^&^", 210), (18, Ink(0x0D1019), "", 0), (24.6, Ink(0x232029), "/\\^", 90)]
        for (index, band) in bands.enumerated() {
            let ridge = stride(from: -4.0, through: columns + 4, by: 3).map { x -> (Double, Double) in
                let swell: Double = sin(x * 0.07 + Double(index) * 2)
                return (x, band.y + swell * 0.35 * Double(index + 1))
            }
            brush.shape(ridge + [(columns + 4, rows), (-4, rows)], .down(band.color.lit(0.12), band.color.shaded(0.3)))
            brush.line(ridge, isSmooth: true, width: 0.25, Ink(0x9AA4C0), opacity: 0.2)
            let until = index + 1 < bands.count ? bands[index + 1].y : 33
            brush.letters { strokes in
                for _ in 0..<band.count {
                    let y = Double.random(in: band.y + 0.7...until, using: &dice)
                    strokes.put(Array(band.letters.utf8).randomElement(using: &dice)!, x: .random(in: 0...columns, using: &dice), y: y, size: 0.4 + y * 0.045, band.color.lit(0.35), opacity: 0.7)
                }
            }
        }
        // The road, back and forth.
        brush.line([(70, 9), (77, 10.6), (64, 12.6), (82, 15), (70, 18)], isSmooth: true, width: 0.35, Ink(0xB0AAA0), opacity: 0.5)
        brush.line([(68, 24.8), (84, 27), (66, 30), (78, 34)], isSmooth: true, width: 0.8, Ink(0xB0AAA0), opacity: 0.4)
        // The edge Mochi stands on.
        brush.shape([(38, 46), (44, 35.4), (56, 33.6), (76, 33), (94, 33.8), (106, 35.6), (112, 46)], .down(stone.lit(0.14), stone.shaded(0.5)))
        brush.line([(44, 35.4), (56, 33.6), (76, 33), (94, 33.8), (106, 35.6)], width: 0.4, Ink(0xB4BCD4), opacity: 0.5)
    }
}
