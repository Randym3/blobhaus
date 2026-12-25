import Foundation

extension Quest {
    /// `notice` is a line from home, such as "Mochi needs you".
    public func painted(notice: String? = nil) -> PictureFrame {
        var pen = pen()
        if let notice { PanelArt(clock: clock).notice(notice, y: 7.4, pen.tone.fire, with: &pen) }
        return pen.frame
    }

    /// `trip` is there when the fight is part of the story.
    func pen(trip: QuestDisplay.Trip? = nil) -> Pen {
        var pen = Pen(on: diorama().printed())
        paintNumbers(with: &pen)
        if !hero.hasFainted { paintCrosshair(with: &pen) }
        QuestDisplay(quest: self, trip: trip).paint(with: &pen)
        return pen
    }

    /// The world as it is right now.
    func diorama() -> Diorama {
        let passers = [hero.position] + foes.filter(\.isAwake).map(\.position)
        var world = PlaceArt.of(place).diorama(eye: camera.eye(at: clock), clock: clock, passers: passers)
        if deadeye != nil {
            // Everything but the shots fades.
            world.moonlight *= 0.45
            world.dusk *= 0.6
        }
        for cover in covers {
            let model = ThingModels.cover(cover, clock: clock), ahead = (cover.position.y - hero.position.y) * 2
            // Whatever stands between you and the hero lets you look through.
            let isInTheWay = ahead > 0 && ahead < 26 && abs(cover.position.x - hero.position.x) < cover.radius + 4
            world.add(isInTheWay ? model.faint : model, at: cover.position.raised(), size: 0.86)
            world.shade(at: cover.position.raised(), halfWidth: cover.radius + 1)
        }
        addTreasures(to: &world)
        for drop in drops { add(drop, to: &world) }
        for foe in foes { add(foe, to: &world) }
        addHero(to: &world)
        for shot in shots {
            let spot = shot.position.moved(shot.heading, by: shot.speed * unplayedTime)
            world.add(ThingModels.shot(shot, clock: clock), at: spot.raised(5.5), facing: shot.heading)
            world.shade(at: spot.raised(5.5), halfWidth: 2.5)
            if shot.kind == .fireball { world.lamp(at: spot.raised(6), Ink(0xF79A3C), reach: 15, 1.5) }
        }
        for effect in effects { effect.show(in: &world, age: effect.age(at: clock), clock: clock) }
        if let act = hero.act, !act.hasLanded { addPreparations(for: act, to: &world) }
        return world
    }

    /// Where something that moves is at this very moment, a little past the last step.
    private func now(_ position: Position, _ velocity: Velocity) -> Position { position.moved(velocity, for: unplayedTime) }

    private func addTreasures(to world: inout Diorama) {
        if let chest {
            world.add(ThingModels.chest(isOpen: chest.isOpen, clock: clock), at: chest.position.raised())
            world.shade(at: chest.position.raised(), halfWidth: 5)
        }
        if let lockedChest {
            world.add(ThingModels.chest(isOpen: lockedChest.isOpen, isLocked: true, clock: clock), at: lockedChest.position.raised())
            world.shade(at: lockedChest.position.raised(), halfWidth: 5)
        }
        if mission != nil, isCleared {
            let up = min(1, (clock - stageBeganAt) / 0.8)
            world.add(ThingModels.flag(up: up * up * (3 - 2 * up), clock: clock), at: Self.flag.raised())
            world.shade(at: Self.flag.raised(), halfWidth: 3)
            world.lamp(at: Self.flag.raised(20), Ink(0xFFC45C), reach: 16, 1.2 * up)
        }
    }

    // MARK: You

    private func addHero(to world: inout Diorama) {
        // Blinks while nothing can hurt it.
        let isBlinking = clock - hero.hurtAt < 0.7 && clock >= hero.hurtAt && Int(clock * 14) % 2 == 0
        guard !isBlinking || hero.hasFainted else { return }
        let heroClass = hero.gear.heroClass, isGuarding = hero.isGuarding(at: clock)
        let turn = hero.isGunOut(at: clock) || isGuarding ? hero.aim : hero.facing
        var blob = BlobModel(color: hero.isFurious(at: clock) ? Ink(0xFF7A4A) : heroClass.color, word: .mochi)
        let pace = min(1, hero.velocity.speed / 40), steps = clock * 11
        blob.stride = pace > 0.1 && !hero.hasFainted ? steps : nil
        if hero.hasFainted || (clock + 0.5).truncatingRemainder(dividingBy: 3.7) < 0.11 { blob.eyes = .closed }

        var model = blob.model()
        let sinceStrike = clock - hero.struckAt
        heroClass.dress(&model, blob, strike: min(1, sinceStrike / 0.2), isMirrored: hero.strikes % 2 == 0, isGuarding: isGuarding)
        if !hero.hasFainted { holdRevolver(blob, turn: turn, raise: raisedArm, sinceShot: clock - hero.shotAt, hammer: hammer, on: &model) }
        if hero.isHidden(at: clock) { model = model.faint }

        let hop = hero.hasFainted ? 0 : abs(sin(steps)) * 2 * pace, up = hop + hero.height(at: clock)
        let isDucked = isHeroHiding && !hero.isMoving && !foes.isEmpty
        let kick = 0.14 * exp(-(clock - hero.shotAt) * 9), breath = sin(clock * 2.6) * 0.02, bounce = (abs(sin(steps)) - 0.5) * 0.18 * pace
        let stretch = max(0.45, 1 + breath + bounce - kick - (isDucked ? 0.3 : 0) - (hero.hasFainted ? 0.4 : 0) + (hero.isLeaping ? 0.12 : 0))
        let spot = now(hero.position, hero.velocity)
        world.add(model, at: spot.raised(up), facing: turn, stretch: stretch, lean: hero.velocity.x * -0.0045 + hero.aim.x * kick)
        world.shade(at: spot.raised(up), halfWidth: 5.4)
        addScarf(to: &world, up: up, stretch: stretch)
        if heroClass == .mage { world.lamp(at: spot.raised(13 + up), heroClass.color, reach: 10, 0.5) }
        if hero.isFurious(at: clock) { world.lamp(at: spot.raised(6), Ink(0xFF6A3A), reach: 13, 0.9 + 0.3 * sin(clock * 17)) }
    }

    /// From 0 at rest to 1 all the way back.
    private var hammer: Double {
        guard let act = hero.act, act.kind == .shoot, !act.hasLanded else { return 0 }
        return min(1, (clock - act.startedAt) / Act.hammerTime)
    }

    /// Low until it is raised. The barrel jumps up with each shot and settles again.
    private func holdRevolver(_ blob: BlobModel, turn: Heading, raise: Double, sinceShot: Double, hammer: Double, on model: inout Model) {
        let ease = raise * raise * (3 - 2 * raise), kick = 0.9 * exp(-sinceShot * 8)
        // Tipping the top toward the viewer points the barrel down.
        let angle = Float((1 - ease) * 1.05 - kick), hand = blob.hand + Vector(0, Float(-1.4 * (1 - ease)), Float(ease * 1.6 - kick * 1.6))
        var gun = Model()
        for solid in Tools3D.revolver(hammer: hammer, flash: max(0, 1 - sinceShot * 13)).solids { gun.append(solid.tipped(by: angle)) }
        model.add(gun, at: hand)
        model.ball(Double(hand.x), Double(hand.y) - 0.4, Double(hand.z) - 0.8, 1.35, blob.limb)
    }

    /// Up during the wind-up, out for a moment after the shot, then down.
    private var raisedArm: Double {
        if deadeye != nil { return 1 }
        if let act = hero.act, act.kind == .shoot, !act.hasLanded {
            let wasUp = max(0, 1 - max(0, clock - act.startedAt - (hero.shotAt + 0.5 - act.startedAt)) * 5)
            return max(min(1, act.progress(at: clock) * 3.2), clock - hero.shotAt < 0.9 ? wasUp : 0)
        }
        return max(0, min(1, 1 - (clock - hero.shotAt - 0.5) * 5))
    }

    /// The tail of the scarf flies behind, and the rest is wound around the neck.
    private func addScarf(to world: inout Diorama, up: Double, stretch: Double) {
        guard !hero.isHidden(at: clock) else { return }
        let cloth = Material(Ink(0xD9A25A), 0.7, edge: Ink(0xFFC45C)), high = Float((5.6 + up) * stretch)
        var model = Model()
        for (index, pair) in zip(scarf.knots, scarf.knots.dropFirst()).enumerated() {
            func spot(_ knot: Scarf.Knot) -> Vector { Vector(Float(knot.x), max(0.6, high - Float(knot.y - hero.position.y * 2) * 0.5), Float(hero.position.y * 2 + (knot.y - hero.position.y * 2) * 0.5 - 1.5)) }
            model.rod(spot(pair.0), spot(pair.1), 2 - Double(index) * 0.13, cloth)
        }
        world.add(model, at: .zero)
    }

    /// What shows before a power lands: where the leap ends, and what falls from the sky.
    private func addPreparations(for act: Act, to world: inout Diorama) {
        let share = act.progress(at: clock)
        switch act.power {
        case .slam: circle(at: act.target, Self.slamReach * share, "+", hero.gear.heroClass.color, in: &world)
        case .meteor:
            circle(at: act.target, Self.meteorReach, "x", Ink(0xF7923C), in: &world)
            circle(at: act.target, Self.meteorReach * (1 - share), "*", Ink(0xFFC45C), in: &world)
            let fall = Float(1 - share * share), rock = act.target.raised(3) + Vector(-46, 78, -30) * fall
            var model = Model()
            model.ball(0, 0, 0, 5.6, Material(Ink(0x8A6A5C), 0.7, edge: Ink(0xF7923C), shining: 0.35).rough)
            for tail in 1..<8 { model.ball(Double(tail) * -2.4, Double(tail) * 4, Double(tail) * -1.6, 5.4 - Double(tail) * 0.6, .light(tail < 4 ? Ink(0xFFC45C) : Ink(0xE0602A), 1.2 - Float(tail) * 0.1)) }
            world.add(model, at: rock)
            world.lamp(at: rock, Ink(0xF79A3C), reach: 34, 2)
        default: break
        }
    }

    private func circle(at spot: Position, _ radius: Double, _ letter: String, _ color: Ink, in world: inout Diorama) {
        let count = Int(radius * 2) + 6
        for index in 0..<count {
            let angle = Double(index) / Double(count) * 2 * .pi + clock
            world.write(letter, at: spot.raised(0.4) + Vector(Float(cos(angle) * radius), 0, Float(sin(angle) * radius)), color)
        }
    }

    // MARK: Foes

    private func add(_ foe: Foe, to world: inout Diorama) {
        let position = now(foe.position, foe.velocity), id = Double(foe.id), time = clock + id * 0.37
        guard foe.isAwake else { return add(Drop(kind: .gold(1), droppedAt: clock, position: position), to: &world) }
        let arrival = min(1, (clock - foe.arrivedAt) / Foe.arrivalTime), growth = foe.growth(at: clock)
        let isStunned = foe.isReeling(at: clock)
        var model: Model, turn: Heading, stretch = 1 + 0.04 * sin(time * 7), hop = abs(sin(time * 5)) * min(1, foe.velocity.speed / 8) * 1.6
        if let gunfight = foe.gunfight {
            (model, turn, stretch) = hacker(foe, gunfight, time)
        } else {
            model = EnemyModels(clock: time, isPassing: foe.isPassing(at: clock)).model(of: foe.enemy)
            // Turned toward the hero, but never so far that you can't see a face.
            let toHero = foe.position.heading(to: quarry)
            turn = Heading(toHero.x * 0.75, max(0.55, toHero.y * 0.4 + 0.75))
            if foe.enemy.id == .raceCondition, foe.velocity.speed > 12 { turn = foe.velocity.heading }
            if foe.enemy.isBoss { hop = 0 }
        }
        let isFaint = foe.enemy.movement == .sneaks && hero.facing.agreement(with: hero.position.heading(to: foe.position)) > 0.2
        if isFaint { model = model.faint }
        if clock < foe.slowedUntil { model = model.tinted(Ink(0x8CC8FF), 0.45) }
        if clock - foe.hurtAt < 0.09 { model = model.flashed }
        // Lands heavily, and wobbles when it is stunned.
        let lean = isStunned ? sin(clock * 19) * 0.12 : max(-0.2, min(0.2, foe.velocity.x * -0.006)) * (foe.enemy.isBoss ? 0.5 : 1)
        world.add(model, at: position.raised(hop), facing: turn, size: growth, stretch: max(0.06, stretch * arrival), lean: lean)
        world.shade(at: position.raised(hop), halfWidth: foe.enemy.halfWidth * growth, strength: isFaint ? 0.2 : 0.75)
        if arrival < 1 { circle(at: position, foe.radius(at: clock) * (1.4 - arrival * 0.5), "^", foe.enemy.color, in: &world) }

        let top = (foe.enemy.isBoss ? 25 : 13) * growth
        if isStunned { for star in 0..<3 {
            let angle = clock * 7 + Double(star) * 2.1
            world.write("*", at: position.raised(top) + Vector(Float(cos(angle) * 5), 0, Float(sin(angle) * 5)), Ink(0xFFE28A), isOnTop: true)
        } }
        if let rush = foe.rush, rush.isWindingUp(at: clock) { addLane(of: rush, radius: foe.radius(at: clock), from: position, to: &world) }
        if let gunfight = foe.gunfight, case .aiming(let start) = gunfight.phase { addLaser(of: foe, gunfight, since: start, to: &world) }
        if foe.shield.isUp, arrival >= 1 { addShield(of: foe, at: position, to: &world) }
        if !foe.enemy.isBoss, foe.health < foe.maxHealth { addHealth(of: foe, at: position.raised(top), to: &world) }
        if let deadeye, deadeye.marks.prefix(deadeye.marksShown).contains(foe.id) {
            world.write("\\ /", at: position.raised(8.6), Ink(0xFF5A5A), brightness: 1.3, isOnTop: true)
            world.write("X", at: position.raised(6.8), Ink(0xFF5A5A), brightness: 1.3, isOnTop: true)
            world.write("/ \\", at: position.raised(5), Ink(0xFF5A5A), brightness: 1.3, isOnTop: true)
        }
    }

    private func hacker(_ foe: Foe, _ gunfight: Gunfight, _ time: Double) -> (Model, Heading, stretch: Double) {
        var blob = foe.enemy.blob, raise = 0.0, sinceShot = 10.0, stretch = 1 + sin(time * 2.6) * 0.02
        let isRunning = foe.velocity.speed > 8 && !gunfight.isPeeking
        blob.stride = isRunning ? time * 12 : nil
        switch gunfight.phase {
        case .running: break
        case .hiding: stretch = 0.68
        case .aiming(let start):
            raise = min(1, (clock - start) / 0.25)
            stretch = 1 - 0.32 * max(0, 1 - (clock - start) / 0.2)
        case .shooting(_, let next):
            raise = 1
            sinceShot = max(0, clock - next + 0.24)
        }
        let turn = isRunning ? foe.velocity.heading : (gunfight.isPeeking ? gunfight.aim : foe.position.heading(to: quarry))
        var model = blob.model()
        holdRevolver(blob, turn: turn, raise: raise, sinceShot: sinceShot, hammer: 0, on: &model)
        return (model, turn, stretch)
    }

    /// The line that shows where the shot will go. It blinks when it is about to.
    private func addLaser(of foe: Foe, _ gunfight: Gunfight, since start: Double, to world: inout Diorama) {
        let isLocked = clock - start > difficulty.aimTime - difficulty.lockTime
        guard !isLocked || Int(clock * 24) % 2 == 0 else { return }
        for step in 0..<(isLocked ? 46 : 26) {
            world.write(isLocked ? "=" : "-", at: foe.position.moved(gunfight.aim, by: 10 + Double(step) * (isLocked ? 1.7 : 3)).raised(5.6), Ink(0xFF4B4B), brightness: isLocked ? 1.2 : 0.75)
        }
    }

    /// The ground a charging boss is about to cross, as wide as the boss. It blinks once the direction is settled.
    private func addLane(of rush: Rush, radius: Double, from position: Position, to world: inout Diorama) {
        let isLocked = rush.isLocked(at: clock), length = Rush.speed * Rush.length + radius, side = rush.heading.turned(by: .pi / 2)
        guard !isLocked || Int(clock * 20) % 2 == 0 else { return }
        let arrow = abs(rush.heading.x) > abs(rush.heading.y) ? (rush.heading.x > 0 ? ">" : "<") : (rush.heading.y > 0 ? "v" : "^")
        for reach in stride(from: radius + (clock * 40).truncatingRemainder(dividingBy: 5), to: length, by: 5) {
            for off in stride(from: -radius, through: radius, by: radius / 2) {
                world.write(abs(off) >= radius ? "#" : arrow, at: position.moved(rush.heading, by: reach).moved(side, by: off).raised(0.3), Ink(0xFF4B4B), brightness: isLocked ? 1.2 : 0.7)
            }
        }
    }

    /// A bubble that thins out while it takes hits.
    private func addShield(of foe: Foe, at position: Position, to world: inout Diorama) {
        let share = foe.shield.left / foe.shield.full, isHit = clock - foe.shield.hurtAt < 0.1, radius = foe.radius(at: clock) * (foe.enemy.isBoss ? 1.25 : 1.6)
        var bubble = Model()
        var skin = Material.bubble(isHit ? .white : Ink(0x5CB4FF), Float(0.35 + 0.65 * share))
        skin.isFaint = share < 0.35
        bubble.ball(0, radius * (foe.enemy.isBoss ? 0.95 : 0.8), 0, radius, skin)
        world.add(bubble, at: position.raised())
    }

    private func addHealth(of foe: Foe, at spot: Vector, to world: inout Diorama) {
        let cells = 8, left = Int((foe.health / foe.maxHealth * Double(cells)).rounded(.up))
        world.write("[" + String(repeating: "#", count: left) + String(repeating: ".", count: cells - left) + "]", at: spot, GaugeArt.health, brightness: 1.1, isOnTop: true)
    }

    private func add(_ drop: Drop, to world: inout Diorama) {
        let age = clock - drop.droppedAt
        if age > Drop.lifetime - 3 && Int(clock * 6) % 2 == 0 { return }
        let up = 0.6 + 0.5 * sin(clock * 3 + drop.position.x) + 5 * abs(cos(min(1, age * 1.8) * 1.5 * .pi)) * max(0, 1 - age * 1.8)
        world.add(ThingModels.drop(drop.kind, clock: clock + drop.position.x), at: drop.position.raised(up))
        world.shade(at: drop.position.raised(up), halfWidth: 2.4)
    }

    // MARK: On top of the world

    private func paintNumbers(with pen: inout Pen) {
        let eye = camera.eye(at: clock)
        for foe in foes { if let gunfight = foe.gunfight, case .aiming = gunfight.phase, let spot = eye.onScreen(foe.position.raised(15.5))?.place {
            // Somebody is about to shoot.
            pen.write("!", x: spot.x, y: spot.y, size: 2.2, pen.tone.danger)
        } }
        for effect in effects {
            guard case .number(let text, let tint) = effect.kind else { continue }
            let age = effect.age(at: clock)
            guard let spot = eye.onScreen(effect.position.raised(6 + 6 * (1 - pow(1 - age, 3))))?.place else { continue }
            let color: Ink, size: Double
            switch tint {
            case .damage: (color, size) = (.white, 1.7)
            case .pain: (color, size) = (pen.tone.danger, 2.2)
            case .gold: (color, size) = (pen.tone.fire, 1.4)
            case .healing: (color, size) = (pen.tone.good, 1.7)
            case .shield: (color, size) = (pen.tone.shield, 1.6)
            case .quiet: (color, size) = (pen.tone.gray(0.5), 1.3)
            }
            pen.write(text, x: spot.x, y: spot.y, size: size * (1 + 0.5 * exp(-age * 14)), color, opacity: min(1, (1 - age) * 2.5))
        }
    }

    /// Closes in while the hammer goes back, and jumps open with the bang.
    private func paintCrosshair(with pen: inout Pen) {
        guard !foes.isEmpty, let spot = camera.eye(at: clock).onScreen(crosshair.raised(4.5))?.place else { return }
        var radius = 2.6 + 3 * exp(-(clock - hero.shotAt) * 7), strength = 0.75
        if let act = hero.act, act.kind == .shoot, !act.hasLanded {
            // Snaps shut with the click, then holds still until the bang.
            radius = act.hasClicked ? 1.5 : 2.6
            strength = 1
        }
        let color = pen.tone.gray(strength)
        pen.write("+", x: spot.x, y: spot.y, size: 1.2, color)
        for (code, x, y) in [("[", -1.0, 0.0), ("]", 1, 0), ("v", 0, -1), ("^", 0, 1)] { pen.write(code, x: spot.x + x * radius, y: spot.y + y * radius * 0.62, size: 1.3, color) }
    }
}
