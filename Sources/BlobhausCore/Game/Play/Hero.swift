import Foundation

/// The blob you play.
struct Hero: Sendable {
    static let radius = 5.0
    static let chambers = 6
    private static let speed = 42.0
    private static let dashSpeed = 130.0
    /// How far a leap goes.
    static let leapReach = 46.0
    /// How long you stay out in the open after a shot.
    private static let peekTime = 0.35

    private(set) var gear: Gear
    var position: Position
    private(set) var velocity = Velocity.still
    private(set) var facing = Heading.right
    /// Where the revolver points.
    private(set) var aim = Heading.right
    private(set) var act: Act?
    private(set) var rounds = Hero.chambers
    private(set) var health: Double
    private(set) var focus: Double
    private(set) var hurtAt = -10.0
    private(set) var shotAt = -10.0
    private(set) var dashedAt = -10.0
    private var peeksUntil = 0.0
    /// When each power can be used again.
    private var readyAt: [Power.Slot: Double] = [:]
    /// Which way the last strike went, so they alternate.
    private(set) var strikes = 0
    private(set) var struckAt = -10.0
    private(set) var guardUntil = -10.0
    private(set) var furyUntil = -10.0
    private(set) var hiddenUntil = -10.0
    /// Hands are quicker until then, thanks to a tonic.
    private(set) var hasteUntil = -10.0
    private var slowUntil = 0.0

    init(gear: Gear, position: Position) {
        self.gear = gear
        self.position = position
        health = gear.health
        focus = gear.focus
    }

    var hasFainted: Bool { health <= 0 }
    var isMoving: Bool { velocity.speed > 6 }

    func isDashing(at now: Double) -> Bool { now - dashedAt < 0.16 }
    func isSlow(at now: Double) -> Bool { now < slowUntil }
    /// Just after a hit, during a dash, and in the air, nothing hurts.
    func isSafe(at now: Double) -> Bool { now - hurtAt < 0.7 || isDashing(at: now) || isLeaping }
    var isLeaping: Bool { act?.power == .slam && act?.hasLanded == false }
    func isGuarding(at now: Double) -> Bool { now < guardUntil }
    func isFurious(at now: Double) -> Bool { now < furyUntil }
    func isHidden(at now: Double) -> Bool { now < hiddenUntil }

    /// Above the ground, while leaping.
    func height(at now: Double) -> Double {
        guard isLeaping, let act else { return 0 }
        let share = act.progress(at: now)
        return 4 * 17 * share * (1 - share)
    }
    /// Leaning out from behind cover to attack.
    func isPeeking(at now: Double) -> Bool { now < peeksUntil }
    /// The revolver stays out for a moment after a shot.
    func isGunOut(at now: Double) -> Bool { act?.kind == .shoot || act?.kind == .reload || now - shotAt < 0.8 }

    // MARK: Moving

    mutating func move(_ heading: Heading, by seconds: Double, now: Double) {
        if heading != .still { facing = heading }
        if isLeaping, let act {
            // Nothing steers a leap once it has begun.
            let share = min(1, act.progress(at: now) + seconds / act.windUp)
            let way = act.origin.heading(to: act.target), length = act.origin.distance(to: act.target)
            velocity = Velocity(way, speed: length / act.windUp)
            position = act.origin.moved(way, by: length * share)
            return
        }
        if isDashing(at: now) {
            velocity = Velocity(facing, speed: Self.dashSpeed)
        } else {
            var speed = Self.speed * gear.speed
            if isSlow(at: now) { speed *= 0.5 }
            if isHidden(at: now) { speed *= 1.25 }
            if act?.kind == .shoot || act?.kind == .reload || isGuarding(at: now) { speed *= 0.55 }
            // Quick to start, a little slide to stop.
            velocity.approach(Velocity(heading, speed: speed), grip: heading == .still ? 8 : 12, seconds: seconds)
        }
        position = position.moved(velocity, for: seconds)
    }

    /// Breaks off whatever was winding up. Rogues need less of a rest between two dashes.
    mutating func dash(now: Double) {
        guard now - dashedAt >= (gear.heroClass == .rogue ? 0.55 : 0.9), !isLeaping else { return }
        dashedAt = now
        act = nil
    }

    // MARK: Attacking

    func canStart(_ kind: Act.Kind, now: Double) -> Bool {
        guard act == nil else { return false }
        switch kind {
        case .shoot: return rounds > 0
        case .reload: return rounds < Self.chambers
        case .power(let power):
            let slot = gear.heroClass.slot(of: power)
            return gear.has(slot) && focus >= power.cost && now >= readyAt[slot] ?? 0
        }
    }

    /// From 1, just used, down to 0, ready.
    func rest(of slot: Power.Slot, at now: Double) -> Double {
        let pause = gear.heroClass.power(in: slot).pause
        return pause > 0 ? max(0, min(1, ((readyAt[slot] ?? 0) - now) / pause)) : 0
    }

    mutating func start(_ kind: Act.Kind, toward target: Position, now: Double) {
        guard canStart(kind, now: now) else { return }
        var act = Act(kind: kind, startedAt: now, target: target, origin: position)
        if now < hasteUntil { act.pace = 0.6 }
        self.act = act
        if kind != .reload { peeksUntil = now + act.windUp + Self.peekTime }
    }

    /// True once per shot, at the moment the hammer is all the way back.
    mutating func cockHammer(now: Double) -> Bool {
        guard let act, act.kind == .shoot, !act.hasClicked, now - act.startedAt >= Act.hammerTime else { return false }
        self.act?.hasClicked = true
        return true
    }

    /// Moves the current act along. Returns it at the moment it lands.
    mutating func continueAct(now: Double) -> Act? {
        guard var current = act else { return nil }
        if current.isOver(at: now) {
            act = nil
            return nil
        }
        guard !current.hasLanded, current.progress(at: now) >= 1 else { return nil }
        current.hasLanded = true
        act = current
        switch current.kind {
        case .shoot:
            rounds -= 1
            shotAt = now
            velocity.kick(aim.reversed, by: 42)
        case .reload: rounds = Self.chambers
        case .power(let power):
            let slot = gear.heroClass.slot(of: power)
            focus -= power.cost
            readyAt[slot] = now + power.pause
            if slot == .strike {
                struckAt = now
                strikes += 1
            }
        }
        return current
    }

    mutating func face(_ heading: Heading) { facing = heading }
    mutating func aim(_ heading: Heading) { aim = heading }
    mutating func raiseGuard(until time: Double) { guardUntil = time }
    mutating func rage(until time: Double) { furyUntil = time }
    mutating func hide(until time: Double) { hiddenUntil = time }
    mutating func hurry(until time: Double) { hasteUntil = time }
    mutating func reloadAtOnce() { rounds = Self.chambers }

    /// How much harder the next hit is. Hitting out of the shadows gives you away.
    mutating func takeAdvantage(now: Double) -> Double {
        let fury = isFurious(at: now) ? 1.5 : 1
        guard isHidden(at: now) else { return fury }
        hiddenUntil = now
        return fury * 2.2
    }

    /// Reaching a level feels good, so a good part of everything comes back.
    mutating func grow(into gear: Gear) {
        self.gear = gear
        heal(gear.health * 0.35)
        focus = gear.focus
    }

    /// Changes the numbers and nothing else, like a charm does.
    mutating func wear(_ gear: Gear) {
        health = min(gear.health, health + max(0, gear.health - self.gear.health))
        self.gear = gear
    }

    // MARK: Health and focus

    mutating func recover(by seconds: Double) { refocus(gear.focusPerSecond * seconds) }
    mutating func hurt(_ damage: Double, now: Double) {
        health = max(0, health - damage * gear.softening)
        hurtAt = now
    }
    mutating func getUp(now: Double) {
        health = gear.health * 0.5
        hurtAt = now + 1.5
        act = nil
    }
    mutating func slowDown(until time: Double) { slowUntil = time }
    mutating func heal(_ amount: Double) { health = min(gear.health, health + amount) }
    mutating func refocus(_ amount: Double) { focus = min(gear.focus, focus + amount) }
}
