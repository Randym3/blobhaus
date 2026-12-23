/// Something special a hero learns by reaching a level.
struct Skill: Equatable, Sendable {
    let level: Int
    var energy = 0.0
    var mana = 0.0
    let summary: String
    let action: Action

    var name: String { action.name }

    var price: String {
        [energy > 0 ? "\(Int(energy)) EN" : nil, mana > 0 ? "\(Int(mana)) MP" : nil].compactMap { $0 }.joined(separator: " ")
    }
}

extension HeroClass {
    func skills(at level: Int) -> [Skill] { skills.filter { $0.level <= level } }

    /// In the order they are learned. The last one comes with the last level.
    var skills: [Skill] {
        switch self {
        case .knight:
            return [
                Skill(level: 1, energy: 25, summary: "One heavy swing.", action: Action(name: "Power Strike", style: .slash, power: 1.8)),
                Skill(level: 3, energy: 35, summary: "Catch your breath and heal.", action: Action(name: "Second Wind", style: .gather, reach: .me, healing: 0.35)),
                Skill(level: 5, energy: 35, summary: "Hits every enemy.", action: Action(name: "Cleave", style: .quake, reach: .everyone, power: 1.15)),
                Skill(level: 8, energy: 30, summary: "Stuns, so the enemy misses a turn.", action: Action(name: "Shield Bash", style: .slash, power: 1.2, lasting: .init(ailment: .stunned, turns: 1))),
                Skill(level: 11, mana: 12, summary: "Hit harder for 4 turns.", action: Action(name: "War Cry", style: .gather, reach: .me, lasting: .init(ailment: .strong, turns: 4))),
                Skill(level: 14, mana: 14, summary: "Take less damage for 4 turns.", action: Action(name: "Iron Skin", style: .gather, reach: .me, lasting: .init(ailment: .tough, turns: 4))),
                Skill(level: 17, energy: 55, summary: "Jump up and come down hard.", action: Action(name: "Skyfall", style: .smash, power: 3.2)),
                Skill(level: 20, energy: 100, summary: "Splits the ground and stuns everyone.", action: Action(name: "Earthsplitter", style: .quake, reach: .everyone, power: 3.4, lasting: .init(ailment: .stunned, turns: 1))),
            ]
        case .mage:
            return [
                Skill(level: 1, mana: 6, summary: "A ball of fire.", action: Action(name: "Fireball", style: .spell(.fire), power: 1.45, school: .magic)),
                Skill(level: 3, mana: 7, summary: "Ice that slows its target down.", action: Action(name: "Frost", style: .spell(.ice), power: 1.2, school: .magic, lasting: .init(ailment: .slowed, turns: 3))),
                Skill(level: 5, mana: 9, summary: "Get health back.", action: Action(name: "Heal", style: .gather, reach: .me, healing: 0.45)),
                Skill(level: 8, mana: 14, summary: "Strikes every enemy.", action: Action(name: "Lightning", style: .spell(.lightning), reach: .everyone, power: 1.25, school: .magic)),
                Skill(level: 11, mana: 12, summary: "Take less damage for 4 turns.", action: Action(name: "Barrier", style: .gather, reach: .me, lasting: .init(ailment: .tough, turns: 4))),
                Skill(level: 14, energy: 45, summary: "Half of the damage heals you.", action: Action(name: "Drain", style: .spell(nil), power: 1.5, school: .magic, drains: true)),
                Skill(level: 17, mana: 26, summary: "Ice on everyone, and it slows them.", action: Action(name: "Blizzard", style: .spell(.ice), reach: .everyone, power: 1.8, school: .magic, lasting: .init(ailment: .slowed, turns: 3))),
                Skill(level: 20, energy: 100, mana: 30, summary: "The sky falls down.", action: Action(name: "Meteor", style: .meteor, reach: .everyone, power: 1.3, hits: 3, school: .magic)),
            ]
        case .rogue:
            return [
                Skill(level: 1, energy: 25, summary: "Three quick cuts.", action: Action(name: "Triple Cut", style: .slash, power: 0.62, hits: 3)),
                Skill(level: 3, energy: 25, summary: "Poison hurts every turn.", action: Action(name: "Poison Blade", style: .slash, power: 1.1, lasting: .init(ailment: .poisoned, turns: 4))),
                Skill(level: 5, energy: 15, summary: "Hit, and take gold or an item.", action: Action(name: "Steal", style: .slash, power: 0.8, steals: true)),
                Skill(level: 8, mana: 9, summary: "Half of all attacks miss you for 3 turns.", action: Action(name: "Smoke Veil", style: .gather, reach: .me, lasting: .init(ailment: .elusive, turns: 3))),
                Skill(level: 11, energy: 40, summary: "A knife for every enemy.", action: Action(name: "Fan of Knives", style: .knives, reach: .everyone, power: 1.3)),
                Skill(level: 14, mana: 14, summary: "Get turns sooner for 4 turns.", action: Action(name: "Quickstep", style: .gather, reach: .me, lasting: .init(ailment: .quick, turns: 4))),
                Skill(level: 17, energy: 55, summary: "Drop from above.", action: Action(name: "Shadow Drop", style: .smash, power: 2.9)),
                Skill(level: 20, energy: 100, summary: "Eight cuts, too fast to see.", action: Action(name: "Thousand Cuts", style: .slash, reach: .anyone, power: 0.95, hits: 8)),
            ]
        }
    }
}
