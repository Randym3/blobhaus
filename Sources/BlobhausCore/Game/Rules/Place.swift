/// The outside world is four small screens in a row, starting at the front door.
public enum Place: String, CaseIterable, Codable, Sendable {
    case backlogFields, legacyWoods, dependencySwamp, productionCave

    public var name: String {
        switch self {
        case .backlogFields: return "Backlog Fields"
        case .legacyWoods: return "Legacy Woods"
        case .dependencySwamp: return "Dependency Swamp"
        case .productionCave: return "Production Cave"
        }
    }

    /// Who comes at you, wave by wave. The boss is always last.
    var waves: [[Enemy.ID]] {
        switch self {
        case .backlogFields:
            return [
                [.bug, .bug, .bug, .typo, .typo],
                [.scriptKiddie, .scriptKiddie, .nullPointer, .bug, .meetingInvite],
                [.scopeCreep],
            ]
        case .legacyWoods:
            return [
                [.zombieProcess, .zombieProcess, .spaghettiCode, .mergeConflict],
                [.blackHat, .blackHat, .techDebt, .mergeConflict, .spaghettiCode],
                [.monolith, .zombieProcess],
            ]
        case .dependencySwamp:
            return [
                [.memoryLeak, .mysteryPackage, .mysteryPackage, .raceCondition],
                [.ransomer, .ransomer, .infiniteLoop, .infiniteLoop, .raceCondition],
                [.dependencyHell],
            ]
        case .productionCave:
            return [
                [.flakyTest, .flakyTest, .spamBot, .phishingEmail],
                [.zeroDay, .zeroDay, .heisenbug, .phishingEmail, .flakyTest],
                [.deadline],
            ]
        }
    }

    var next: Place? {
        let all = Place.allCases
        let following = all.firstIndex(of: self)! + 1
        return all.indices.contains(following) ? all[following] : nil
    }
}
