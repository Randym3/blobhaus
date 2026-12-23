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

    static let topTier = 5

    public init() {}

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
}
