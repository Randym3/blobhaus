/// One stop of the story: who waits there, and what there is to find. Without a mission, a quest goes on and on.
struct Mission: Sendable {
    let place: Place
    let waves: [[Enemy.ID]]
    /// What the health and the hits of enemies are multiplied by. Later stops are harder, about as fast as the hero grows.
    var toughness = 1.0, bite = 1.0
    var bossToughness = 1.0, bossBite = 1.0
    var treasure: Item?
    var isTreasureTaken = false
    var vault: Position?
    var isVaultOpen = false
    /// Each one gets the hero back up once.
    var spareHearts = 0
}

extension Quest {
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

    /// What the story wants to know about.
    enum Event: Equatable, Sendable {
        case defeated(Enemy.ID)
        case gold(Int)
        case opened(Item)
        case touchedLock
        case reachedFlag
        case usedSpareHeart
    }

    /// Goes up when the last wave is beaten.
    static let flag = Position(x: 137, y: 24)

    mutating func placeTreasures(of mission: Mission) {
        chest = mission.treasure.map { Chest(item: $0, position: covers.pushOut(Position(x: 88, y: 17), radius: 5), isOpen: mission.isTreasureTaken) }
        lockedChest = mission.vault.map { LockedChest(position: covers.pushOut($0, radius: 6), isOpen: mission.isVaultOpen) }
    }

    mutating func lookForTreasures() {
        if let chest, !chest.isOpen, chest.position.distance(to: hero.position) < 9 {
            self.chest?.isOpen = true
            foundAt = clock
            show(.sparkle, at: chest.position)
            events.append(.opened(chest.item))
        }
        // Nobody picks a lock while somebody shoots at them.
        guard let lockedChest, !lockedChest.isOpen, isCalm else { return }
        let distance = lockedChest.position.distance(to: hero.position)
        if lockedChest.isWaiting, distance < 9 {
            self.lockedChest?.isWaiting = false
            events.append(.touchedLock)
        }
        if distance > 13 { self.lockedChest?.isWaiting = true }
    }

    mutating func openLock() { lockedChest?.isOpen = true }

    /// Hands over what happened, once.
    mutating func takeEvents() -> [Event] {
        defer { events = [] }
        return events
    }

    public mutating func takeCues() -> [Cue] {
        defer { cues = [] }
        return cues
    }

    /// A new level in the middle of a fight.
    mutating func grow(into gear: Gear) {
        hero.grow(into: gear)
        show(.sparkle, at: hero.position)
        show(.ring(radius: 26), at: hero.position)
    }

    // MARK: Things from the bag

    /// Potions heal, ether brings focus, and so on. Spare hearts work by themselves.
    mutating func use(_ item: Item) {
        let above = Position(x: hero.position.x, y: hero.position.y - 6)
        switch item {
        case .potion:
            hero.heal(hero.gear.health * 0.5)
            show(.sparkle, at: hero.position)
            show(.number("+\(Int(hero.gear.health * 0.5))", .healing), at: above)
        case .ether:
            hero.refocus(hero.gear.focus * 0.5)
            show(.number("focus!", .healing), at: above)
        case .tonic:
            hero.hurry(until: clock + 20)
            show(.number("quick!", .healing), at: above)
        case .bomb:
            show(.blast(radius: 40), at: hero.position)
            camera.shake(1)
            play(.quake)
            for index in foes.indices where foes[index].position.distance(to: hero.position) < 70 { hurt(index, 40 + hero.gear.firstDamage, push: 8) }
        case .smokeBall: disappear(for: 5)
        case .spareHeart: break
        }
    }
}
