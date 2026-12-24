/// Plays the turn-based game by itself, with the same keys a person has. Used for the video and to test the balance.
public struct AdventurePilot: Sendable {
    /// How often it presses the button at the right moment, from 0 to 1.
    private let timing: Double
    private let heroClass: HeroClass
    private var dice = Dice(seed: 7)
    private var plannedStrike = -1.0
    private var willPress = false
    /// People don't pick the next thing in the same instant.
    private var nextPressAt = 0.0
    private let hesitation: Double
    /// Tries to run from the first fight, to show how that works.
    private let isShy: Bool

    /// Lets every line of a scene stand for this long, for the video.
    private let readingTime: Double

    public init(heroClass: HeroClass = .knight, timing: Double = 0.6, hesitation: Double = 0.3, isShy: Bool = false, readingTime: Double = 0) {
        self.heroClass = heroClass
        self.timing = timing
        self.hesitation = hesitation
        self.isShy = isShy
        self.readingTime = readingTime
        nextPressAt = hesitation * 5
    }

    public mutating func controls(for adventure: Adventure) -> Controls {
        var controls = Controls()
        guard adventure.wipe == nil else { return controls }
        if adventure.screen == .field, let field = adventure.field {
            walk(in: field, sparks: adventure.journey.sparks, &controls)
            return controls
        }
        if adventure.screen == .battle, let battle = adventure.battle, case .acting(let performance) = battle.phase {
            time(performance, in: battle, &controls)
            return controls
        }
        if adventure.screen == .vault, let game = adventure.lockGame, let key = pick(game, sparks: adventure.journey.sparks) {
            controls.press(key)
            return controls
        }
        if adventure.screen == .scene, let projector = adventure.projector, !hasRead(projector) { return controls }
        guard adventure.clock >= nextPressAt else { return controls }
        let key: Controls.Key?
        switch adventure.screen {
        case .title, .scene: key = .confirm
        case .stories, .settings, .notebook, .letters: key = .back
        case .vault: key = adventure.lockGame?.isEmpty == true ? .confirm : nil
        case .choosingClass: key = step(in: adventure.classMenu, to: heroClass)
        case .map: key = travel(adventure)
        case .camp: key = adventure.shopMenu.flatMap { step(in: $0, to: purchase(adventure)) }
        case .bag: key = .back
        case .finale: key = .confirm
        case .battle: key = adventure.spoils != nil ? .confirm : adventure.battle.flatMap { choose(in: $0, runs: isShy && adventure.journey.stats.health == adventure.vitals.health && !adventure.hasRun) }
        case .field: key = nil
        }
        if let key {
            controls.press(key)
            nextPressAt = adventure.clock + hesitation
        }
        return controls
    }

    /// The next key on the way to a row, and the button once the cursor is there.
    private func step<Choice>(in menu: Menu<Choice>, to choice: Choice) -> Controls.Key {
        guard let goal = menu.rows.firstIndex(where: { $0.choice == choice }), goal != menu.cursor else { return .confirm }
        if goal / menu.columns != menu.cursor / menu.columns { return goal > menu.cursor ? .down : .up }
        return goal > menu.cursor ? .right : .left
    }

    // MARK: The story

    private func hasRead(_ projector: Projector) -> Bool {
        guard readingTime > 0, projector.question == nil else { return true }
        guard projector.line != nil else { return false }
        return projector.isTyped && projector.clock - projector.lineBeganAt > readingTime
    }

    /// Opens every lock at the first try, except those it can't pay for.
    private func pick(_ game: LockGame, sparks: Int) -> Controls.Key? {
        guard game.phase == .locked else { return nil }
        switch game.vault.lock {
        case .pins:
            guard game.pinsSet < LockGame.Limit.pins, game.clock - game.pinSetAt > 0.3, game.clock > 0.6 else { return nil }
            return abs(game.pinHeight - game.notches[game.pinsSet]) < game.notchWidth * 0.2 ? .confirm : nil
        case .echo:
            guard game.isListening, game.heard.count < game.pattern.count, game.clock - game.pressedAt > 0.4 else { return nil }
            return game.pattern[game.heard.count] ? .right : .left
        case .spark:
            guard game.sparkSpentAt == nil, game.clock > 1 else { return nil }
            return sparks > 0 ? .confirm : .back
        }
    }

    // MARK: On the road

    private func travel(_ adventure: Adventure) -> Controls.Key? {
        guard adventure.clock - adventure.walk.startedAt > Adventure.Walk.legTime else { return nil }
        let here = adventure.walk.to
        let next = Stage.all.firstIndex { !adventure.journey.hasCleared($0) } ?? 0
        // Train where it is easier first, and shop with a full purse.
        let camp = Stage.all.lastIndex { $0.kind == .camp && adventure.journey.hasCleared($0) }
        let isRich = camp != nil && adventure.gold >= wish(adventure).price
        let isWeak = adventure.journey.level < Stage.all[next].level
        let goal = isRich ? camp! : (isWeak && next > 0 ? trainingGround(before: next) : next)
        return goal == here ? .confirm : (goal > here ? .right : .left)
    }

    private func trainingGround(before index: Int) -> Int {
        Stage.all.indices.last { $0 < index && Stage.all[$0].kind != .camp && !Stage.all[$0].hasBoss } ?? index
    }

    private func wish(_ adventure: Adventure) -> (choice: Adventure.Purchase, price: Int) {
        let journey = adventure.journey
        if journey.count(of: .potion) < 4 { return (.item(.potion), Item.potion.price) }
        if let price = Journey.price(ofTier: min(journey.weapon, journey.armor) + 1) { return (journey.weapon <= journey.armor ? .weapon : .armor, price) }
        if journey.count(of: .spareHeart) < 2 { return (.item(.spareHeart), Item.spareHeart.price) }
        return (.leave, .max)
    }

    private func purchase(_ adventure: Adventure) -> Adventure.Purchase {
        let wish = wish(adventure)
        return adventure.gold >= wish.price ? wish.choice : .leave
    }

    private func walk(in field: Field, sparks: Int, _ controls: inout Controls) {
        let chest = field.chest.flatMap { $0.isOpen ? nil : $0.position }
        let canPay = field.stage.vault?.lock != .spark || sparks > 0
        let lock = field.lockedChest.flatMap { $0.isOpen || !canPay ? nil : $0.position }
        let group = field.groups.first
        let goal = lock ?? chest ?? group?.position ?? Field.flag
        let heading = field.covers.way(to: goal, from: field.position, radius: Hero.radius)
        if heading.x > 0.38 { controls.press(.right) }
        if heading.x < -0.38 { controls.press(.left) }
        if heading.y > 0.38 { controls.press(.down) }
        if heading.y < -0.38 { controls.press(.up) }
    }

    // MARK: Fighting

    private mutating func time(_ performance: Performance, in battle: Battle, _ controls: inout Controls) {
        guard let next = performance.next else { return }
        if next.time != plannedStrike {
            plannedStrike = next.time
            willPress = Double.random(in: 0..<1, using: &dice) < timing
        }
        if willPress, next.time - battle.clock < performance.opening(within: battle.difficulty.timingWindow) * 0.6 {
            controls.press(.confirm)
            willPress = false
        }
    }

    private func choose(in battle: Battle, runs: Bool) -> Controls.Key? {
        guard case .choosing = battle.phase else { return nil }
        if battle.aiming != nil { return .confirm }
        let order = runs ? .run : bestOrder(in: battle)
        if battle.menus.count > 1 { return step(in: battle.menus[1], to: order) }
        switch order {
        case .skill: return step(in: battle.menus[0], to: .openSkills)
        case .item: return step(in: battle.menus[0], to: .openItems)
        default: return step(in: battle.menus[0], to: order)
        }
    }

    private func bestOrder(in battle: Battle) -> Order {
        let hero = battle.hero
        let skills = battle.heroClass.skills(at: hero.level).filter { battle.canPay(for: $0) }
        if hero.health < hero.stats.health * 0.45 {
            if let healing = skills.first(where: { $0.action.healing > 0 }) { return .skill(healing) }
            if (battle.bag[.potion] ?? 0) > 0 { return .item(.potion) }
        }
        // A big hit is coming.
        if battle.foes.contains(where: { $0.has(.charged) }) { return .guardUp }
        if battle.isBossFight, let help = skills.first(where: { skill in skill.action.lasting.map { $0.ailment.isGood && !hero.has($0.ailment) } ?? false }) {
            return .skill(help)
        }
        func worth(_ action: Action) -> Double {
            let targets = action.reach == .everyone ? Double(battle.foes.count) : 1
            return action.isAttack ? action.power * Double(action.hits) * targets : 0
        }
        guard let best = skills.max(by: { worth($0.action) < worth($1.action) }), worth(best.action) > worth(battle.heroClass.attack) else { return .attack }
        return .skill(best)
    }
}
