import Foundation

/// A stage you walk around in. Enemies are in sight, and touching a group starts the fight.
struct Field: Sendable {
    /// Enemies that fight together. You only see the first one.
    struct Group: Identifiable, Sendable {
        let id: Int
        let members: [Enemy.ID]
        let home: Position
        var position: Position
        var velocity = Velocity.still
        var heading = Heading.still
        var nextTurnAt = 0.0

        var leader: Enemy { members.map(Enemy.named).first(where: \.isBoss) ?? .named(members[0]) }
        /// How close you have to come to start the fight.
        var reach: Double { leader.isBoss ? 17 : 10 }
    }

    struct Chest: Sendable {
        let item: Item
        let position: Position
        var isOpen: Bool
    }

    /// The second chest, with a lock.
    struct LockedChest: Sendable {
        let position: Position
        var isOpen: Bool
        /// You have to step back before it asks again.
        var isWaiting = true
    }

    enum Event: Equatable, Sendable {
        case met(Group.ID)
        case opened(Item)
        case touchedLock
        case reachedFlag
    }

    /// Long enough to get away from whatever you ran from.
    static let safeTimeAfterRunning = 3.0
    static let safeTimeAfterWinning = 1.5
    static let flag = Position(x: 137, y: 24)
    private static let speed = 40.0
    private static let sight = 34.0

    let stage: Stage
    let covers: [Cover]
    private(set) var groups: [Group]
    private(set) var chest: Chest?
    private(set) var lockedChest: LockedChest?
    private(set) var position = Position(x: 18, y: 28)
    private(set) var velocity = Velocity.still
    private(set) var facing = Heading.right
    private(set) var clock = 0.0
    private(set) var camera: Camera
    /// Until then, nobody can touch the hero.
    private(set) var safeUntil = 1.0
    /// When the last group was beaten, and the flag went up.
    private(set) var clearedAt: Double?
    private(set) var foundAt = -10.0
    private var dice: Dice

    init(stage: Stage, chestIsOpen: Bool, lockIsOpen: Bool = false, seed: UInt64) {
        self.stage = stage
        dice = Dice(seed: seed)
        covers = stage.place.covers
        camera = Camera(on: position)
        var members: [[Enemy.ID]] = []
        if case .fights(let all) = stage.kind { members = all }
        // Spread from left to right. The last one stands in front of the flag.
        let spots = members.count == 2 ? [Position(x: 62, y: 29), Position(x: 114, y: 27)] : [Position(x: 60, y: 20), Position(x: 88, y: 34), Position(x: 116, y: 26)]
        let solid = covers
        groups = members.enumerated().map { index, members in
            let spot = solid.pushOut(spots[index % spots.count], radius: 7)
            return Group(id: index, members: members, home: spot, position: spot)
        }
        chest = stage.treasure.map { Chest(item: $0, position: solid.pushOut(Position(x: 88, y: 17), radius: 5), isOpen: chestIsOpen) }
        lockedChest = stage.vault.map { LockedChest(position: solid.pushOut($0.position, radius: 6), isOpen: lockIsOpen) }
    }

    var isSafe: Bool { clock < safeUntil }
    var isCleared: Bool { groups.isEmpty }

    mutating func beat(_ id: Group.ID) {
        groups.removeAll { $0.id == id }
        safeUntil = clock + Self.safeTimeAfterWinning
        if groups.isEmpty { clearedAt = clock }
    }

    mutating func openLock() { lockedChest?.isOpen = true }

    mutating func runAway() { safeUntil = clock + Self.safeTimeAfterRunning }

    mutating func advance(by seconds: Double, heading: Heading) -> Event? {
        clock += seconds
        if heading != .still { facing = heading }
        velocity.approach(Velocity(heading, speed: Self.speed), grip: heading == .still ? 8 : 12, seconds: seconds)
        position = covers.pushOut(position.moved(velocity, for: seconds), radius: Hero.radius)
        camera.follow(position.moved(facing, by: 7), seconds: seconds)
        for index in groups.indices { groups[index] = moved(groups[index], by: seconds) }

        if let chest, !chest.isOpen, chest.position.distance(to: position) < 9 {
            self.chest?.isOpen = true
            foundAt = clock
            return .opened(chest.item)
        }
        if let lockedChest, !lockedChest.isOpen {
            let distance = lockedChest.position.distance(to: position)
            if lockedChest.isWaiting, distance < 9 {
                self.lockedChest?.isWaiting = false
                // Nobody sneaks up on you while you have your head in a chest.
                safeUntil = max(safeUntil, clock + Self.safeTimeAfterWinning)
                return .touchedLock
            }
            if distance > 13 { self.lockedChest?.isWaiting = true }
        }
        if isCleared, position.distance(to: Self.flag) < 9 { return .reachedFlag }
        guard !isSafe, let met = groups.first(where: { $0.position.distance(to: position) < $0.reach }) else { return nil }
        return .met(met.id)
    }

    /// Strolls around its spot and comes for you when you are close. Never as fast as you are.
    private mutating func moved(_ group: Group, by seconds: Double) -> Group {
        var group = group
        let distance = group.position.distance(to: position)
        let sees = distance < Self.sight && !isSafe && group.home.distance(to: position) < 60
        var pace = 7.0
        if sees {
            group.heading = covers.way(to: position, from: group.position, radius: 6)
            pace = group.leader.isBoss ? 14 : 23
        } else if group.home.distance(to: group.position) > 16 {
            group.heading = covers.way(to: group.home, from: group.position, radius: 6)
        } else if clock >= group.nextTurnAt {
            group.nextTurnAt = clock + .random(in: 1...2.5, using: &dice)
            group.heading = Int.random(in: 0..<3, using: &dice) == 0 ? .still : Heading(angle: .random(in: 0..<(2 * .pi), using: &dice))
        }
        group.velocity.approach(Velocity(group.heading, speed: pace), grip: 6, seconds: seconds)
        group.position = covers.pushOut(group.position.moved(group.velocity, for: seconds), radius: 6)
        return group
    }
}
