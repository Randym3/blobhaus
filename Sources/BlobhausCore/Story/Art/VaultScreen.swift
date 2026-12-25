import Foundation

/// A locked chest from close up.
struct VaultScreen {
    let game: LockGame
    let sparks: Int

    private var clock: Double { game.clock }
    private var sinceOpen: Double { game.phase == .open ? clock - game.phaseBeganAt : -1 }
    private var panel: PanelArt { PanelArt(clock: clock) }

    func painted() -> Pen {
        var pen = Pen(on: world.printed())
        if game.phase == .open {
            paintThings(with: &pen)
        } else {
            switch game.vault.lock {
            case .pins: paintPins(with: &pen)
            case .echo: paintEcho(with: &pen)
            case .spark: paintSpark(with: &pen)
            }
        }
        panel.keys(keys, with: &pen)
        return pen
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

    private var world: Diorama {
        let eye = Eye(at: Vector(75, 24, 74), lookingDown: 0.24, spread: 0.68)
        var world = PlaceArt.of(game.stage.place).diorama(eye: eye, clock: clock)
        world.moonlight = 0.4
        world.dusk = 0.1
        let opened = min(1, max(0, sinceOpen / LockGame.Limit.lid)), lid = opened * opened * (3 - 2 * opened)
        let shake = max(0, 1 - (clock - game.lastMistakeAt) * 4), spot = Vector(Float(75 + sin(clock * 60) * shake * 0.8), 0, 24)
        world.add(chest(lid: lid), at: spot)
        world.shade(at: spot, halfWidth: 20)
        world.lamp(at: spot + Vector(-16, 26, 22), Ink(0xE8E2D4), reach: 26, 1.1)
        if lid > 0 { world.lamp(at: spot + Vector(0, 17, 2), Ink(0xFFC45C), reach: 24, 2.4 * lid) }
        if lock > 0 { world.lamp(at: spot + Vector(0, 8, 14), Ink(0xFFC45C), reach: 15, 2 * lock) }
        return world
    }

    /// How brightly the lock shines, from 0 to 1.
    private var lock: Double {
        guard game.phase == .locked else { return 0 }
        switch game.vault.lock {
        case .pins: return 0
        case .echo: return game.litBlink != nil || clock - game.pressedAt < 0.16 ? 1 : 0
        case .spark: return game.sparkSpentAt.map { min(1, (clock - $0) / 0.8) } ?? 0
        }
    }

    private func chest(lid: Double) -> Model {
        var model = Model()
        let wood = Material(Ink(0xA0785A), 0.55, edge: Ink(0xE8B84A)), brass = Material(Ink(0xE8B84A), 0.75, edge: Ink(0xFFE2A0), polish: 0.9)
        model.block(0, 5.4, 0, 14, 5.4, 8, wood)
        for x in [-11.0, 0, 11] { model.block(x, 5.5, 0, 1.1, 5.6, 8.3, brass) }
        for up in [0.8, 10.4] { model.block(0, up, 0, 14.3, 0.6, 8.3, brass) }
        // The lid swings back.
        var top = Model()
        top.ball(0, 0, 8, 14, 5.4, 8, wood)
        for x in [-11.0, 0, 11] { top.ball(x, 0, 8, 1.2, 5.7, 8.3, brass) }
        for solid in top.solids {
            let turned = solid.tipped(by: Float(-1.6 * lid))
            var moved = turned
            moved.middle += Vector(0, 11, -8)
            model.append(moved)
        }
        if lid > 0 { model.ball(0, 10.6, 0, 12.4, 1.4, 6.6, .light(Ink(0xFFD98A), Float(1.2 * lid))) }
        guard game.phase == .locked else { return model }
        model.ball(0, 8, 8.6, 3.4, 3.4, 1, brass)
        switch game.vault.lock {
        case .pins:
            model.ball(0, 8.6, 9.6, 0.9, 0.9, 0.4, Material(Ink(0x101018), 0.05))
            model.block(0, 7.2, 9.6, 0.4, 1.3, 0.4, Material(Ink(0x101018), 0.05))
        case .echo: model.ball(0, 8, 9.5, 2.1, 2.1, 0.8, lock > 0 ? .light(Ink(0xFFE9B0), 1.4) : Material(Ink(0x5A5248), 0.5, polish: 0.8))
        case .spark: model.ball(0, 8, 9.5, 2, 2, 0.7, lock > 0 ? .light(Ink(0xFFE9B0), Float(1.4 * lock)) : Material(Ink(0x101018), 0.05))
        }
        return model
    }

    // MARK: The locks

    private func title(_ name: String, _ line: String, with pen: inout Pen) {
        pen.writeClearly(name, x: 75, y: 4, size: 2, pen.tone.gray(1))
        pen.writeClearly(line, x: 75, y: 6.6, size: 1.1, pen.tone.gray(0.7))
    }

    private func paintPins(with pen: inout Pen) {
        title("THREE PINS", "Stop each one while it is in the light.", with: &pen)
        let bottom = 43.0, top = 33.6, tall = bottom - top, tone = pen.tone
        pen.box(left: 54, top: top - 1.4, right: 96, bottom: bottom + 1)
        for index in 0..<LockGame.Limit.pins {
            let x = 63.0 + Double(index) * 12, isSet = index < game.pinsSet, isHere = index == game.pinsSet
            let notch = bottom - game.notches[index] * tall, half = game.notchWidth * tall / 2
            for y in stride(from: top, through: bottom, by: 0.9) { for side in [-2.4, 2.4] { pen.put(UInt8(ascii: "|"), x: x + side, y: y, tone.gray(isHere ? 0.7 : 0.35)) } }
            // The lit part, exactly as high as it counts.
            for edge in [notch - half, notch + half] { pen.write("----", x: x, y: edge, size: 1.1, tone.fire, opacity: isHere ? 1 : 0.35) }
            pen.write(">", x: x - 4, y: notch, size: 1.3, tone.fire, opacity: isHere ? 1 : 0.3)
            pen.write("<", x: x + 4, y: notch, size: 1.3, tone.fire, opacity: isHere ? 1 : 0.3)
            let height = isSet ? game.notches[index] : (isHere ? game.pinHeight : 0), y = bottom - height * tall
            for part in stride(from: y + 0.8, to: bottom + 0.4, by: 0.8) { pen.write("H", x: x, y: part, size: 1.1, tone.gray(0.45)) }
            pen.write("(##)", x: x, y: y, size: 1.1, isSet ? tone.fire : tone.gray(1))
        }
    }

    private func paintEcho(with pen: inout Pen) {
        let tone = pen.tone
        title("IT BLINKS AT YOU", game.isListening ? "Your turn. Say it back." : "Watch.", with: &pen)
        for (index, isLong) in game.pattern.enumerated() {
            // Only what you got right already is shown.
            let x = 75 + (Double(index) - Double(game.pattern.count - 1) / 2) * 8, isKnown = index < game.heard.count
            pen.writeClearly(isKnown ? (isLong ? "=====" : "=") : ".", x: x, y: 10.6, size: 1.3, isKnown ? tone.fire : tone.gray(0.6))
        }
        for (spot, name, shape) in [(LockGame.shortPlate, "SHORT", "="), (LockGame.longPlate, "LONG", "=======")] {
            pen.box(left: spot.x - 10, top: spot.y - 0.4, right: spot.x + 10, bottom: spot.y + 5.4, game.isListening ? tone.fire : nil)
            pen.write(shape, x: spot.x, y: spot.y + 1.5, size: 1.4, tone.gray(game.isListening ? 1 : 0.4))
            pen.write(name, x: spot.x, y: spot.y + 3.6, size: 1.1, tone.gray(game.isListening ? 0.9 : 0.4))
        }
    }

    private func paintSpark(with pen: inout Pen) {
        let tone = pen.tone, isEmpty = sparks == 0 && game.sparkSpentAt == nil
        title("NO KEYHOLE", "It wants light, and only finished work gives off that kind.", with: &pen)
        pen.writeClearly(isEmpty ? "You have no spark." : "Sparks: \(sparks)", x: 75, y: 36, size: 1.6, isEmpty ? tone.danger : tone.fire)
        pen.writeClearly("One comes from home with every job that one of your agents finishes. Camps sell them too.", x: 75, y: 38.6, tone.gray(0.65))
        guard let spent = game.sparkSpentAt else { return }
        // It flies in, in a curl.
        let share = min(1, (clock - spent) / 0.8), angle = share * 5
        pen.write("*", x: 75 + cos(angle) * 34 * (1 - share), y: 23.8 + sin(angle) * 12 * (1 - share), size: 2.8, Ink(0xFFF3CF))
    }

    // MARK: What was in it

    private func paintThings(with pen: inout Pen) {
        let tone = pen.tone
        for (index, thing) in game.things.prefix(game.thingsOut).enumerated() {
            let age = sinceOpen - LockGame.Limit.lid - Double(index) * LockGame.Limit.betweenThings, rise = min(1, max(0, age / 0.4)), ease = 1 - (1 - rise) * (1 - rise)
            let count = Double(game.things.count), x = 75 + (Double(index) - (count - 1) / 2) * 24 * ease, y = 20 - 9.5 * ease + sin(clock * 2 + Double(index)) * 0.25
            pen.writeClearly(symbol(of: thing), x: x, y: y, size: 3.2, tone.fire)
            guard rise == 1 else { continue }
            pen.writeClearly(name(of: thing), x: x, y: y + 3, size: 1.15, tone.gray(1))
            pen.writeClearly(note(on: thing), x: x, y: y + 4.5, size: 0.8, tone.gray(0.6))
        }
        guard case .page(let number)? = game.things.last, game.isEmpty else { return }
        pen.page(left: 17, top: 32.6, right: 133, bottom: 43.4)
        pen.write("A page from somebody's notebook", left: 21, y: 34.4, size: 0.95, Pen.paper, opacity: 0.6)
        for (row, line) in Notebook.pages[number].wrapped(to: 86).enumerated() { pen.write(line, left: 21, y: 36.6 + Double(row) * 1.85, size: 1.25, Pen.paper) }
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
