/// How far the player has come in the turn-based game. This is what gets saved.
///
/// Gold isn't part of it, because the wallet holds the gold of both games.
public struct Journey: Codable, Equatable, Sendable {
    /// Nil until the player has picked one.
    var heroClass: HeroClass?
    /// Every class learns on its own.
    private(set) var experience: [HeroClass: Int] = [:]
    private(set) var weapon = 1
    private(set) var armor = 1
    private(set) var bag: [Item: Int] = [.potion: 3, .ether: 1]
    private(set) var cleared: Set<String> = []
    /// Chests stay open.
    private(set) var openedChests: Set<String> = []
    /// Where the hero stands on the map.
    var stop = Stage.all[0].id

    // MARK: The story

    /// Scenes that were played, so none of them comes twice.
    private(set) var seen: Set<Moment> = []
    private(set) var openedVaults: Set<String> = []
    /// Pages of the notebook, by number.
    private(set) var pages: Set<Int> = []
    private(set) var charms: Set<Charm> = []
    /// Light that finished work gives off. The first one is from Wick.
    private(set) var sparks = 1
    /// Newest first.
    private(set) var letters: [Letter] = []
    private(set) var unreadLetters = 0
    /// Nil until the player has been on top of the mountain.
    public var ending: Ending?

    static let topTier = 5
    static let mostSparks = 9

    public init() {}

    /// Games saved before there was a story lack the newer parts, and so will this one some day.
    public init(from decoder: Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        func read<Value: Decodable>(_ key: CodingKeys, or usual: Value) throws -> Value { try saved.decodeIfPresent(Value.self, forKey: key) ?? usual }
        heroClass = try saved.decodeIfPresent(HeroClass.self, forKey: .heroClass)
        experience = try read(.experience, or: experience)
        weapon = try read(.weapon, or: weapon)
        armor = try read(.armor, or: armor)
        bag = try read(.bag, or: bag)
        cleared = try read(.cleared, or: cleared)
        openedChests = try read(.openedChests, or: openedChests)
        stop = try read(.stop, or: stop)
        seen = try read(.seen, or: seen)
        openedVaults = try read(.openedVaults, or: openedVaults)
        pages = try read(.pages, or: pages)
        charms = try read(.charms, or: charms)
        sparks = try read(.sparks, or: sparks)
        letters = try read(.letters, or: letters)
        unreadLetters = try read(.unreadLetters, or: unreadLetters)
        ending = try saved.decodeIfPresent(Ending.self, forKey: .ending)
    }

    /// A hero who is already somewhere, for videos and tests. `stops` is how many stops of the map are done.
    public init(heroClass: HeroClass, level: Int, stops: Int) {
        self.heroClass = heroClass
        experience[heroClass] = Level.experience(for: level)
        cleared = Set(Stage.all.prefix(stops).map(\.id))
        stop = Stage.all[min(stops, Stage.all.count - 1)].id
        weapon = 1 + level / 5
        armor = 1 + level / 5
    }

    // MARK: Growing

    var level: Int { Level.reached(with: experience[heroClass ?? .knight] ?? 0) }
    var progress: Double { Level.progress(with: experience[heroClass ?? .knight] ?? 0) }

    mutating func learn(_ points: Int) { experience[heroClass ?? .knight, default: 0] += points }

    func level(of heroClass: HeroClass) -> Int { Level.reached(with: experience[heroClass] ?? 0) }

    /// With gear.
    var stats: Stats {
        var stats = (heroClass ?? .knight).stats(at: level)
        let edge = 1 + 0.07 * Double(weapon - 1), plate = 1 + 0.07 * Double(armor - 1)
        stats.attack *= edge
        stats.magic *= edge
        stats.defense *= plate
        stats.health = (stats.health * plate).rounded()
        for charm in charms { charm.improve(&stats) }
        return stats
    }

    // MARK: Things

    /// What the next weapon or armor costs. Nil when there is nothing better.
    static func price(ofTier tier: Int) -> Int? { tier <= topTier ? [80, 220, 480, 900][tier - 2] : nil }

    mutating func improveWeapon() { weapon = min(Self.topTier, weapon + 1) }
    mutating func improveArmor() { armor = min(Self.topTier, armor + 1) }

    func count(of item: Item) -> Int { bag[item] ?? 0 }
    mutating func add(_ item: Item) { bag[item] = min(Item.most, count(of: item) + 1) }
    mutating func remove(_ item: Item) { bag[item] = max(0, count(of: item) - 1) }
    mutating func replaceBag(with bag: [Item: Int]) { self.bag = bag }

    // MARK: The map

    mutating func clear(_ stage: Stage) { cleared.insert(stage.id) }
    mutating func openChest(in stage: Stage) { openedChests.insert(stage.id) }

    func hasCleared(_ stage: Stage) -> Bool { cleared.contains(stage.id) }

    /// The first stop is always open. Every other one needs the stop before it.
    func isOpen(_ stage: Stage) -> Bool { stage.index == 0 || hasCleared(Stage.all[stage.index - 1]) }

    var hasWon: Bool { hasCleared(Stage.all[Stage.all.count - 1]) }

    // MARK: The story

    /// What shows in the window of the workroom.
    public var beacon: Beacon {
        guard hasWon || ending != nil else { return seen.contains(.blankSlip) ? .farAway : .none }
        return ending == .doItByHand ? .byHand : .crooked
    }

    var hasBegun: Bool { heroClass != nil || !seen.isEmpty }

    mutating func remember(_ moment: Moment) { seen.insert(moment) }

    func hasOpenedVault(in stage: Stage) -> Bool { openedVaults.contains(stage.id) }

    /// Takes everything out of a locked chest, except for the gold.
    mutating func empty(_ vault: Vault, in stage: Stage) {
        openedVaults.insert(stage.id)
        vault.items.forEach { add($0) }
        if let charm = vault.charm { charms.insert(charm) }
        if let page = Notebook.page(at: stage) { pages.insert(page) }
    }

    mutating func gainSpark() { sparks = min(Self.mostSparks, sparks + 1) }
    mutating func spendSpark() { sparks = max(0, sparks - 1) }

    mutating func receive(_ letter: Letter) {
        letters = Array(([letter] + letters).prefix(Letter.most))
        unreadLetters = min(Letter.most, unreadLetters + 1)
        gainSpark()
    }

    mutating func readLetters() { unreadLetters = 0 }
}
