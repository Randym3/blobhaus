import Foundation

/// One moment of a scene: the set, the light that moves in it, whoever is there, and the words underneath.
struct StoryPainter {
    let projector: Projector
    let heroClass: HeroClass?

    /// Black bars, like at the movies. The words are on the lower one.
    static let picture = 2.6...35.6
    /// What the zoomed places show of themselves, in cells of the place.
    private static let walkable = Position(x: 75, y: 27)

    private var clock: Double { projector.clock }
    private var age: Double { projector.shotAge }
    private var signal: Double { projector.signal }
    private var shot: Cinematic.Shot { projector.shot }

    func paint(on scene: inout Adventure.Scene) {
        switch shot.set {
        case .workroom: paintWorkroom(on: &scene)
        case .place(let place): paintPlace(place, on: &scene)
        case .dark: scene.look(at: Self.nothing, named: "nothing")
        default:
            if let still = SetArt.backdrop(of: shot.set, scene.tone) { scene.look(at: still.picture, named: still.name) }
        }
        paintSet(with: &scene.world)
        if shot.set != .workroom { paintCast(with: &scene.world) }
        if shot.set == .dark { paintLastLight(with: &scene.world) }
        if projector.darkness > 0 { scene.display.box(left: 0, top: 0, right: Camera.columns, bottom: Camera.rows, .flat(SetArt.black, projector.darkness)) }
        paintWords(with: &scene.display)
    }

    private static let nothing = Picture(columns: Camera.columns, rows: Camera.rows, background: SetArt.black)

    // MARK: Sets that belong to the game

    private func paintWorkroom(on scene: inout Adventure.Scene) {
        guard let room = projector.room else { return }
        let frame = room.painted()
        scene.look(at: frame.backdrop, named: frame.backdropName)
        frame.front.marks.forEach { scene.world.add($0) }
    }

    /// Glides along slowly, so that nothing on screen is ever quite still.
    private func paintPlace(_ place: Place, on scene: inout Adventure.Scene) {
        let scenery = Scenery.of(place, .night)
        let slide = 6 * (1 - exp(-age / 9)), middle = Position(x: Self.walkable.x - 3 + slide, y: Self.walkable.y)
        let offset = Position(x: Camera.columns / 2 - middle.x * Camera.zoom, y: Camera.rows / 2 - middle.y * Camera.zoom)
        scene.look(at: scenery.backdrop, named: scenery.name, offset: offset, zoom: Camera.zoom)
        let passers = shot.cast.map { $0.position(at: age) }
        scene.world.with(colorfulness: Calm.places) { scenery.paintMovingParts(with: &$0, clock: clock, passers: passers, lastRow: Self.picture.upperBound) }
        // A campfire where Mochi rests with somebody.
        if projector.cinematic.track == .camp {
            let fire = Position(x: 75, y: 29.6)
            scene.world.with(colorfulness: Calm.lamplight) { brush in
                brush.glow(x: fire.x, y: fire.y, up: 3, radius: 28, brush.tone.ember, 0.55 + sin(clock * 9) * 0.05)
                FlameArt(clock: clock, size: 0.8).paint(with: &brush, x: fire.x, y: fire.y)
            }
        }
    }

    // MARK: Sets of the story

    private func paintSet(with brush: inout Brush) {
        brush.with(colorfulness: Calm.lamplight) { brush in
            switch shot.set {
            case .workroom, .place, .dark: break
            case .window: paintNightWindow(isHome: false, with: &brush)
            case .sill: paintNightWindow(isHome: true, with: &brush)
            case .desk(let slip): paintDesk(slip: slip, with: &brush)
            case .litWindow: paintLitWindow(with: &brush)
            case .water(let bridge): paintWater(bridge, with: &brush)
            case .mirror: paintMirror(with: &brush)
            case .below(let othersShow): paintBelow(othersShow: othersShow, with: &brush)
            }
        }
    }

    /// A far light: small and warm, with four rays.
    static func paintStar(at spot: Position, _ brightness: Double, size: Double = 1, with brush: inout Brush) {
        guard brightness > 0.02 else { return }
        let warm = Ink(0xFFD98A)
        brush.glow(x: spot.x, y: spot.y, radius: 13 * size, brush.tone.ember, 0.75 * brightness)
        for (across, down) in [(4.2, 0.0), (0, 2.1)] {
            brush.line([(spot.x - across * size * brightness, spot.y - down * size * brightness), (spot.x + across * size * brightness, spot.y + down * size * brightness)], width: 0.25 * size, warm, opacity: 0.8 * brightness)
        }
        brush.shape(ovalPoints(x: spot.x, y: spot.y, halfWidth: 0.9 * size, halfHeight: 0.45 * size), isSmooth: true, .flat(Ink(0xFFF4D6), brightness))
    }

    private func paintNightWindow(isHome: Bool, with brush: inout Brush) {
        // The lamp is a moment ahead of the mountain. Light needs time for a way that long.
        let lamp = 0.35 + 0.65 * Signal.repeating(at: age + 0.3)
        brush.glow(x: 14, y: 30, radius: 30, brush.tone.ember, 0.5 * lamp)
        Self.paintStar(at: SetArt.farLight, signal, with: &brush)
        if isHome {
            LanternArt(position: Position(x: 76, y: 30), clock: clock, flame: 1, size: 1.35).paint(with: &brush)
            var mochi = HeroArt(heroClass: heroClass, position: Position(x: 106, y: 37), clock: clock)
            mochi.turn = Heading(-0.8, 0.2)
            mochi.size = 1.35
            mochi.paint(with: &brush)
        } else {
            var mochi = HeroArt(heroClass: nil, position: Position(x: 58, y: 37.4), clock: clock)
            mochi.turn = Heading(0.55, -0.85)
            mochi.size = 1.7
            mochi.paint(with: &brush)
        }
    }

    private func paintDesk(slip: String, with brush: inout Brush) {
        // The bad wire. It never goes out, but it never burns steadily either.
        let light = 0.45 + 0.55 * signal, warm = Ink(0xFFD98A), bulb = Position(x: 44, y: 18.6)
        brush.shape([(39, 19.6), (48.4, 18), (92, 35.6), (22, 35.6)], .down([.init(warm, 0.26 * light), .init(warm, 0.03 * light, at: 1)]))
        brush.glow(x: bulb.x, y: bulb.y, radius: 27, brush.tone.ember, 0.7 * light)
        brush.shape(ovalPoints(x: bulb.x, y: bulb.y, halfWidth: 3.2, halfHeight: 0.9, turned: -0.2), isSmooth: true, .flat(Ink(0xFFF4D6), 0.45 + 0.55 * light))
        paintSlip(slip, light: light, with: &brush)
        var mochi = HeroArt(heroClass: slip.isEmpty && projector.cinematic.moment == .blankSlip ? nil : heroClass, position: Position(x: 112, y: 33.4), clock: clock)
        mochi.turn = Heading(-0.75, 0.5)
        mochi.pose = .sitting
        mochi.size = 1.9
        mochi.paint(with: &brush)
    }

    private func paintSlip(_ words: String, light: Double, with brush: inout Brush) {
        let paper = Ink(0xE6E0D0).shaded(0.35 * (1 - light))
        brush.shape([(55.6, 29.4), (87.4, 28.8), (91.6, 34.8), (52.4, 35.2)], .flat(SetArt.black, 0.4))
        brush.shape([(56, 28.8), (87, 28.2), (91, 34.2), (52, 34.6)], .down(paper, paper.shaded(0.16)))
        brush.line([(56, 28.8), (87, 28.2)], width: 0.25, .white, opacity: 0.5)
        // Written while we watch.
        let shown = String(words.prefix(max(0, Int((age - 0.5) * 9))))
        brush.write(shown, left: 71.5 - Double(words.count - 1), y: 31.6, size: 2, Ink(0x23222C))
    }

    private func paintLitWindow(with brush: inout Brush) {
        let flicker = 0.9 + 0.1 * sin(clock * 7) * sin(clock * 3.1), left = 48.0, right = 102.0, top = 6.4, bottom = 29.0
        brush.glow(x: 75, y: 18, radius: 30, brush.tone.ember, 0.55 * flicker)
        brush.box(left: left - 1.6, top: top - 0.8, right: right + 1.6, bottom: bottom + 0.8, .solid(Ink(0x565B6C)))
        brush.box(left: left, top: top, right: right, bottom: bottom, .down(Ink(0x7A5A38).shaded(0.35), Ink(0xC08A4A).shaded(0.2)))
        // Papers up to the ceiling.
        for (index, x) in [51.0, 57, 92, 97].enumerated() {
            for sheet in 0..<(9 - index % 3) { brush.box(left: x + Double((sheet * 7 + index) % 3) * 0.4, top: 26.4 - Double(sheet) * 1.1, right: x + 5, bottom: 27.3 - Double(sheet) * 1.1, .solid(Ink(0xC8BCA4)), opacity: 0.85) }
        }
        var old = BallArt(word: Array("1+1=".utf8))
        old.color = Ink(0x4A4038)
        old.rim = Ink(0xFFD9A0)
        old.stretch = 0.92 + 0.02 * sin(clock * 1.4)
        old.turn = 1.9
        brush.figure(at: Position(x: 73, y: 27.4), scale: 1.25) { figure in
            figure.drawAsOutline(Ink(0xE8C08A))
            old.paint(on: &figure)
            old.paintEyes(on: &figure, color: Ink(0xFFF4D6), isClosed: clock.truncatingRemainder(dividingBy: 2.6) < 1.2)
            // Glasses.
            for side in [-0.36, 0.36] {
                guard let spot = old.face(side: side, height: 0.02) else { continue }
                figure.line(ovalPoints(x: spot.x, y: spot.up, halfWidth: 2, halfHeight: 2.3), isSmooth: true, isClosed: true, width: 0.35, Ink(0xE8C08A))
            }
        }
        brush.box(left: left, top: 27, right: right, bottom: bottom, .solid(Ink(0x5A4030)))
        brush.box(left: 64, top: 26.7, right: 76, bottom: 27.3, .solid(Ink(0xE6E0D0)))
        FlameArt(clock: clock, size: 0.45).paint(with: &brush, x: 89, y: 25.4)
        brush.box(left: 88, top: 25.2, right: 90, bottom: 27, .solid(Ink(0xE9DCC4)))
        for x in [left + 17, right - 17] { brush.box(left: x - 0.5, top: top, right: x + 0.5, bottom: bottom, .solid(Ink(0x565B6C))) }
        var mochi = HeroArt(heroClass: heroClass, position: Position(x: 34, y: 36), clock: clock)
        mochi.turn = Heading(0.6, -0.8)
        mochi.size = 1.15
        mochi.paint(with: &brush)
    }

    // MARK: The crossing

    private static let planks = stride(from: 27.0, through: 124, by: 3.1).map { $0 }

    private func paintWater(_ bridge: Cinematic.StageSet.Bridge, with brush: inout Brush) {
        Self.paintStar(at: SetArt.farLight, signal, with: &brush)
        // The light on the water comes toward you.
        let foam = Ink(0x9AA6C6)
        brush.lines((0..<26).map { index in
            let y = 19.6 + Double(index % 13) * 1.3, drift = (clock * (0.4 + Double(index % 4) * 0.15) + Double(index * 23)).truncatingRemainder(dividingBy: 170) - 10
            let half = (1.5 + sin(clock * 0.9 + Double(index)) * 0.8) * (0.6 + (y - 19) * 0.09)
            return [Position(x: drift - half, y: y), Position(x: drift, y: y - 0.12), Position(x: drift + half, y: y)]
        }, isSmooth: true, width: 0.3, foam, opacity: 0.32)
        brush.lines((0..<7).map { index in
            let y = 19.4 + Double(index) * 1.5, half = (0.8 + Double(index) * 0.5) * (1 + 0.3 * sin(clock * 3 + Double(index)))
            return [Position(x: SetArt.farLight.x - half, y: y), Position(x: SetArt.farLight.x + half, y: y)]
        }, width: 0.35, Ink(0xFFD98A), opacity: 0.6 * signal)

        for x in Self.planks {
            let light = lightOnBridge(at: x, bridge)
            guard light > 0.03 else { continue }
            let y = 31.8 + sin(clock * 1.1 + x * 0.2) * 0.1, wood = Ink(0xB98A5C)
            brush.box(left: x - 1.3, top: y - 1.1, right: x + 1.3, bottom: y + 1.5, .flat(wood.shaded(0.7)), opacity: light)
            brush.box(left: x - 1.3, top: y - 1.2, right: x + 1.3, bottom: y + 1.1, .down(wood.lit(0.3 * light), wood.shaded(0.3)), opacity: light)
        }
        if blaze > 0, let wick = wickSpot {
            // Too bright to look at: it fills the sky for a while.
            brush.box(left: 0, top: 0, right: Camera.columns, bottom: Camera.rows, .across([.init(Ink(0xFFD98A), 0.34 * blaze), .init(Ink(0xFFB04A), 0.06 * blaze, at: 1)]))
            for ray in 0..<9 {
                let angle = -1.45 + Double(ray) * 0.19 + sin(clock * 0.7 + Double(ray)) * 0.03, reach = 130.0
                brush.shape([(wick.x, wick.y - 3), (wick.x + cos(angle) * reach, wick.y - 3 + sin(angle) * reach / 2), (wick.x + cos(angle + 0.07) * reach, wick.y - 3 + sin(angle + 0.07) * reach / 2)], .across([.init(Ink(0xFFE9B8), 0.22 * blaze), .init(Ink(0xFFE9B8), 0, at: 1)]))
            }
        }
    }

    private var wickSpot: Position? {
        shot.cast.first { if case .wick = $0.role { return true } else { return false } }?.position(at: age)
    }

    /// Wick gives everything at once, and it lasts just long enough.
    private var blaze: Double {
        guard shot.set == .water(bridge: .appearing), wickSpot != nil else { return 0 }
        return min(1, max(0, (age - 1) / 1.6)) * (0.93 + 0.07 * sin(clock * 13))
    }

    /// Each plank is only there while light falls on it.
    private func lightOnBridge(at x: Double, _ bridge: Cinematic.StageSet.Bridge) -> Double {
        switch bridge {
        case .hidden: return 0
        case .gone: return max(0, 1 - age / 1.4 - (124 - x) * 0.002) * 0.8
        case .appearing:
            if wickSpot != nil { return min(1, max(0, (age - 1.3) * 26 - (x - 27)) / 10) * blaze }
            let lantern = shot.cast.first { if case .lantern = $0.role { return true } else { return false } }?.position(at: age).x ?? 0
            return max(0, 1 - abs(x - lantern) / 26)
        }
    }

    // MARK: On the mountain

    private func paintMirror(with brush: inout Brush) {
        let middle = SetArt.glass.middle, warm = Ink(0xFFD98A)
        let spot = Position(x: middle.x - 3, y: middle.y + 1.4)
        // What the glass borrows, it gives away again.
        brush.shape(ovalPoints(x: middle.x, y: middle.y, halfWidth: SetArt.glass.radius * 0.97, halfHeight: SetArt.glass.radius * 0.485), isSmooth: true, .rings([.init(warm, 0.5 * signal), .init(warm, 0.08 * signal, at: 0.6), .init(warm, 0, at: 1)]))
        if signal > 0.05 {
            for ray in 0..<12 {
                let angle = Double(ray) / 12 * 2 * .pi + 0.2
                brush.shape([(spot.x, spot.y), (spot.x + cos(angle) * 84, spot.y + sin(angle) * 42), (spot.x + cos(angle + 0.09) * 84, spot.y + sin(angle + 0.09) * 42)], .flat(warm, 0.06 * signal))
            }
        }
        Self.paintStar(at: spot, 0.12 + 0.88 * signal, size: 1.6, with: &brush)
        let isAboutTheLetter = projector.shotIndex == projector.cinematic.shots.count - 1
        if isAboutTheLetter { brush.glow(x: 75, y: 31.6, radius: 7, brush.tone.ember, 0.6) }
        brush.writeBold("W", x: 75, y: 31.6, size: 1.4, Ink(0xFFE2B0), opacity: isAboutTheLetter ? 1 : 0.35)
        var mochi = HeroArt(heroClass: heroClass, position: Position(x: isAboutTheLetter ? 62 : 71, y: 35), clock: clock)
        mochi.turn = Heading(isAboutTheLetter ? 0.8 : 0.1, isAboutTheLetter ? 0.1 : -1)
        mochi.size = 0.95
        if isAboutTheLetter { mochi.pose = .sitting }
        mochi.paint(with: &brush)
        LanternArt(position: Position(x: isAboutTheLetter ? 86 : 83, y: 35.2), clock: clock, flame: 0.8, size: 0.95).paint(with: &brush)
    }

    /// Others who steer by the same light. x, y, and when they show up.
    private static let others: [(x: Double, y: Double)] = [
        (52, 14.6), (97, 13.8), (31, 16.2), (118, 15.4), (60, 11.2), (88, 10.6), (22, 13.2), (133, 12.4), (44, 26.8), (110, 27.6), (17, 28.4), (128, 29.6), (72, 13.4), (104, 16.4),
    ]
    private static let boats: [(x: Double, y: Double, pace: Double)] = [(28, 21.2, 0.5), (62, 20, 0.35), (92, 22.4, 0.55), (124, 20.6, 0.4)]

    private func paintBelow(othersShow: Bool, with brush: inout Brush) {
        let warm = Ink(0xFFD98A), home = SetArt.crumb
        brush.lines((0..<16).map { index in
            let y = 18.6 + Double(index % 8) * 0.75, x = (clock * 0.5 + Double(index * 31)).truncatingRemainder(dividingBy: 160) - 5
            return [Position(x: x - 1.4, y: y), Position(x: x + 1.4, y: y)]
        }, width: 0.25, Ink(0x9AA6C6), opacity: 0.3)
        // The beam, all the way up here.
        brush.shape([(home.x, home.y), (66, 33), (86, 33)], .down([.init(warm, 0.22 * signal), .init(warm, 0.03 * signal, at: 1)]))
        if othersShow {
            for (index, other) in Self.others.enumerated() {
                let arrived = min(1, max(0, (age - 0.8 - Double(index) * 0.55) / 0.8)), flicker = 0.75 + 0.25 * sin(clock * 2.3 + Double(index) * 1.7)
                guard arrived > 0 else { continue }
                let size = 0.35 + other.y * 0.018
                brush.glow(x: other.x, y: other.y, radius: 6 * size, brush.tone.ember, 0.6 * arrived * flicker)
                brush.box(left: other.x - 0.7 * size, top: other.y - 0.5 * size, right: other.x + 0.7 * size, bottom: other.y + 0.5 * size, .flat(Ink(0xFFE2B0), arrived * (0.6 + 0.4 * flicker)))
            }
            for (index, boat) in Self.boats.enumerated() {
                let arrived = min(1, max(0, (age - 1.6 - Double(index) * 0.7) / 0.9)), x = boat.x + age * boat.pace, y = boat.y + sin(clock * 1.2 + boat.x) * 0.1
                guard arrived > 0 else { continue }
                brush.shape([(x - 2.2, y), (x + 2.2, y), (x + 1.4, y + 0.6), (x - 1.4, y + 0.6)], .flat(Ink(0x6E7488), arrived))
                brush.line([(x, y), (x, y - 1.5)], width: 0.25, Ink(0x8E94A8), opacity: arrived)
                brush.glow(x: x, y: y - 1.5, radius: 4, brush.tone.ember, 0.7 * arrived)
                brush.shape(ovalPoints(x: x, y: y - 1.5, halfWidth: 0.4, halfHeight: 0.2), isSmooth: true, .flat(Ink(0xFFF4D6), arrived))
            }
        }
        // It is a window after all.
        brush.box(left: home.x - 0.75, top: home.y - 0.5, right: home.x + 0.75, bottom: home.y + 0.4, .flat(Ink(0x5E4A34)))
        Self.paintStar(at: home, 0.1 + 0.9 * signal, size: 0.8, with: &brush)
        var mochi = HeroArt(heroClass: heroClass, position: Position(x: 72, y: 35.4), clock: clock)
        mochi.turn = Heading(0, -1)
        mochi.paint(with: &brush)
        LanternArt(position: Position(x: 86, y: 35.4), clock: clock, flame: 0.8, size: 0.85).paint(with: &brush)
    }

    // MARK: The cast

    private func paintCast(with brush: inout Brush) {
        if shot.set == .dark { return paintMochiInTheDark(with: &brush) }
        for actor in shot.cast.sorted(by: { $0.from.y < $1.from.y }) {
            var isWick = false
            if case .wick = actor.role { isWick = true }
            actor.paint(heroClass: heroClass, blaze: isWick ? blaze : 0, age: age, clock: clock, with: &brush)
        }
    }

    private func paintMochiInTheDark(with brush: inout Brush) {
        var mochi = HeroArt(heroClass: heroClass, position: Position(x: 66, y: 28), clock: clock)
        mochi.pose = .sitting
        mochi.size = 1.5
        mochi.turn = Heading(0.6, 0.6)
        mochi.paint(with: &brush)
        LanternArt(position: Position(x: 88, y: 28.4), clock: clock, flame: 0, size: 1.3).paint(with: &brush)
    }

    /// Hides almost everything, until there is a light again.
    private func paintLastLight(with brush: inout Brush) {
        let isLit = projector.lineIndex == shot.lines.count - 1
        let light = isLit ? min(1, (clock - projector.lineBeganAt) / 2.4) : 0
        brush.box(left: 0, top: 0, right: Camera.columns, bottom: Camera.rows, .flat(SetArt.black, 0.74 * (1 - 0.85 * light)))
        // Tapping on the glass.
        if projector.line?.signals == true, signal > 0 {
            for ring in 0..<3 {
                let reach = 4 + Double(ring) * 3.2 + (clock * 9).truncatingRemainder(dividingBy: 3.2)
                brush.ring(x: 88, y: 25, radius: reach, width: 0.3, Ink(0xC8D0E4), opacity: signal * (0.6 - Double(ring) * 0.18))
            }
        }
        guard light > 0 else { return }
        LanternArt(position: Position(x: 88, y: 28.4), clock: clock, flame: light, size: 1.3).paint(with: &brush)
        brush.with(colorfulness: Calm.lamplight) { $0.glow(x: 80, y: 26, radius: 30, $0.tone.ember, 0.35 * light) }
    }

    // MARK: Words

    private func paintWords(with brush: inout Brush) {
        let top = Self.picture.upperBound, white = Ink(0xF2EFE6)
        brush.box(left: 0, top: 0, right: Camera.columns, bottom: Self.picture.lowerBound, .flat(SetArt.black))
        brush.box(left: 0, top: top, right: Camera.columns, bottom: Camera.rows, .flat(SetArt.black))
        brush.line([(0, top), (Camera.columns, top)], width: 0.2, white, opacity: 0.18)
        if let question = projector.question {
            brush.write(projector.cinematic.question?.text ?? "", x: 75, y: top + 2.5, size: 1.5, white)
            PanelArt(clock: clock).paint(question, size: 1.4, with: &brush)
            return
        }
        guard let line = projector.line, projector.leavingAt == nil else { return }
        let color = line.speaker.color ?? white, left = 24.0, size = 1.32
        if !line.speaker.name.isEmpty { brush.write(line.speaker.name, left: left, y: top + 1.7, size: 1.1, color) }
        var remaining = Int(projector.typed)
        let first = top + (line.speaker.name.isEmpty ? 2.6 : 3.7)
        for (row, text) in line.text.wrapped(to: 76).enumerated() where remaining > 0 {
            brush.write(String(text.prefix(remaining)), left: left, y: first + Double(row) * 1.95, size: size, line.speaker == .thought ? white : white.mixed(with: color, 0.25))
            remaining -= text.utf8.count + 1
        }
        if projector.isTyped, sin(clock * 5) > -0.3 { brush.write(Buttons.current.go, left: 137, y: Camera.rows - 1.2, white, opacity: 0.6) }
        if clock < 5, Buttons.current.areOnKeyboard { brush.write("ESC skips the scene", left: 3, y: Camera.rows - 1.2, white, opacity: 0.4) }
    }
}

private extension Cinematic.Speaker {
    /// Nil for what Mochi only thinks.
    var color: Ink? {
        switch self {
        case .thought: return nil
        case .mochi: return Persona.cast[0].color.mixed(with: .white, 0.25)
        case .wick: return WickArt.color
        case .sorrel: return SorrelArt.color
        case .clock: return Ink(0xFF6A6A)
        }
    }
}
