import Foundation

/// What happens when something lands.
extension Battle {
    mutating func land(_ strike: Performance.Strike, of performance: Performance) {
        let action = performance.action
        if action.style == .quake || action.style == .meteor { shake(0.8) }
        if action.style == .shoot { show(.muzzle(Heading(-1, 0), isEvil: true), at: Position(x: self[performance.actor].home.x - 11, y: self[performance.actor].home.y)) }
        if action.reach == .me { return helpYourself(with: action, isTimed: strike.isTimed, id: performance.actor) }
        for target in strike.targets where self[target].isStanding {
            if performance.actor == Battle.heroID {
                hitFoe(target, with: action, isTimed: strike.isTimed)
            } else {
                hitHero(with: action, from: performance.actor, isTimed: strike.isTimed)
            }
            guard case .acting = phase else { return }
        }
    }

    // MARK: You hit them

    private mutating func hitFoe(_ id: Fighter.ID, with action: Action, isTimed: Bool) {
        let foe = self[id]
        if foe.has(.elusive), Double.random(in: 0..<1, using: &dice) < 0.5 {
            show(.number("miss", .quiet), at: foe.home)
            cues.append(.miss)
            return
        }
        var damage = hero.damage(of: action, to: foe) * .random(in: 0.92...1.08, using: &dice)
        let isCritical = Double.random(in: 0..<1, using: &dice) < heroClass.criticalChance
        if isTimed {
            damage *= 1.35
            hero.gain(energy: 8 / Double(action.hits))
            show(.number("nice!", .gold), at: Position(x: foe.home.x, y: foe.home.y - 3.4))
        }
        if isCritical { damage *= 1.6 }
        if isTimed || isCritical { cues.append(.critical) }
        showHit(of: action, on: foe, isStrong: isTimed || isCritical)
        if let force = action.force, foe.enemy?.book.weakness == force {
            show(.number("weak!", .shield), at: Position(x: foe.home.x + 6, y: foe.home.y - 1.6))
        }
        hurt(id, by: damage, tint: isCritical ? .gold : .damage)
        if action.drains {
            hero.heal(damage / 2)
            show(.number("+\(Int(damage / 2))", .healing), at: hero.home)
            show(.sparkle, at: hero.home)
        }
        if action.steals { steal(from: foe) }
        if let lasting = action.lasting, fighters.contains(where: { $0.id == id && $0.isStanding }) { self[id].suffer(lasting) }
    }

    private mutating func steal(from foe: Fighter) {
        if Int.random(in: 0..<100, using: &dice) < 30, let item = [Item.potion, .ether, .tonic, .bomb].randomElement(using: &dice) {
            loot.append(item)
            show(.number("+ \(item.name)", .gold), at: Position(x: hero.home.x, y: hero.home.y - 2))
        } else {
            let amount = 4 + foe.level * 2
            gold += amount
            show(.number("+$\(amount)", .gold), at: Position(x: hero.home.x, y: hero.home.y - 2))
        }
    }

    // MARK: They hit you

    private mutating func hitHero(with action: Action, from id: Fighter.ID, isTimed: Bool) {
        let foe = self[id]
        if hero.has(.elusive), Double.random(in: 0..<1, using: &dice) < 0.5 {
            show(.number("dodged", .quiet), at: hero.home)
            cues.append(.miss)
            return
        }
        var damage = foe.damage(of: action, to: hero) * difficulty.foePower * .random(in: 0.92...1.08, using: &dice)
        if hero.isGuarding { damage *= 0.55 }
        if isTimed {
            hero.blockedAt = clock
            hero.gain(energy: 10 / Double(action.hits))
            // Pressing in time always helps. Luck decides whether it stops half or all of it.
            if Double.random(in: 0..<1, using: &dice) < heroClass.fullBlockChance + (hero.isGuarding ? 0.25 : 0) {
                show(.number("BLOCKED!", .shield), at: hero.home)
                show(.shatter(radius: 9), at: hero.home)
                freeze(for: 0.07)
                cues.append(.block)
                return
            }
            damage /= 2
            cues.append(.halfBlock)
            show(.number("half blocked", .shield), at: Position(x: hero.home.x, y: hero.home.y - 3))
        }
        showHit(of: action, on: hero, isStrong: !isTimed)
        hero.gain(energy: 5 / Double(action.hits))
        if !isTimed { cues.append(.hurt) }
        hurt(Battle.heroID, by: damage, tint: .pain)
        guard !isTimed, hero.isStanding else { return }
        if let lasting = action.lasting { hero.suffer(lasting) }
        if action.steals, gold > 0 {
            let amount = min(gold, 3 + foe.level)
            gold -= amount
            show(.number("-$\(amount)", .gold), at: Position(x: hero.home.x, y: hero.home.y - 3))
        }
    }

    // MARK: Helping yourself

    private mutating func helpYourself(with action: Action, isTimed: Bool, id: Fighter.ID) {
        let spot = self[id].home
        if action.healing > 0 {
            let amount = self[id].stats.health * action.healing * (isTimed ? 1.25 : 1)
            self[id].heal(amount)
            show(.number("+\(Int(amount))", .healing), at: spot)
            cues.append(.heal)
        }
        if let lasting = action.lasting { self[id].suffer(lasting) }
        if let friend = action.summons {
            let before = foes.count
            join(friend)
            if foes.count > before, let newcomer = fighters.last { show(.puff, at: newcomer.home) }
        }
        show(.sparkle, at: spot)
    }

    // MARK: Health

    mutating func hurt(_ id: Fighter.ID, by damage: Double, tint: Effect.Tint) {
        let damage = max(1, damage.rounded())
        self[id].health = max(0, self[id].health - damage)
        self[id].hurtAt = clock
        show(.number("\(Int(damage))", tint), at: self[id].home)
        if self[id].health <= 0 { fall(id) }
    }

    mutating func fall(_ id: Fighter.ID) {
        guard self[id].isStanding else { return }
        guard let enemy = self[id].enemy else { return fallDown() }
        if enemy.tricks.contains(.standsUpAgain), !self[id].hasStoodUp {
            self[id].hasStoodUp = true
            self[id].health = (self[id].stats.health * 0.3).rounded()
            show(.number("gets up", .quiet), at: Position(x: self[id].home.x, y: self[id].home.y - 3))
            return
        }
        self[id].health = 0
        self[id].fellAt = clock
        cues.append(.fall)
        show(.puff, at: self[id].home)
        show(.sparks(enemy.color), at: self[id].home)
        defeated[enemy.id, default: 0] += 1
        experience += enemy.experience(at: self[id].level)
        gold += Int(Double(Int.random(in: enemy.gold, using: &dice)) * difficulty.gold)
        if enemy.isBoss { finishBossFight() }
        for case .fallsApart(let part, let count) in enemy.tricks { (0..<count).forEach { _ in join(part) } }
        // While somebody still acts, the action ends the fight when it is through.
        if foes.isEmpty, !isActing { change(to: .won) }
    }

    private var isActing: Bool {
        if case .acting = phase { return true }
        return false
    }

    /// When the boss goes, its friends go.
    private mutating func finishBossFight() {
        shake(1)
        freeze(for: 0.12)
        for foe in foes {
            self[foe.id].fellAt = clock
            show(.puff, at: foe.home)
        }
    }

    private mutating func fallDown() {
        if let hearts = bag[.spareHeart], hearts > 0 {
            bag[.spareHeart] = hearts - 1
            hero.health = (hero.stats.health * 0.5).rounded()
            show(.number("Spare Heart!", .healing), at: Position(x: hero.home.x, y: hero.home.y - 3))
            show(.sparkle, at: hero.home)
            return
        }
        hero.fellAt = clock
        cues.append(.fainted)
        shake(0.8)
        change(to: .lost)
    }

    private mutating func showHit(of action: Action, on target: Fighter, isStrong: Bool) {
        let spot = target.home
        if let cue = action.landingCue { cues.append(cue) }
        switch action.style {
        case .slash, .knives: show(.slash(isMirrored: Bool.random(using: &dice)), at: spot)
        case .smash: show(.ring(radius: 14), at: spot)
        case .spell(.fire): show(.blast(radius: 11), at: spot)
        case .meteor: show(.blast(radius: 15), at: spot)
        case .spell(.ice): show(.frost, at: spot)
        case .spell(.lightning): show(.bolt(from: Position(x: spot.x + 3, y: spot.y - 15)), at: spot)
        case .spell(nil): show(.sparks(target.isHero ? Ink(0xFF4B4B) : Ink(0xB79CFF)), at: spot)
        case .hurl: show(.sparks(Ink(0xF4F4F6)), at: spot)
        case .shoot: show(.impact, at: spot)
        case .quake: show(.ring(radius: target.isHero ? 16 : 11), at: spot)
        case .gather: break
        }
        shake(target.isHero ? 0.45 : 0.3)
        if isStrong {
            freeze(for: 0.05)
            shake(0.2)
        }
    }
}

private extension Action {
    var landingCue: Cue? {
        switch style {
        case .slash: return .slash
        case .smash: return .smash
        case .spell(.fire), .meteor: return .fire
        case .spell(.ice): return .ice
        case .spell(.lightning): return .bolt
        case .spell(nil): return .charge
        case .hurl: return .hurl
        case .knives: return .knife
        case .shoot: return .shot
        case .quake: return .quake
        case .gather: return nil
        }
    }
}

extension Action {
    /// Before anything lands. Never at the same distance from the hit, so it doesn't give the moment away.
    var openingCue: Cue? {
        switch style {
        case .gather: return healing > 0 ? nil : .charge
        case .shoot: return .hammer
        default: return nil
        }
    }
}
