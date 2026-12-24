import Foundation

/// A locked chest from close up.
struct VaultScreen {
    let game: LockGame
    let sparks: Int

    private var clock: Double { game.clock }
    private static let feet = Position(x: 75, y: 30)
    private var sinceOpen: Double { game.phase == .open ? clock - game.phaseBeganAt : -1 }

    func paint(on scene: inout Adventure.Scene) {
        let tone = scene.tone
        scene.look(at: PanelArt.wall(tone), named: "wall \(tone.name)")
        scene.display.with(colorfulness: Calm.lamplight) { paintChest(with: &$0) }
        if game.phase == .open {
            paintThings(on: &scene)
        } else {
            switch game.vault.lock {
            case .pins: paintPins(with: &scene.display)
            case .echo: paintEcho(with: &scene.display)
            case .spark: paintSpark(with: &scene.display)
            }
        }
        PanelArt(clock: clock).keys(keys, with: &scene.display)
    }

    private var keys: [(key: String, name: String)] {
        if game.phase == .open { return [("SPACE", "take everything")] }
        switch game.vault.lock {
        case .pins: return [("SPACE", "stop the pin"), ("ESC", "leave it")]
        case .echo: return [("LEFT", "short"), ("RIGHT", "long"), ("SPACE", "show me again"), ("ESC", "leave it")]
        case .spark: return [("SPACE", "give it a spark"), ("ESC", "leave it")]
        }
    }

    // MARK: The chest

    private func paintChest(with brush: inout Brush) {
        let wood = Ink(0x7A5238), brass = Ink(0xE8B84A), opened = min(1, max(0, sinceOpen / LockGame.Limit.lid)), lid = opened * opened * (3 - 2 * opened)
        let shake = max(0, 1 - (clock - game.lastMistakeAt) * 4)
        let feet = Position(x: Self.feet.x + sin(clock * 60) * shake * 0.8, y: Self.feet.y)
        brush.shadow(x: feet.x, y: feet.y, halfWidth: 26)
        if sinceOpen >= 0 {
            brush.glow(x: feet.x, y: feet.y - 8, radius: 30, brush.tone.fire, 0.9 * lid)
            for ray in 0..<9 {
                let angle = -.pi / 2 + (Double(ray) - 4) * 0.2 + sin(clock * 0.6 + Double(ray)) * 0.04
                brush.shape([(feet.x, feet.y - 7), (feet.x + cos(angle) * 60, feet.y - 7 + sin(angle) * 30), (feet.x + cos(angle + 0.1) * 60, feet.y - 7 + sin(angle + 0.1) * 30)], .flat(Ink(0xFFE2A0), 0.1 * lid))
            }
        }
        brush.figure(at: feet, scale: 1) { figure in
            figure.drawAsOutline(brass)
            let top = 13.0
            // The lid swings back: it gets lower in the front and shows its inside.
            if lid > 0 { figure.shape([(-17, top), (17, top), (18.5, top + 9 * lid), (15, top + 12 * lid), (-15, top + 12 * lid), (-18.5, top + 9 * lid)], .down(wood.shaded(0.4), wood.shaded(0.75))) }
            figure.box(-17, 0, 17, top, .solid(wood))
            figure.lines([4.3, 8.7].map { up in [(-16.6, up), (16.6, up)] }, width: 0.3, wood.shaded(0.6))
            for x in [-13.0, 0, 13] { figure.box(x - 1.3, 0, x + 1.3, top, .solid(brass), weight: 0.3) }
            if lid < 1 {
                let up = top + 9 * (1 - lid)
                figure.shape([(-17.4, top), (-17.4, top + 5 * (1 - lid)), (-13, up), (13, up), (17.4, top + 5 * (1 - lid)), (17.4, top)], .solid(wood.lit(0.1)))
                for x in [-13.0, 0, 13] { figure.box(x - 1.3, top, x + 1.3, up, .solid(brass), weight: 0.3) }
                figure.line([(-17.4, top), (17.4, top)], width: 0.6, brass)
            }
            if game.phase == .locked { figure.oval(0, top - 0.5, 4.2, 4, .round(brass)) }
        }
        if game.phase == .locked { paintKeyhole(at: Position(x: feet.x, y: feet.y - 6.2), with: &brush) }
    }

    private func paintKeyhole(at spot: Position, with brush: inout Brush) {
        switch game.vault.lock {
        case .pins:
            brush.shape(ovalPoints(x: spot.x, y: spot.y - 0.3, halfWidth: 1.1, halfHeight: 0.55), isSmooth: true, .flat(SetArt.black))
            brush.shape([(spot.x - 0.5, spot.y), (spot.x + 0.5, spot.y), (spot.x + 0.9, spot.y + 1.2), (spot.x - 0.9, spot.y + 1.2)], .flat(SetArt.black))
        case .echo:
            let isLit = game.litBlink != nil || clock - game.pressedAt < 0.16
            brush.glow(x: spot.x, y: spot.y, radius: 22, brush.tone.fire, isLit ? 1 : 0.1)
            brush.shape(ovalPoints(x: spot.x, y: spot.y, halfWidth: 2.6, halfHeight: 1.3), isSmooth: true, .round(isLit ? Ink(0xFFE9B0) : Ink(0x4A4238)))
        case .spark:
            let filled = game.sparkSpentAt.map { min(1, (clock - $0) / 0.8) } ?? 0
            brush.shape(ovalPoints(x: spot.x, y: spot.y, halfWidth: 2.4, halfHeight: 1.2), isSmooth: true, .flat(SetArt.black))
            if filled > 0 { brush.glow(x: spot.x, y: spot.y, radius: 10 + 18 * filled, brush.tone.fire, filled) }
        }
    }

    // MARK: The locks

    private func title(_ name: String, _ line: String, with brush: inout Brush) {
        brush.write(name, x: 75, y: 4, size: 2, brush.tone.gray(1))
        brush.write(line, x: 75, y: 6.6, size: 1.1, brush.tone.gray(0.7))
    }

    private func paintPins(with brush: inout Brush) {
        title("THREE PINS", "Stop each one while it is in the light.", with: &brush)
        for index in 0..<LockGame.Limit.pins {
            let x = 63.0 + Double(index) * 12, bottom = 43.0, top = 33.6, isSet = index < game.pinsSet, isHere = index == game.pinsSet
            let tall = bottom - top, notch = bottom - game.notches[index] * tall, half = game.notchWidth * tall / 2
            brush.box(left: x - 2, top: top - 0.6, right: x + 2, bottom: bottom + 0.4, .flat(brush.tone.panelEdge))
            brush.box(left: x - 1.6, top: top - 0.4, right: x + 1.6, bottom: bottom + 0.2, .flat(SetArt.black))
            brush.box(left: x - 1.6, top: notch - half, right: x + 1.6, bottom: notch + half, .flat(brush.tone.fire, isHere ? 0.9 : 0.3))
            let height = isSet ? game.notches[index] : (isHere ? game.pinHeight : 0), y = bottom - height * tall
            brush.box(left: x - 1.3, top: y - 0.22, right: x + 1.3, bottom: y + 0.22, .down(.white, Ink(0x8E9AB4)))
            brush.line([(x, y), (x, bottom)], width: 0.6, Ink(0xA9B4CC), opacity: 0.7)
            if isSet { brush.glow(x: x, y: y, radius: 5, brush.tone.fire, 0.6) }
        }
    }

    private func paintEcho(with brush: inout Brush) {
        title("IT BLINKS AT YOU", game.isListening ? "Your turn. Say it back." : "Watch.", with: &brush)
        for (index, isLong) in game.pattern.enumerated() {
            // Only what you got right already is shown.
            let x = 75 + (Double(index) - Double(game.pattern.count - 1) / 2) * 7, isKnown = index < game.heard.count
            let half = isKnown ? (isLong ? 2.4 : 0.8) : 0.5
            brush.box(left: x - half, top: 10.4, right: x + half, bottom: 11.1, .flat(isKnown ? brush.tone.fire : brush.tone.gray(0.35)))
        }
        for (spot, name, half) in [(LockGame.shortPlate, "SHORT", 0.9), (LockGame.longPlate, "LONG", 3.2)] {
            PanelArt(clock: clock).box(left: spot.x - 10, top: spot.y - 0.4, right: spot.x + 10, bottom: spot.y + 5.4, game.isListening ? brush.tone.fire : nil, with: &brush)
            brush.box(left: spot.x - half, top: spot.y + 1, right: spot.x + half, bottom: spot.y + 1.8, .flat(brush.tone.gray(game.isListening ? 1 : 0.4)))
            brush.write(name, x: spot.x, y: spot.y + 3.6, size: 1.1, brush.tone.gray(game.isListening ? 0.9 : 0.4))
        }
    }

    private func paintSpark(with brush: inout Brush) {
        title("NO KEYHOLE", "It wants light, and only finished work gives off that kind.", with: &brush)
        let isEmpty = sparks == 0 && game.sparkSpentAt == nil
        brush.write(isEmpty ? "You have no spark." : "Sparks: \(sparks)", x: 75, y: 35, size: 1.6, isEmpty ? brush.tone.danger : brush.tone.fire)
        brush.write("One comes from home with every job that one of your agents finishes. Camps sell them too.", x: 75, y: 37.6, brush.tone.gray(0.65))
        guard let spent = game.sparkSpentAt else { return }
        // It flies in, in a curl.
        let share = min(1, (clock - spent) / 0.8), angle = share * 5
        let spot = Position(x: 75 + cos(angle) * 34 * (1 - share), y: 23.8 + sin(angle) * 12 * (1 - share))
        brush.glow(x: spot.x, y: spot.y, radius: 10, brush.tone.fire, 1)
        brush.write("*", x: spot.x, y: spot.y, size: 2.4, .white)
    }

    // MARK: What was in it

    private func paintThings(on scene: inout Adventure.Scene) {
        let tone = scene.tone
        for (index, thing) in game.things.prefix(game.thingsOut).enumerated() {
            let age = sinceOpen - LockGame.Limit.lid - Double(index) * LockGame.Limit.betweenThings, rise = min(1, age / 0.4), ease = 1 - (1 - rise) * (1 - rise)
            let count = Double(game.things.count), x = 75 + (Double(index) - (count - 1) / 2) * 24 * ease, y = 20 - 9.5 * ease + sin(clock * 2 + Double(index)) * 0.25
            scene.display.glow(x: x, y: y, radius: 10, tone.fire, 0.4 * ease)
            scene.display.write(symbol(of: thing), x: x, y: y, size: 3.2, tone.fire)
            guard rise == 1 else { continue }
            scene.display.write(name(of: thing), x: x, y: y + 3, size: 1.15, tone.gray(1))
            scene.display.write(note(on: thing), x: x, y: y + 4.5, size: 0.8, tone.gray(0.6))
        }
        guard case .page(let number)? = game.things.last, game.isEmpty else { return }
        let paper = Ink(0xD9D2C0), lines = Notebook.pages[number].wrapped(to: 86), top = 33.0
        scene.display.shape([(17, top), (133, top - 0.5), (133.6, 43.6), (16.4, 44)], .down(paper, paper.shaded(0.12)))
        scene.display.write("A page from somebody's notebook", left: 21, y: top + 1.8, size: 0.95, Ink(0x6A655C))
        for (row, line) in lines.enumerated() { scene.display.write(line, left: 21, y: top + 4 + Double(row) * 1.85, size: 1.25, Ink(0x26242C)) }
    }

    private func symbol(of thing: LockGame.Thing) -> String {
        switch thing {
        case .gold: return "$"
        case .item(.potion): return "+"
        case .item(.ether): return "~"
        case .item(.tonic): return "!"
        case .item(.bomb): return "@"
        case .item(.smokeBall): return "%"
        case .item(.spareHeart): return "<3"
        case .charm: return "&"
        case .page: return "[=]"
        }
    }

    private func name(of thing: LockGame.Thing) -> String {
        switch thing {
        case .gold(let amount): return "\(amount) gold"
        case .item(let item): return item.name
        case .charm(let charm): return charm.name
        case .page(let number): return "Page \(number + 1)"
        }
    }

    private func note(on thing: LockGame.Thing) -> String {
        switch thing {
        case .gold: return game.gold > game.vault.gold ? "no mistakes, half more" : ""
        case .charm(let charm): return charm.summary
        case .item, .page: return ""
        }
    }
}
