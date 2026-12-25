/// One stop on the map.
struct Stage: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        /// One wave after the other.
        case fights([[Enemy.ID]])
        /// A tent with a shop.
        case camp
    }

    let world: Int
    let number: Int
    let place: Place
    let kind: Kind
    /// The hero should be about this far along.
    var level = 1
    /// What is in the chest.
    var treasure: Item?

    var id: String { "\(world)-\(number)" }

    var hasBoss: Bool {
        guard case .fights(let groups) = kind else { return false }
        return groups.joined().contains { Enemy.named($0).isBoss }
    }
}

extension Stage {
    /// Both worlds in walking order. Each stop opens the next one.
    static let all: [Stage] = [
        Stage(world: 1, number: 1, place: .backlogFields, kind: .fights([[.bug], [.typo, .typo], [.bug, .typo]]), level: 1, treasure: .potion),
        Stage(world: 1, number: 2, place: .backlogFields, kind: .fights([[.meetingInvite], [.nullPointer, .typo], [.scriptKiddie]]), level: 2, treasure: .ether),
        Stage(world: 1, number: 3, place: .backlogFields, kind: .fights([[.bug, .bug, .typo], [.scopeCreep]]), level: 3, treasure: .potion),
        Stage(world: 1, number: 4, place: .legacyWoods, kind: .camp),
        Stage(world: 1, number: 5, place: .legacyWoods, kind: .fights([[.zombieProcess, .bug], [.spaghettiCode], [.mergeConflict]]), level: 5, treasure: .tonic),
        Stage(world: 1, number: 6, place: .legacyWoods, kind: .fights([[.techDebt, .zombieProcess], [.blackHat], [.spaghettiCode, .mergeConflict]]), level: 7, treasure: .bomb),
        Stage(world: 1, number: 7, place: .legacyWoods, kind: .fights([[.blackHat, .zombieProcess], [.monolith]]), level: 8, treasure: .potion),

        Stage(world: 2, number: 1, place: .dependencySwamp, kind: .fights([[.memoryLeak, .memoryLeak], [.raceCondition], [.mysteryPackage, .mysteryPackage]]), level: 10, treasure: .ether),
        Stage(world: 2, number: 2, place: .dependencySwamp, kind: .fights([[.infiniteLoop, .raceCondition], [.ransomer], [.memoryLeak, .mysteryPackage, .infiniteLoop]]), level: 11, treasure: .bomb),
        Stage(world: 2, number: 3, place: .dependencySwamp, kind: .fights([[.ransomer, .infiniteLoop], [.dependencyHell]]), level: 12, treasure: .spareHeart),
        Stage(world: 2, number: 4, place: .productionCave, kind: .camp),
        Stage(world: 2, number: 5, place: .productionCave, kind: .fights([[.flakyTest, .spamBot], [.phishingEmail], [.heisenbug, .flakyTest]]), level: 14, treasure: .tonic),
        Stage(world: 2, number: 6, place: .productionCave, kind: .fights([[.zeroDay], [.spamBot, .heisenbug, .flakyTest], [.zeroDay, .phishingEmail]]), level: 15, treasure: .spareHeart),
        Stage(world: 2, number: 7, place: .productionCave, kind: .fights([[.zeroDay, .heisenbug], [.deadline]]), level: 17, treasure: .potion),
    ]

    static func named(_ id: String) -> Stage { all.first { $0.id == id } ?? all[0] }

    var index: Int { Stage.all.firstIndex(of: self)! }
}

extension Stage {
    /// Enough of them for a gunfight: small ones come in twos.
    var waves: [[Enemy.ID]] {
        guard case .fights(let groups) = kind else { return [] }
        let crowds = groups.map { group in
            let small = group.filter { !Enemy.named($0).isBoss && !Enemy.named($0).isHacker }
            return Array((group + small).prefix(7))
        }
        // Everybody from before comes back together, just before the end.
        let reunion = Array(groups.dropLast().joined()) + crowds[0]
        return crowds.dropLast() + [Array(reunion.prefix(7))] + crowds.suffix(1)
    }

    // Everything here keeps up with a hero who has the level this stop is meant for.
    // To see what a change does, run `blobhaus-frames balance 0.35 1 mage`.

    /// What the health of enemies is multiplied by.
    var toughness: Double { 2 + 0.15 * Double(level - 1) }
    /// What their hits are multiplied by.
    var bite: Double { 2 + 0.125 * Double(level - 1) }
    /// Bosses are strong to begin with.
    var bossToughness: Double { toughness * 0.45 }
    var bossBite: Double { bite * 0.5 }

    /// Everything there is to learn here. One time through is about enough for the next stop.
    private var lesson: Int {
        let next = Stage.all.dropFirst(index + 1).first { $0.kind != .camp }?.level ?? level + 2
        return Int(Double(Level.experience(for: next) - Level.experience(for: level)) * 1.15)
    }

    /// The share of the lesson that one enemy is worth.
    func experience(for id: Enemy.ID) -> Int {
        func weight(_ id: Enemy.ID) -> Double {
            let enemy = Enemy.named(id)
            return enemy.isBoss ? 6 : (enemy.isHacker ? 2 : 1)
        }
        let everyone = waves.joined()
        // Whoever a boss calls for help has nothing to teach.
        guard everyone.contains(id) else { return 0 }
        return max(1, Int((Double(lesson) * weight(id) / everyone.reduce(0) { $0 + weight($1) }).rounded()))
    }
}
