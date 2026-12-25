import Foundation

/// One moment of a scene: the set, the light that moves in it, whoever is there, and the words underneath.
struct StoryPainter {
    let projector: Projector
    let heroClass: HeroClass?

    /// Black bars, like at the movies. The words are on the lower one.
    static let picture = 2.6...35.6

    private var clock: Double { projector.clock }
    private var age: Double { projector.shotAge }
    private var signal: Double { projector.signal }
    private var shot: Cinematic.Shot { projector.shot }
    private static let warm = Ink(0xFFD98A)

    func painted() -> Pen {
        var pen: Pen
        if shot.set == .workroom, let room = projector.room { pen = room.pen() } else { pen = Pen(on: sheet) }
        if case .desk(let slip) = shot.set { write(slip, with: &pen) }
        if projector.darkness > 0 {
            pen.sheet.dim(to: 1 - projector.darkness)
            pen.eraseAll()
        }
        paintWords(with: &pen)
        return pen
    }

    private var sheet: Sheet {
        switch shot.set {
        case .workroom: return Sheet()
        case .place(let place): return walk(through: place).printed()
        case .window: return atWindow(isHome: false).printed()
        case .sill: return atWindow(isHome: true).printed()
        case .desk(let slip): return atDesk(isEmpty: slip.isEmpty).printed()
        case .litWindow: return atOldHouse.printed()
        case .water(let bridge): return onWater(bridge).printed()
        case .dark: return inTheDark.printed()
        case .mirror: return atMirror.printed()
        case .below(let othersShow): return above(othersShow: othersShow).printed()
        }
    }

    // MARK: Outside

    /// Glides along slowly, so that nothing on screen is ever quite still.
    private func walk(through place: Place) -> Diorama {
        let slide = 6 * (1 - exp(-age / 9)), eye = Eye(at: Vector(Float(72 + slide), 17, 122), lookingDown: 0.13, spread: 0.68)
        var world = PlaceArt.of(place).diorama(eye: eye, clock: clock, passers: shot.cast.map { $0.position(at: age) })
        world.beacon = 0.12 + 0.88 * signal
        for actor in shot.cast { actor.add(to: &world, at: actor.position(at: age).raised(), heroClass: heroClass, blaze: 0, age: age, clock: clock) }
        if projector.cinematic.track == .camp { Campfire.add(to: &world, at: Position(x: 75, y: 29.6).raised(), clock: clock) }
        return world
    }

    private var atOldHouse: Diorama {
        var world = SetArt.litWindow(clock: clock)
        HeroFigure(heroClass: heroClass, clock: clock).add(to: &world, at: Vector(47, 0, 20), facing: Heading(0.75, -0.65), size: 1.15)
        for actor in shot.cast where actor.role != .mochi { actor.add(to: &world, at: Vector(Float(actor.position(at: age).x), 0, 22), heroClass: heroClass, blaze: 0, age: age, clock: clock) }
        return world
    }

    // MARK: At home

    private func atWindow(isHome: Bool) -> Diorama {
        let eye = Eye(at: Vector(75, 15, 66 - Float(4 * (1 - exp(-age / 8)))), lookingDown: -0.06, spread: 0.68)
        var world = SetArt.window(eye: eye, clock: clock, signal: signal)
        // The lamp is a moment ahead of the mountain. Light needs time for a way that long.
        let lamp = 0.35 + 0.65 * Signal.repeating(at: age + 0.3)
        world.lamp(at: Vector(42, 16, 14), Ink(0xFFB24A), reach: 20, 1.2 * lamp)
        if isHome {
            LanternFigure(clock: clock, flame: 1).add(to: &world, at: Vector(64, 9.2, 3), size: 1.1, reach: 18)
            HeroFigure(heroClass: heroClass, clock: clock).add(to: &world, at: Vector(96, 0, 18), facing: Heading(-0.75, -0.35), size: 1.6)
        } else {
            HeroFigure(heroClass: nil, clock: clock).add(to: &world, at: Vector(60, 0, 19), facing: Heading(0.6, -0.8), size: 1.75)
        }
        return world
    }

    private static let slip = Vector(72, 0, 11)

    private func atDesk(isEmpty: Bool) -> Diorama {
        var world = SetArt.desk(clock: clock, signal: signal), paper = Model()
        paper.block(0, 0.3, 0, 17, 0.3, 6, Material(Ink(0xF2EDDE), 0.85))
        world.add(paper, at: Self.slip)
        world.shade(at: Self.slip, halfWidth: 17, halfDepth: 7, strength: 0.5)
        let isFirstDay = isEmpty && projector.cinematic.moment == .blankSlip
        HeroFigure(heroClass: isFirstDay ? nil : heroClass, clock: clock, pose: .sitting).add(to: &world, at: Vector(110, 0, 16), facing: Heading(-0.75, 0.5), size: 1.5)
        return world
    }

    /// Written while we watch.
    private func write(_ words: String, with pen: inout Pen) {
        let shown = String(words.prefix(max(0, Int((age - 0.5) * 9)))), size = 1.7
        guard let spot = SetArt.desk(clock: 0, signal: 0).eye.onScreen(Self.slip + Vector(0, 0.6, 0))?.place, !words.isEmpty else { return }
        let half = Double(words.count) * size / 2
        pen.shade(left: spot.x - half - 1, top: spot.y - 1.2, right: spot.x + half + 1, bottom: spot.y + 1.2, to: 0.1)
        pen.write(shown, left: spot.x - half, y: spot.y, size: size, Ink(0xFFF4DC))
    }

    // MARK: The crossing

    private func onWater(_ bridge: Cinematic.StageSet.Bridge) -> Diorama {
        var world = SetArt.water(clock: clock, signal: signal), planks = Model()
        for step in 0...31 {
            let x = 27 + Double(step) * 3.1, light = lightOnBridge(at: x, bridge)
            // Each plank is only there while light falls on it.
            guard light > 0.06 else { continue }
            let wood = Material(Ink(0xC79A6A), 0.35 + 0.5 * Float(light), edge: Self.warm, shining: Float(light) * 0.12)
            planks.block(x, SetArt.bridgeHeight + sin(clock * 1.1 + x * 0.2) * 0.15, 62, 1.3, 0.4, 6, light < 0.35 ? wood.faint : wood)
        }
        world.add(planks, at: .zero)
        for actor in shot.cast {
            let spot = actor.position(at: age), isWick = { if case .wick = actor.role { return true } else { return false } }()
            actor.add(to: &world, at: Vector(Float(spot.x), Float(SetArt.bridgeHeight + 0.4), 62), heroClass: heroClass, blaze: isWick ? blaze : 0, age: age, clock: clock)
        }
        if blaze > 0, let wickSpot {
            // Too bright to look at: it lights up the whole way.
            for reach in [0.0, 40, 80] { world.lamp(at: Vector(Float(wickSpot.x + reach), 14, 70), Self.warm, reach: 34, 1.8 * blaze) }
        }
        return world
    }

    private var wickSpot: Position? {
        shot.cast.first { if case .wick = $0.role { return true } else { return false } }?.position(at: age)
    }

    /// Wick gives everything at once, and it lasts just long enough.
    private var blaze: Double {
        guard shot.set == .water(bridge: .appearing), wickSpot != nil else { return 0 }
        return min(1, max(0, (age - 1) / 1.6)) * (0.93 + 0.07 * sin(clock * 13))
    }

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

    private var atMirror: Diorama {
        var world = SetArt.mirror(clock: clock, signal: signal)
        let isAboutTheLetter = projector.shotIndex == projector.cinematic.shots.count - 1, spot = SetArt.glass + Vector(-3, 3, 3)
        // The light from far away, small in the glass.
        world.add(Self.star(0.12 + 0.88 * signal), at: spot)
        world.write("W", at: Vector(75, 7.4, 6), Ink(0xFFE2B0), brightness: isAboutTheLetter ? 1.2 : 0.45, isOnTop: isAboutTheLetter)
        HeroFigure(heroClass: heroClass, clock: clock, pose: isAboutTheLetter ? .sitting : .standing)
            .add(to: &world, at: Vector(isAboutTheLetter ? 60 : 68, 0, 24), facing: isAboutTheLetter ? Heading(0.9, -0.1) : Heading(0.15, -1), size: 1.1)
        LanternFigure(clock: clock, flame: 0.8).add(to: &world, at: Vector(88, 0, 26))
        return world
    }

    private static func star(_ brightness: Double) -> Model {
        var model = Model()
        model.ball(0, 0, 0, 0.9, .light(Ink(0xFFF4D6), Float(0.3 + brightness)))
        for (x, up) in [(7.0, 0.35), (0.35, 5)] { model.ball(0, 0, 0, x * brightness + 0.1, up * brightness + 0.1, 0.3, .light(warm, Float(brightness))) }
        return model
    }

    /// Others who steer by the same light.
    private static let others: [Vector] = [
        Vector(20, 6, -330), Vector(140, 6, -320), Vector(-60, 6, -340), Vector(210, 6, -335), Vector(-20, 6, -190), Vector(40, 6, -180), Vector(170, 6, -165), Vector(120, 6, -180),
        Vector(60, 6, -70), Vector(110, 6, -64), Vector(180, 6, -60), Vector(-50, 6, -60), Vector(100, 6, -345), Vector(30, 6, -200),
    ]
    private static let boats: [(x: Double, z: Double, pace: Double)] = [(30, -120, 2.4), (100, -240, 1.6), (130, -110, 2.8), (-30, -260, 2)]

    private func above(othersShow: Bool) -> Diorama {
        var world = SetArt.below(clock: clock, signal: signal)
        world.add(Self.star(0.2 + 0.8 * signal), at: SetArt.home + Vector(0, 9, 8), size: 4.5)
        if othersShow {
            for (index, other) in Self.others.enumerated() {
                let arrived = min(1, max(0, (age - 0.8 - Double(index) * 0.55) / 0.8)), flicker = 0.75 + 0.25 * sin(clock * 2.3 + Double(index) * 1.7)
                guard arrived > 0 else { continue }
                light(at: other, arrived * flicker, in: &world)
            }
            for (index, boat) in Self.boats.enumerated() {
                let arrived = min(1, max(0, (age - 1.6 - Double(index) * 0.7) / 0.9)), spot = Vector(Float(boat.x + age * boat.pace), 0, Float(boat.z))
                guard arrived > 0 else { continue }
                var hull = Model()
                hull.ball(0, 0.4, 0, 6, 1.6, 2, Material(Ink(0x9A7E68), 0.6))
                hull.rod(Vector(0, 1, 0), Vector(0, 9, 0), 0.7, Material(Ink(0x9A7E68), 0.6))
                world.add(hull, at: spot)
                light(at: spot + Vector(0, 9, 0), arrived, in: &world)
            }
        }
        HeroFigure(heroClass: heroClass, clock: clock).add(to: &world, at: Vector(66, 72, 80), facing: Heading(0.1, -1), size: 0.9)
        LanternFigure(clock: clock, flame: 0.8).add(to: &world, at: Vector(83, 72, 80), size: 0.9)
        return world
    }

    private func light(at spot: Vector, _ strength: Double, in world: inout Diorama) {
        var model = Model()
        model.ball(0, 0, 0, 2, .light(Ink(0xFFE2B0), Float(1.3 * strength)))
        world.add(model, at: spot)
        world.lamp(at: spot + Vector(0, 3, 4), Ink(0xFFB24A), reach: 14, 1.2 * strength)
    }

    // MARK: Without a light

    /// Almost nothing can be seen, until there is a light again.
    private var inTheDark: Diorama {
        var world = Diorama(eye: Eye(at: Vector(75, 13, 60), lookingDown: 0.12, spread: 0.7))
        let isLit = projector.lineIndex == shot.lines.count - 1, light = isLit ? min(1, (clock - projector.lineBeganAt) / 2.4) : 0
        world.clock = clock
        world.ground = Ground(kind: .soil, near: Glow(0.22, 0.24, 0.26), far: Glow(0.1, 0.11, 0.13))
        world.haze = .zero
        world.hazeStart = 30
        world.hazeLength = 90
        world.moonlight = 0.13
        world.dusk = 0.05
        HeroFigure(heroClass: heroClass, clock: clock, pose: .sitting).add(to: &world, at: Vector(66, 0, 14), facing: Heading(0.6, 0.6), size: 1.4)
        LanternFigure(clock: clock, flame: light).add(to: &world, at: Vector(87, 0, 16), size: 1.2, reach: 24)
        // Tapping on the glass.
        if projector.line?.signals == true, signal > 0 {
            for ring in 0..<3 {
                let reach = 6 + Double(ring) * 4 + (clock * 9).truncatingRemainder(dividingBy: 4)
                for (side, letter) in [(-1.0, "("), (1, ")")] { world.write(letter, at: Vector(Float(87 + side * reach), 6, 16), Ink(0xC8D0E4), brightness: signal * (0.9 - Double(ring) * 0.25), isOnTop: true) }
            }
        }
        return world
    }

    // MARK: Words

    private func paintWords(with pen: inout Pen) {
        let top = Self.picture.upperBound, white = Ink(0xF2EFE6)
        pen.shade(left: 0, top: 0, right: Eye.columns, bottom: Self.picture.lowerBound, to: 0)
        pen.shade(left: 0, top: top, right: Eye.columns, bottom: Eye.rows, to: 0)
        if let question = projector.question {
            pen.write(projector.cinematic.question?.text ?? "", x: 75, y: top + 2.5, size: 1.5, white)
            PanelArt(clock: clock).paint(question, size: 1.4, with: &pen)
            return
        }
        guard let line = projector.line, projector.leavingAt == nil else { return }
        let color = line.speaker.color ?? white, left = 24.0, size = 1.32
        if !line.speaker.name.isEmpty { pen.write(line.speaker.name, left: left, y: top + 1.7, size: 1.1, color) }
        var remaining = Int(projector.typed)
        let first = top + (line.speaker.name.isEmpty ? 2.6 : 3.7)
        for (row, text) in line.text.wrapped(to: 76).enumerated() where remaining > 0 {
            pen.write(String(text.prefix(remaining)), left: left, y: first + Double(row) * 1.95, size: size, line.speaker == .thought ? white : white.mixed(with: color, 0.25))
            remaining -= text.utf8.count + 1
        }
        if projector.isTyped, sin(clock * 5) > -0.3 { pen.write(Buttons.current.go, left: 137, y: Eye.rows - 1.2, white, opacity: 0.6) }
        if clock < 5, Buttons.current.areOnKeyboard { pen.write("ESC skips the scene", left: 3, y: Eye.rows - 1.2, white, opacity: 0.4) }
    }
}

private extension Cinematic.Speaker {
    /// Nil for what Mochi only thinks.
    var color: Ink? {
        switch self {
        case .thought: return nil
        case .mochi: return HeroFigure.plain.mixed(with: .white, 0.25)
        case .wick: return WickFigure.color
        case .sorrel: return SorrelFigure.color
        case .clock: return Ink(0xFF6A6A)
        }
    }
}
