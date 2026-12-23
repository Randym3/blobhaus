/// How an enemy fights when it is its turn. Who it is and what it looks like stays in the Bestiary.
struct FoeBook: Sendable {
    /// Each multiplies what is normal for the enemy's level.
    var toughness = 1.0
    var strength = 1.0
    var armor = 1.0
    var quickness = 1.0
    var weakness: Force?
    /// Used one after the other, so you can learn the pattern.
    let moves: [Action]
}

extension Enemy {
    func stats(at level: Int, on difficulty: Difficulty) -> Stats {
        let level = Double(level), book = self.book
        return Stats(
            health: (22 + 11 * level) * book.toughness * difficulty.health,
            mana: 0,
            attack: (9 + 2.3 * level) * book.strength,
            magic: (9 + 2.3 * level) * book.strength,
            defense: (8 + 1.7 * level) * book.armor,
            speed: (7.5 + 0.5 * level) * book.quickness
        )
    }

    func experience(at level: Int) -> Int { Int((5 + 3.6 * Double(level)) * (isBoss ? 4.5 : 0.5 + 0.5 * book.toughness)) }

    var book: FoeBook {
        let bite = Action(name: "Bite", style: .slash)
        let tackle = Action(name: "Tackle", style: .smash, power: 1.2)
        let gather = Action(name: "Gathers power", style: .gather, reach: .me, lasting: .init(ailment: .charged, turns: 2))
        func shots(_ count: Int) -> Action { Action(name: count == 1 ? "Shot" : "\(count) shots", style: .shoot, power: 1.3 / Double(count) + 0.15, hits: count) }

        switch id {
        // MARK: World 1
        case .bug: return FoeBook(toughness: 0.8, strength: 0.8, weakness: .fire, moves: [bite])
        case .typo: return FoeBook(toughness: 0.5, strength: 0.65, quickness: 1.35, weakness: .lightning, moves: [bite, Action(name: "Double bite", style: .slash, power: 0.6, hits: 2)])
        case .meetingInvite: return FoeBook(toughness: 1.1, strength: 0.85, weakness: .fire, moves: [Action(name: "Throw", style: .hurl("[@]")), Action(name: "Drowsy throw", style: .hurl("[z]"), power: 0.7, lasting: .init(ailment: .slowed, turns: 2))])
        case .nullPointer: return FoeBook(toughness: 0.8, strength: 1, quickness: 1.1, weakness: .lightning, moves: [Action(name: "Chill", style: .spell(.ice), power: 0.9), tackle])
        case .scriptKiddie: return FoeBook(toughness: 1.2, strength: 0.85, weakness: .ice, moves: [shots(1), gather, shots(1)])
        case .scopeCreep: return FoeBook(toughness: 4.8, strength: 1, armor: 1.05, quickness: 0.95, weakness: .fire, moves: [
            bite, Action(name: "Calls for more", style: .gather, reach: .me, summons: .typo), tackle, gather, Action(name: "Crush", style: .smash, power: 1.3),
        ])
        case .spaghettiCode: return FoeBook(toughness: 1.5, strength: 0.9, quickness: 0.8, weakness: .fire, moves: [Action(name: "Tangle", style: .slash, power: 0.8, lasting: .init(ailment: .slowed, turns: 2)), Action(name: "Whip", style: .slash, power: 0.5, hits: 3)])
        case .zombieProcess: return FoeBook(toughness: 0.75, strength: 0.95, quickness: 0.85, weakness: .fire, moves: [bite, Action(name: "Rotten bite", style: .slash, power: 0.7, lasting: .init(ailment: .poisoned, turns: 3))])
        case .mergeConflict: return FoeBook(toughness: 1.1, strength: 0.95, weakness: .lightning, moves: [Action(name: "Left and right", style: .slash, power: 0.65, hits: 2), tackle])
        case .techDebt: return FoeBook(toughness: 1.6, strength: 0.9, armor: 1.2, quickness: 0.75, weakness: .ice, moves: [Action(name: "Grab", style: .slash, power: 0.8, steals: true), tackle])
        case .blackHat: return FoeBook(toughness: 1.5, strength: 0.95, quickness: 1.1, weakness: .lightning, moves: [shots(2), shots(1), gather, shots(2)])
        case .monolith: return FoeBook(toughness: 5.4, strength: 1.05, armor: 1.3, quickness: 0.85, weakness: .lightning, moves: [
            Action(name: "Bricks", style: .hurl("[##]"), power: 0.6, hits: 2), tackle, gather, Action(name: "Earthquake", style: .quake, reach: .everyone, power: 1.4),
        ])

        // MARK: World 2
        case .memoryLeak: return FoeBook(toughness: 1.1, strength: 0.85, quickness: 0.9, weakness: .ice, moves: [Action(name: "Drip", style: .hurl("(~)"), power: 0.9), Action(name: "Soak", style: .gather, reach: .me, healing: 0.25), tackle])
        case .raceCondition: return FoeBook(toughness: 1, strength: 1, quickness: 1.5, weakness: .ice, moves: [tackle, Action(name: "Lap", style: .slash, power: 0.6, hits: 2)])
        case .mysteryPackage: return FoeBook(toughness: 0.7, strength: 1.1, weakness: .fire, moves: [gather, Action(name: "Blows up", style: .quake, reach: .everyone, power: 0.95, isLastAct: true)])
        case .infiniteLoop: return FoeBook(toughness: 1.1, strength: 0.9, quickness: 1.1, weakness: .lightning, moves: [Action(name: "Round and round", style: .slash, power: 0.45, hits: 4), bite])
        case .ransomer: return FoeBook(toughness: 2, strength: 1, quickness: 1.1, weakness: .fire, moves: [Action(name: "Grab", style: .slash, power: 0.8, steals: true), shots(2), gather, shots(2)])
        case .dependencyHell: return FoeBook(toughness: 6, strength: 1.05, armor: 1.1, quickness: 1, weakness: .ice, moves: [
            Action(name: "Three heads", style: .slash, power: 0.55, hits: 3), Action(name: "Venom", style: .hurl("(~)"), power: 0.8, lasting: .init(ailment: .poisoned, turns: 3)),
            Action(name: "Calls for more", style: .gather, reach: .me, summons: .mysteryPackage), gather, Action(name: "Crush", style: .smash, power: 1.25),
        ])
        case .flakyTest: return FoeBook(toughness: 1.1, strength: 1, weakness: .lightning, moves: [bite, Action(name: "Drowsy throw", style: .hurl("[z]"), power: 0.7, lasting: .init(ailment: .slowed, turns: 2)), tackle])
        case .spamBot: return FoeBook(toughness: 1.1, strength: 0.9, armor: 1.2, weakness: .lightning, moves: [Action(name: "Coins", style: .hurl("$$"), power: 0.45, hits: 3), Action(name: "Coin", style: .hurl("$$"))])
        case .phishingEmail: return FoeBook(toughness: 1.5, strength: 1.15, quickness: 1.15, weakness: .fire, moves: [Action(name: "Big bite", style: .slash, power: 1.2), Action(name: "Grab", style: .slash, power: 0.7, steals: true)])
        case .heisenbug: return FoeBook(toughness: 1.2, strength: 1.1, quickness: 1.2, weakness: .fire, moves: [Action(name: "Fades", style: .gather, reach: .me, lasting: .init(ailment: .elusive, turns: 2)), tackle, tackle])
        case .zeroDay: return FoeBook(toughness: 2.1, strength: 1, quickness: 1.25, weakness: .ice, moves: [shots(3), shots(1), gather, shots(3)])
        case .deadline: return FoeBook(toughness: 7, strength: 1.1, armor: 1.15, quickness: 1.1, weakness: .ice, moves: [
            Action(name: "Tick tock", style: .slash, power: 0.7, hits: 2), Action(name: "Minutes", style: .hurl(":59"), power: 0.45, hits: 3), gather, Action(name: "Midnight", style: .quake, reach: .everyone, power: 1.35),
            Action(name: "Hurries up", style: .gather, reach: .me, lasting: .init(ailment: .quick, turns: 3)), tackle,
        ])
        }
    }
}
