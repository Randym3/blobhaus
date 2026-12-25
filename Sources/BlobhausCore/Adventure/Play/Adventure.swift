import Foundation

/// The story: a map with two worlds, and a gunfight at almost every stop.
/// The story, the title, and everything around them are in Adventure+Story and Adventure+Title.
public struct Adventure: Sendable {
    enum Screen: Equatable, Sendable {
        case title, stories, settings, notebook, letters
        /// A scene plays.
        case scene
        case choosingClass
        case map
        case camp
        case bag
        /// Out there, with a revolver.
        case field
        /// In front of a locked chest.
        case vault
        case finale
    }

    /// The screen closes, something changes behind it, and it opens again.
    struct Wipe: Sendable {
        let startedAt: Double
        let destination: Destination
        var hasChanged = false

        static let closing = 0.5, opening = 0.35
    }

    indirect enum Destination: Equatable, Sendable {
        case scene(Moment, then: Destination)
        case choosingClass, notebook, camp
        case map
        case stage(String)
        case finale
    }

    /// The hero got better in the middle of a fight.
    struct Growth: Sendable {
        let level: Int
        let at: Double
        /// What came with it.
        var learned: Power?
    }

    enum Purchase: Equatable, Sendable {
        case item(Item)
        case weapon, armor
        case spark, letters
        case leave
    }

    /// Menus and scenes always move in steps of this size, like the fights.
    private static let step = 1.0 / 60
    private static let longestFrame = 0.1
    private static let potionsAfterFainting = 3

    public let difficulty: Difficulty
    public internal(set) var journey: Journey
    /// All stories. The open one is only up to date in `stories`.
    var shelf: Bookshelf
    public internal(set) var settings: GameSettings
    /// Shared with the quick gunfights, so the app sets it when it changes outside.
    public var gold: Int
    /// Since the app last looked.
    public private(set) var defeated: [Enemy.ID: Int] = [:]
    /// True when something happened that shouldn't be lost.
    public internal(set) var needsSaving = false
    private(set) var savedAt = -10.0
    /// What to play, since the app last looked.
    var cues: [Cue] = []

    /// Change it with `show`.
    private(set) var screen: Screen
    private(set) var clock = 0.0
    private(set) var screenBeganAt = 0.0
    private(set) var wipe: Wipe?
    /// A short line at the top, such as what was in a chest.
    var news: (text: String, at: Double)?
    var projector: Projector?
    /// Where the scene leads.
    var afterScene = Destination.map
    var lockGame: LockGame?
    var titleMenu: Menu<TitleChoice>?
    var storyMenu: Menu<Int>?
    /// The story that goes away with the next press.
    var storyToErase: Int?
    var settingsMenu: Menu<Setting>?
    var notebookMenu: Menu<NotebookEntry>?
    /// How often each stop was entered on this trip.
    var visits: [String: Int] = [:]
    /// What Mochi thinks on the way in.
    var musing: String?

    var quest: Quest?
    /// The stop the quest is about.
    private(set) var stage = Stage.all[0]
    private(set) var growth: Growth?
    var classMenu: Menu<HeroClass>
    var shopMenu: Menu<Purchase>?
    private(set) var bagMenu: Menu<Item>?
    private var cameFrom = Screen.map
    /// The way across the map that is still ahead.
    var walk = Walk()
    var goldInThisStage = 0
    private var nextPotionAt = 0.0
    private var waitingPresses: [Press] = []
    private var pointer: Position?
    private var unplayedTime = 0.0
    var dice: Dice

    /// From stop to stop.
    struct Walk: Sendable {
        var from = 0
        var to = 0
        var goal = 0
        var startedAt = -10.0
        static let legTime = 0.32
    }

    /// Starts with the title.
    public init(stories: Bookshelf, settings: GameSettings, gold: Int, difficulty: Difficulty, seed: UInt64) {
        self.init(journey: stories.journey ?? Journey(), gold: gold, difficulty: difficulty, seed: seed)
        shelf = stories
        self.settings = settings
        openTitle()
    }

    /// Starts right on the map, or with the choice of a class.
    public init(journey: Journey = Journey(), gold: Int = 0, difficulty: Difficulty = .hard, seed: UInt64 = 1) {
        self.journey = journey
        shelf = Bookshelf(journey: journey)
        settings = GameSettings()
        self.gold = gold
        self.difficulty = difficulty
        dice = Dice(seed: seed)
        classMenu = Self.classMenu(for: journey)
        screen = journey.heroClass == nil ? .choosingClass : .map
        standAtStop()
    }

    /// Puts the hero on the map where the journey says.
    mutating func standAtStop() {
        let stop = Stage.named(journey.stop).index
        walk = Walk(from: stop, to: stop, goal: stop)
    }

    /// Every story as it is right now.
    public var stories: Bookshelf {
        var stories = shelf
        stories.keep(journey)
        return stories
    }

    /// Tells the game that everything so far is saved.
    public mutating func markSaved() {
        needsSaving = false
        defeated = [:]
        savedAt = clock
    }

    /// Hands over what is to be played, once.
    public mutating func takeCues() -> [Cue] {
        defer { cues = [] }
        return cues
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
            playStep(Self.step, presses: presses, controls: controls)
        }
    }

    private mutating func playStep(_ seconds: Double, presses: [Press], controls: Controls) {
        clock += seconds
        if advanceWipe() { return }
        for press in presses { hear(press) }
        switch screen {
        case .field: fight(controls, by: seconds)
        case .map: walkAlong()
        case .scene: watch(by: seconds)
        case .vault: pickLock(by: seconds)
        case .title, .stories, .settings, .notebook, .letters, .choosingClass, .camp, .bag, .finale: break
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

    mutating func go(to destination: Destination) {
        guard wipe == nil else { return }
        wipe = Wipe(startedAt: clock, destination: destination)
    }

    mutating func show(_ screen: Screen) {
        self.screen = screen
        screenBeganAt = clock
    }

    private mutating func arrive(at destination: Destination) {
        switch destination {
        case .scene(let moment, let next): play(moment, then: next)
        case .choosingClass: show(.choosingClass)
        case .notebook: openNotebook()
        case .camp:
            openShop()
            show(.camp)
        case .map:
            quest = nil
            show(.map)
        case .stage(let id):
            stage = Stage.named(id)
            goldInThisStage = 0
            growth = nil
            quest = Quest(mission(at: stage), gear: journey.gear, difficulty: difficulty, seed: dice.next())
            musing = Musings.thought(at: stage, visit: visits[id, default: 0])
            visits[id, default: 0] += 1
            show(.field)
        case .finale:
            quest = nil
            show(.finale)
        }
    }

    private func mission(at stage: Stage) -> Mission {
        Mission(
            place: stage.place, waves: stage.waves, toughness: stage.toughness, bite: stage.bite, bossToughness: stage.bossToughness, bossBite: stage.bossBite, treasure: stage.treasure, isTreasureTaken: journey.openedChests.contains(stage.id),
            vault: stage.vault?.position, isVaultOpen: journey.hasOpenedVault(in: stage), spareHearts: journey.count(of: .spareHeart)
        )
    }

    // MARK: Keys and mouse

    private mutating func point(at pointer: Position) {
        switch screen {
        case .title: titleMenu?.point(at: pointer)
        case .stories: storyMenu?.point(at: pointer)
        case .settings: settingsMenu?.point(at: pointer)
        case .notebook: notebookMenu?.point(at: pointer)
        case .scene: projector?.point(at: pointer)
        // The whole column under a portrait counts, like for a click.
        case .choosingClass: classMenu.point(at: Position(x: pointer.x, y: classMenu.top))
        case .camp: shopMenu?.point(at: pointer)
        case .bag: bagMenu?.point(at: pointer)
        case .map, .field, .vault, .letters, .finale: break
        }
    }

    private mutating func hear(_ press: Press) {
        if press.movesCursor, hasMenu { cues.append(.move) }
        switch screen {
        case .title: hearOnTitle(press)
        case .stories: chooseStory(press)
        case .settings: changeSettings(press)
        case .notebook: leaf(press)
        case .letters: if press.isYes || press == .back { go(to: .camp) }
        case .scene: projector?.hear(press)
        case .vault: hearAtVault(press)
        case .choosingClass: chooseClass(press)
        case .map: hearOnMap(press)
        case .camp: shop(press)
        case .bag: lookInBag(press)
        case .field:
            if press == .bag, wipe == nil { openBag() }
            if press == .back { go(to: .map) }
        case .finale:
            guard clock - screenBeganAt > 1.5 else { return }
            if press.isYes { go(to: .map) }
        }
    }

    private var hasMenu: Bool {
        switch screen {
        case .title, .stories, .settings, .notebook, .choosingClass, .camp, .bag: return true
        case .letters, .scene, .map, .field, .vault, .finale: return false
        }
    }

    // MARK: Picking a class

    static func classMenu(for journey: Journey) -> Menu<HeroClass> {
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
        needsSaving = true
        cues.append(.pick)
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
        case .notebook: openNotebook()
        case .swap:
            classMenu = Self.classMenu(for: journey)
            show(.choosingClass)
        case .back: openTitle()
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
        cues.append(.step)
        journey.stop = Stage.all[walk.to].id
    }

    private mutating func enterStop() {
        guard !isWalkingOnMap, walk.goal == walk.to else { return }
        let stage = Stage.all[walk.to]
        switch stage.kind {
        case .fights: go(to: .stage(stage.id), by: Moment.before(stage))
        case .camp:
            // Finding it is enough to go on.
            journey.clear(stage)
            needsSaving = true
            go(to: .camp, by: Moment.before(stage))
        }
        cues.append(.pick)
    }

    // MARK: The camp

    mutating func openShop() {
        var rows = Item.allCases.map { item in
            let owned = journey.count(of: item)
            return Menu<Purchase>.Row(
                name: "\(item.name)  (\(owned))", detail: "$\(item.price)", hint: item.summary,
                isReady: gold >= item.price && owned < Item.most, choice: .item(item)
            )
        }
        let heroClass = journey.heroClass ?? .knight
        rows.append(gearRow(tier: journey.weapon + 1, name: heroClass.weaponName, hint: "Hit harder, with everything.", nothing: "Best weapon", choice: .weapon))
        rows.append(gearRow(tier: journey.armor + 1, name: HeroClass.armorName, hint: "More health, and hits hurt less.", nothing: "Best armor", choice: .armor))
        rows.append(.init(
            name: "Spark  (\(journey.sparks))", detail: "$\(Letter.priceOfSpark)", hint: "Opens a chest that nothing else does. Your agents send one with every job they finish.",
            isReady: gold >= Letter.priceOfSpark && journey.sparks < Journey.mostSparks, choice: .spark
        ))
        let new = journey.unreadLetters > 0 ? "\(journey.unreadLetters) new" : ""
        rows.append(.init(name: "Letters from home", detail: new, hint: journey.letters.isEmpty ? "None yet. They come when an agent finishes a job." : "Read what they wrote.", isReady: !journey.letters.isEmpty, choice: .letters))
        rows.append(.init(name: "Leave", hint: "Back to the map.", choice: .leave))
        var menu = Menu(rows: rows, left: 80, top: 12.2, columnWidth: 52)
        menu.put(cursor: shopMenu?.cursor ?? 0)
        shopMenu = menu
    }

    private func gearRow(tier: Int, name: (Int) -> String, hint: String, nothing: String, choice: Purchase) -> Menu<Purchase>.Row {
        guard let price = Journey.price(ofTier: tier) else { return .init(name: nothing, detail: "yours", hint: hint, isReady: false, choice: choice) }
        return .init(name: name(tier), detail: "$\(price)", hint: hint, isReady: gold >= price, choice: choice)
    }

    private mutating func shop(_ press: Press) {
        if press == .back { return show(.map) }
        guard let choice = shopMenu?.hear(press) else {
            if press.isYes { cues.append(.refuse) }
            return
        }
        cues.append(choice == .leave || choice == .letters ? .pick : .buy)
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
        case .spark:
            gold -= Letter.priceOfSpark
            journey.gainSpark()
        case .letters: return openLetters()
        case .leave: return show(.map)
        }
        needsSaving = true
        openShop()
    }

    // MARK: The bag

    private mutating func openBag() {
        if screen != .bag {
            cameFrom = screen
            cues.append(.page)
        }
        let rows = Item.allCases.filter { journey.count(of: $0) > 0 }.map { item in
            Menu<Item>.Row(name: item.name, detail: "x\(journey.count(of: item))", hint: item.summary, isReady: isUseful(item), choice: item)
        }
        var menu = Menu(rows: rows, left: 14, top: 25, columnWidth: 40)
        menu.put(cursor: bagMenu?.cursor ?? 0)
        bagMenu = menu
        show(.bag)
    }

    /// Only out there, because everywhere else everything is full.
    private func isUseful(_ item: Item) -> Bool {
        guard let hero = quest?.hero else { return false }
        switch item {
        case .potion: return hero.health < hero.gear.health
        case .ether: return hero.focus < hero.gear.focus
        case .tonic, .bomb, .smokeBall: return true
        case .spareHeart: return false
        }
    }

    private mutating func lookInBag(_ press: Press) {
        if press == .back || press == .bag { return show(cameFrom) }
        guard let item = bagMenu?.hear(press) else { return }
        use(item)
        show(cameFrom)
    }

    private mutating func use(_ item: Item) {
        guard isUseful(item), journey.count(of: item) > 0 else { return cues.append(.refuse) }
        journey.remove(item)
        quest?.use(item)
        needsSaving = true
        cues.append(.heal)
    }

    // MARK: Out there

    private mutating func fight(_ controls: Controls, by seconds: Double) {
        guard wipe == nil, quest != nil else { return }
        if controls.held.contains(.potion), clock > nextPotionAt {
            nextPotionAt = clock + 0.8
            use(.potion)
        }
        quest?.advance(by: seconds, controls: controls)
        cues += quest?.takeCues() ?? []
        for event in quest?.takeEvents() ?? [] { hear(of: event) }
        guard quest?.isOver == true else { return }
        // Fainting costs half of what this stop brought. What was learned stays.
        gold -= max(0, goldInThisStage) / 2
        goldInThisStage = 0
        // Nobody gets stuck because they ran out.
        while journey.count(of: .potion) < Self.potionsAfterFainting { journey.add(.potion) }
        needsSaving = true
        go(to: .map)
    }

    private mutating func hear(of event: Quest.Event) {
        switch event {
        case .defeated(let id):
            defeated[id, default: 0] += 1
            learn(from: id)
        case .gold(let amount):
            gold = max(0, gold + amount)
            goldInThisStage += amount
        case .touchedLock: openVault()
        case .opened(let item):
            journey.add(item)
            journey.openChest(in: stage)
            news = ("Found: \(item.name)", clock)
            cues.append(.chest)
            needsSaving = true
        case .usedSpareHeart:
            journey.remove(.spareHeart)
            news = ("The spare heart got you up again", clock)
            needsSaving = true
        case .reachedFlag:
            let isTheEnd = stage == Stage.all.last && (!journey.hasWon || settings.showsScenes && !journey.seen.contains(.homeAgain))
            journey.clear(stage)
            needsSaving = true
            cues.append(.flag)
            go(to: isTheEnd ? .scene(.homeAgain, then: .finale) : .map, by: Moment.after(stage))
        }
    }

    private mutating func learn(from id: Enemy.ID) {
        let before = journey.level
        journey.learn(stage.experience(for: id))
        guard journey.level > before else { return }
        let learned = Power.Slot.allCases.first { $0.level > before && $0.level <= journey.level }
        growth = Growth(level: journey.level, at: clock, learned: learned.map { quest!.hero.gear.heroClass.power(in: $0) })
        quest?.grow(into: journey.gear)
        cues.append(.levelUp)
        needsSaving = true
    }
}
