/// One stop on the map.
struct Stage: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        /// Groups that walk around. Touch one and the fight starts.
        case fights([[Enemy.ID]])
        /// A tent with a shop.
        case camp
    }

    let world: Int
    let number: Int
    let place: Place
    let kind: Kind
    /// Of the enemies.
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
