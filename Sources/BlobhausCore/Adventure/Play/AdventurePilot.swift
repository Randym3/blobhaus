/// Plays the story by itself, with the same keys a person has. Used for the video and to test the balance.
public struct AdventurePilot: Sendable {
    private let heroClass: HeroClass
    /// People don't pick the next thing in the same instant.
    private var nextPressAt = 0.0
    private let hesitation: Double
    /// Lets every line of a scene stand for this long, for the video.
    private let readingTime: Double
    private let gunslinger: AutoPilot

    public init(heroClass: HeroClass = .knight, hesitation: Double = 0.3, readingTime: Double = 0, reaction: Double = 0) {
        gunslinger = AutoPilot(reaction: reaction)
        self.heroClass = heroClass
        self.hesitation = hesitation
        self.readingTime = readingTime
        nextPressAt = hesitation * 5
    }

    public mutating func controls(for adventure: Adventure) -> Controls {
        var controls = Controls()
        guard adventure.wipe == nil else { return controls }
        if adventure.screen == .field, let quest = adventure.quest { return fight(quest, adventure.journey) }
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

    /// Fights like the other pilot, and looks for treasure when it is quiet.
    private func fight(_ quest: Quest, _ journey: Journey) -> Controls {
        var controls: Controls
        // Loot right next to the flag has to wait, because the flag ends the visit.
        if quest.isCalm, quest.drops.allSatisfy({ $0.position.distance(to: Quest.flag) < 24 }) {
            controls = Controls()
            let chest = quest.chest.flatMap { $0.isOpen ? nil : $0.position }
            let canPay = quest.lockedChest != nil && (journey.sparks > 0 || Stage.named(journey.stop).vault?.lock != .spark)
            let lock = quest.lockedChest.flatMap { $0.isOpen || !canPay ? nil : $0.position }
            gunslinger.walk(to: chest ?? lock ?? Quest.flag, quest, &controls)
        } else {
            controls = gunslinger.controls(for: quest)
        }
        if quest.hero.health < quest.hero.gear.health * 0.4, journey.count(of: .potion) > 0 { controls.press(.potion) }
        return controls
    }
}
