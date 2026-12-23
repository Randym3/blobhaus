import Foundation

/// The turn-based game: a map with two worlds, stages to walk around in, and fights in turns.
public struct Adventure: Sendable {
    enum Screen: Equatable, Sendable {
        case choosingClass
        case map
        case camp
        case bag
        case field
        case battle
        case finale
    }

    /// The screen closes, something changes behind it, and it opens again.
    struct Wipe: Sendable {
        let startedAt: Double
        let destination: Destination
        var hasChanged = false

        static let closing = 0.5, opening = 0.35
    }

    enum Destination: Equatable, Sendable {
        case map
        case stage(String)
        case battle(Field.Group.ID)
        case field
        case finale
    }

    /// What the last fight brought.
    struct Spoils: Sendable {
        let gold: Int
        let experience: Int
        let items: [Item]
        let levelBefore: Int
        let progressBefore: Double
        let levelAfter: Int
        let progressAfter: Double
        let learned: [Skill]
    }

    enum Purchase: Equatable, Sendable {
        case item(Item)
        case weapon, armor
        case leave
    }

    /// The game always moves in steps of this size, like the other one.
    private static let step = 1.0 / 60
    private static let longestFrame = 0.1

    public let difficulty: Difficulty
    public private(set) var journey: Journey
    /// Shared with the other game, so the app sets it when it changes outside.
    public var gold: Int
    /// Since the app last looked.
    public private(set) var defeated: [Enemy.ID: Int] = [:]
    /// True when something happened that shouldn't be lost.
    public private(set) var needsSaving = false

    private(set) var screen: Screen
    private(set) var clock = 0.0
    private(set) var screenBeganAt = 0.0
    private(set) var wipe: Wipe?
    /// A short line at the top, such as what was in a chest.
    private(set) var news: (text: String, at: Double)?

    private(set) var field: Field?
    private(set) var battle: Battle?
    private(set) var spoils: Spoils?
    var vitals: Vitals
    private(set) var classMenu: Menu<HeroClass>
    private(set) var shopMenu: Menu<Purchase>?
    private(set) var bagMenu: Menu<Item>?
    private var cameFrom = Screen.map
    /// The way across the map that is still ahead.
    private(set) var walk = Walk()
    private var goldInThisStage = 0
    private var fightingGroup = 0
    /// Whether the hero has ever got away from a fight on this trip.
    private(set) var hasRun = false

    private var waitingPresses: [Press] = []
    private var pointer: Position?
    private var unplayedTime = 0.0
    private var dice: Dice

    /// From stop to stop.
    struct Walk: Sendable {
        var from = 0
        var to = 0
        var goal = 0
        var startedAt = -10.0
        static let legTime = 0.32
    }

    public init(journey: Journey = Journey(), gold: Int = 0, difficulty: Difficulty = .hard, seed: UInt64 = 1) {
        self.journey = journey
        self.gold = gold
        self.difficulty = difficulty
        dice = Dice(seed: seed)
        vitals = .full(for: journey.stats)
        classMenu = Self.classMenu(for: journey)
        screen = journey.heroClass == nil ? .choosingClass : .map
        let stop = Stage.named(journey.stop).index
        walk = Walk(from: stop, to: stop, goal: stop)
    }

    /// Tells the game that everything so far is saved.
    public mutating func markSaved() {
        needsSaving = false
        defeated = [:]
    }

    // MARK: Time

    public mutating func advance(by seconds: Double, controls: Controls) {
        if let pointer = controls.pointer, pointer != self.pointer {
            self.pointer = pointer
            point(at: pointer)
        }
        waitingPresses += controls.fresh.compactMap { Press($0, pointer: controls.pointer) }
        unplayedTime += min(seconds, Self.longestFrame)
        while unplayedTime >= Self.step {
            unplayedTime -= Self.step
            let presses = waitingPresses
            waitingPresses = []
            playStep(Self.step, presses: presses, heading: controls.heading)
        }
    }

    private mutating func playStep(_ seconds: Double, presses: [Press], heading: Heading) {
        clock += seconds
        if advanceWipe() { return }
        for press in presses { hear(press) }
        switch screen {
        case .field: walkAround(heading, by: seconds)
        case .battle: fight(by: seconds)
        case .map: walkAlong()
        case .choosingClass, .camp, .bag, .finale: break
        }
    }

    /// True while the screen is closed or closing, and nothing else should happen.
    private mutating func advanceWipe() -> Bool {
        guard let wipe else { return false }
        let age = clock - wipe.startedAt
        if !wipe.hasChanged, age >= Wipe.closing {
            self.wipe?.hasChanged = true
            arrive(at: wipe.destination)
        }
        if age >= Wipe.closing + Wipe.opening { self.wipe = nil }
        return age < Wipe.closing
    }

    private mutating func go(to destination: Destination) {
        guard wipe == nil else { return }
        wipe = Wipe(startedAt: clock, destination: destination)
    }

    private mutating func show(_ screen: Screen) {
        self.screen = screen
        screenBeganAt = clock
    }

    private mutating func arrive(at destination: Destination) {
        switch destination {
        case .map:
            field = nil
            battle = nil
            vitals = .full(for: journey.stats)
            show(.map)
        case .stage(let id):
            let stage = Stage.named(id)
            vitals = .full(for: journey.stats)
            goldInThisStage = 0
            field = Field(stage: stage, chestIsOpen: journey.openedChests.contains(id), seed: dice.next())
            show(.field)
        case .battle(let id):
            guard let field, let group = field.groups.first(where: { $0.id == id }) else { return show(.field) }
            fightingGroup = id
            spoils = nil
            battle = Battle(
                against: group.members, level: field.stage.level, in: field.stage.place, journey: journey, vitals: vitals,
                difficulty: difficulty, seed: dice.next()
            )
            show(.battle)
        case .field:
            battle = nil
            show(.field)
        case .finale:
            field = nil
            battle = nil
            show(.finale)
        }
    }

    // MARK: Keys and mouse

    private mutating func point(at pointer: Position) {
        switch screen {
        case .choosingClass: classMenu.point(at: pointer)
        case .camp: shopMenu?.point(at: pointer)
        case .bag: bagMenu?.point(at: pointer)
        case .battle:
            let underneath = battle?.place(under: pointer) ?? pointer
            battle?.point(at: pointer, underneath: underneath)
        case .map, .field, .finale: break
        }
    }

    private mutating func hear(_ press: Press) {
        switch screen {
        case .choosingClass: chooseClass(press)
        case .map: hearOnMap(press)
        case .camp: shop(press)
        case .bag: lookInBag(press)
        case .field:
            if press == .bag { openBag() }
            if press == .back { go(to: .map) }
        case .battle: hearInBattle(press)
        case .finale:
            guard clock - screenBeganAt > 1.5 else { return }
            if press == .confirm || press.isClick { go(to: .map) }
        }
    }

    // MARK: Picking a class

    private static func classMenu(for journey: Journey) -> Menu<HeroClass> {
        let rows = HeroClass.allCases.map { Menu<HeroClass>.Row(name: $0.name, detail: "Level \(journey.level(of: $0))", hint: $0.summary, choice: $0) }
        var menu = Menu(rows: rows, left: 16.5, top: 23, columnWidth: 42, columns: 3)
        menu.put(cursor: HeroClass.allCases.firstIndex(of: journey.heroClass ?? .knight) ?? 0)
        return menu
    }

    private mutating func chooseClass(_ press: Press) {
        var press = press
        // The whole column under a portrait counts, not only its name.
        if case .click(let pointer) = press { press = .click(Position(x: pointer.x, y: classMenu.top)) }
        guard let chosen = classMenu.hear(press) else {
            if press == .back, journey.heroClass != nil { show(.map) }
            return
        }
        journey.heroClass = chosen
        vitals = .full(for: journey.stats)
        needsSaving = true
        show(.map)
    }

    // MARK: The map

    private mutating func hearOnMap(_ press: Press) {
        guard wipe == nil else { return }
        let here = walk.to
        switch press {
        case .right, .up: head(to: max(walk.goal, here) + 1)
        case .left, .down: head(to: min(walk.goal, here) - 1)
        case .confirm: enterStop()
        case .click(let pointer):
            guard let index = MapArt.stop(under: pointer) else { return }
            if index == here { enterStop() } else { head(to: index) }
        case .bag: openBag()
        case .swap:
            classMenu = Self.classMenu(for: journey)
            show(.choosingClass)
        case .back: break
        }
    }

    private mutating func head(to index: Int) {
        guard Stage.all.indices.contains(index), journey.isOpen(Stage.all[index]) else { return }
        walk.goal = index
    }

    private var isWalkingOnMap: Bool { clock - walk.startedAt < Walk.legTime }

    private mutating func walkAlong() {
        guard !isWalkingOnMap, walk.goal != walk.to else { return }
        walk.from = walk.to
        walk.to += walk.goal > walk.to ? 1 : -1
        walk.startedAt = clock
        journey.stop = Stage.all[walk.to].id
    }

    private mutating func enterStop() {
        guard !isWalkingOnMap, walk.goal == walk.to else { return }
        let stage = Stage.all[walk.to]
        switch stage.kind {
        case .fights: go(to: .stage(stage.id))
        case .camp:
            // Finding it is enough to go on.
            journey.clear(stage)
            needsSaving = true
            openShop()
            show(.camp)
        }
    }

    // MARK: The camp

    private mutating func openShop() {
        var rows = Item.allCases.map { item in
            let owned = journey.count(of: item)
            return Menu<Purchase>.Row(
                name: "\(item.name)  (\(owned))", detail: "$\(item.price)", hint: item.summary,
                isReady: gold >= item.price && owned < Item.most, choice: .item(item)
            )
        }
        let heroClass = journey.heroClass ?? .knight
        rows.append(gearRow(tier: journey.weapon + 1, name: heroClass.weaponName, hint: "Hit harder, with everything.", nothing: "Best weapon", choice: .weapon))
        rows.append(gearRow(tier: journey.armor + 1, name: HeroClass.armorName, hint: "More health, less damage.", nothing: "Best armor", choice: .armor))
        rows.append(.init(name: "Leave", hint: "Back to the map.", choice: .leave))
        var menu = Menu(rows: rows, left: 80, top: 13, columnWidth: 52)
        menu.put(cursor: shopMenu?.cursor ?? 0)
        shopMenu = menu
    }

    private func gearRow(tier: Int, name: (Int) -> String, hint: String, nothing: String, choice: Purchase) -> Menu<Purchase>.Row {
        guard let price = Journey.price(ofTier: tier) else { return .init(name: nothing, detail: "yours", hint: hint, isReady: false, choice: choice) }
        return .init(name: name(tier), detail: "$\(price)", hint: hint, isReady: gold >= price, choice: choice)
    }

    private mutating func shop(_ press: Press) {
        if press == .back { return show(.map) }
        guard let choice = shopMenu?.hear(press) else { return }
        switch choice {
        case .item(let item):
            gold -= item.price
            journey.add(item)
        case .weapon:
            gold -= Journey.price(ofTier: journey.weapon + 1) ?? 0
            journey.improveWeapon()
        case .armor:
            gold -= Journey.price(ofTier: journey.armor + 1) ?? 0
            journey.improveArmor()
        case .leave: return show(.map)
        }
        vitals = .full(for: journey.stats)
        needsSaving = true
        openShop()
    }

    // MARK: The bag

    private mutating func openBag() {
        if screen != .bag { cameFrom = screen }
        let rows = Item.allCases.filter { journey.count(of: $0) > 0 }.map { item in
            Menu<Item>.Row(name: item.name, detail: "x\(journey.count(of: item))", hint: item.summary, isReady: isUseful(item), choice: item)
        }
        var menu = Menu(rows: rows, left: 14, top: 25, columnWidth: 40)
        menu.put(cursor: bagMenu?.cursor ?? 0)
        bagMenu = menu
        show(.bag)
    }

    private func isUseful(_ item: Item) -> Bool {
        switch item {
        case .potion: return vitals.health < journey.stats.health
        case .ether: return vitals.mana < journey.stats.mana
        case .tonic: return vitals.energy < Stats.energy
        case .bomb, .smokeBall, .spareHeart: return false
        }
    }

    private mutating func lookInBag(_ press: Press) {
        if press == .back || press == .bag { return show(cameFrom) }
        guard let item = bagMenu?.hear(press) else { return }
        let stats = journey.stats
        switch item {
        case .potion: vitals.health = min(stats.health, vitals.health + stats.health * 0.5)
        case .ether: vitals.mana = min(stats.mana, vitals.mana + stats.mana * 0.5)
        case .tonic: vitals.energy = min(Stats.energy, vitals.energy + 60)
        case .bomb, .smokeBall, .spareHeart: return
        }
        journey.remove(item)
        needsSaving = true
        openBag()
    }

    // MARK: Walking around

    private mutating func walkAround(_ heading: Heading, by seconds: Double) {
        switch field?.advance(by: seconds, heading: heading) {
        case .met(let id): go(to: .battle(id))
        case .opened(let item):
            journey.add(item)
            if let stage = field?.stage { journey.openChest(in: stage) }
            news = ("Found: \(item.name)", clock)
            needsSaving = true
        case .reachedFlag:
            guard let stage = field?.stage, wipe == nil else { return }
            let isTheEnd = stage == Stage.all.last && !journey.hasWon
            journey.clear(stage)
            needsSaving = true
            go(to: isTheEnd ? .finale : .map)
        case nil: break
        }
    }

    // MARK: Fighting

    private mutating func fight(by seconds: Double) {
        battle?.advance(by: seconds)
        guard let battle, wipe == nil else { return }
        switch battle.phase {
        case .won:
            if spoils == nil { collectSpoils(of: battle) }
        case .fled:
            keepVitals(of: battle)
            field?.runAway()
            hasRun = true
            news = ("You got away", clock)
            go(to: .field)
        case .lost:
            guard battle.clock - battle.phaseBeganAt > 2.6 else { return }
            journey.replaceBag(with: battle.bag)
            gold -= goldInThisStage / 2
            goldInThisStage = 0
            needsSaving = true
            go(to: .map)
        default: break
        }
    }

    private mutating func hearInBattle(_ press: Press) {
        if let spoils, let battle {
            guard press == .confirm || press.isClick, battle.clock - battle.phaseBeganAt > 0.8, wipe == nil else { return }
            field?.beat(fightingGroup)
            if spoils.levelAfter > spoils.levelBefore { vitals = .full(for: journey.stats) }
            return go(to: .field)
        }
        let underneath = pointer.flatMap { battle?.place(under: $0) }
        battle?.hear(press, underneath: underneath)
    }

    private mutating func keepVitals(of battle: Battle) {
        vitals = Vitals(health: battle.hero.health, mana: battle.hero.mana, energy: battle.hero.energy)
        journey.replaceBag(with: battle.bag)
        needsSaving = true
    }

    private mutating func collectSpoils(of battle: Battle) {
        keepVitals(of: battle)
        let levelBefore = journey.level, progressBefore = journey.progress
        journey.learn(battle.experience)
        gold += battle.gold
        goldInThisStage += battle.gold
        for item in battle.loot { journey.add(item) }
        defeated.merge(battle.defeated, uniquingKeysWith: +)
        let level = journey.level
        spoils = Spoils(
            gold: battle.gold, experience: battle.experience, items: battle.loot, levelBefore: levelBefore, progressBefore: progressBefore,
            levelAfter: level, progressAfter: journey.progress, learned: battle.heroClass.skills.filter { $0.level > levelBefore && $0.level <= level }
        )
    }
}

private extension Press {
    var isClick: Bool {
        if case .click = self { return true }
        return false
    }
}
