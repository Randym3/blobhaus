import Foundation

/// The blob you play.
struct Hero: Sendable {
    static let radius = 5.0
    static let swordReach = 17.0
    static let chambers = 6
    private static let speed = 42.0
    private static let dashSpeed = 130.0
    /// How long you stay out in the open after a shot.
    private static let peekTime = 0.35

    let gear: Gear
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
    private(set) var swungAt = -10.0
    private(set) var shotAt = -10.0
    private(set) var dashedAt = -10.0
    private var peeksUntil = 0.0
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
    /// Just after a hit or during a dash, nothing hurts.
    func isSafe(at now: Double) -> Bool { now - hurtAt < 0.7 || isDashing(at: now) }
    /// Leaning out from behind cover to attack.
    func isPeeking(at now: Double) -> Bool { now < peeksUntil }
    /// The revolver stays out for a moment after a shot.
    func isGunOut(at now: Double) -> Bool { act?.kind == .shoot || act?.kind == .reload || now - shotAt < 0.8 }

    // MARK: Moving

    mutating func move(_ heading: Heading, by seconds: Double, now: Double) {
        if heading != .still { facing = heading }
        if isDashing(at: now) {
            velocity = Velocity(facing, speed: Self.dashSpeed)
        } else {
            var speed = Self.speed
            if isSlow(at: now) { speed *= 0.5 }
            if act?.kind == .shoot || act?.kind == .reload { speed *= 0.55 }
            // Quick to start, a little slide to stop.
            velocity.approach(Velocity(heading, speed: speed), grip: heading == .still ? 8 : 12, seconds: seconds)
        }
        position = position.moved(velocity, for: seconds)
    }

    /// Breaks off whatever was winding up.
    mutating func dash(now: Double) {
        guard now - dashedAt >= 0.9 else { return }
        dashedAt = now
        act = nil
    }

    // MARK: Attacking

    static func cost(of kind: Act.Kind) -> Double {
        switch kind {
        case .fireball: return 16
        case .lightning: return 38
        case .sword, .shoot, .reload: return 0
        }
    }

    func canStart(_ kind: Act.Kind) -> Bool {
        guard act == nil, focus >= Self.cost(of: kind) else { return false }
        switch kind {
        case .shoot: return rounds > 0
        case .reload: return rounds < Self.chambers
        case .sword, .fireball, .lightning: return true
        }
    }

    mutating func start(_ kind: Act.Kind, now: Double) {
        guard canStart(kind) else { return }
        let act = Act(kind: kind, startedAt: now)
        self.act = act
        if kind != .reload { peeksUntil = now + act.windUp + Self.peekTime }
    }

    /// True once per shot, at the moment the hammer is all the way back.
    mutating func cockHammer(now: Double) -> Bool {
        guard let act, act.kind == .shoot, !act.hasClicked, now - act.startedAt >= Act.hammerTime else { return false }
        self.act?.hasClicked = true
        return true
    }

    /// Moves the current act along. Returns its kind at the moment it lands.
    mutating func continueAct(now: Double) -> Act.Kind? {
        guard var current = act else { return nil }
        if current.isOver(at: now) {
            act = nil
            return nil
        }
        guard !current.hasLanded, current.progress(at: now) >= 1 else { return nil }
        current.hasLanded = true
        act = current
        focus -= Self.cost(of: current.kind)
        switch current.kind {
        case .shoot:
            rounds -= 1
            shotAt = now
            velocity.kick(aim.reversed, by: 42)
        case .reload: rounds = Self.chambers
        case .sword: swungAt = now
        case .fireball, .lightning: break
        }
        return current.kind
    }

    mutating func face(_ heading: Heading) { facing = heading }
    mutating func aim(_ heading: Heading) { aim = heading }

    // MARK: Health and focus

    mutating func recover(by seconds: Double) { refocus(gear.focusPerSecond * seconds) }
    mutating func hurt(_ damage: Double, now: Double) {
        health = max(0, health - damage)
        hurtAt = now
    }
    mutating func slowDown(until time: Double) { slowUntil = time }
    mutating func heal(_ amount: Double) { health = min(gear.health, health + amount) }
    mutating func refocus(_ amount: Double) { focus = min(gear.focus, focus + amount) }
}
