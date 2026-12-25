import Foundation

/// What the player owns. Gold is a toy and stays in the game. Credits stand for model time, which costs real money.
///
/// This copy lives on the player's Mac, where anyone can edit it. That is fine for gold and upgrades.
/// Before credits buy anything real, `trade`, `earnFromAd`, and `redeem` have to run on a server.
public struct Wallet: Codable, Equatable, Sendable {
    public private(set) var gold = 0
    public private(set) var credits = 0
    public private(set) var levels: [Upgrade: Int] = [:]
    public private(set) var defeated: [Enemy.ID: Int] = [:]
    public private(set) var passes: [ModelTier: Int] = [:]
    /// The open story of the turn-based game. Missing in games saved before there was one.
    public private(set) var journey: Journey?
    /// All stories. Missing in games saved when there was only one.
    private var shelf: Bookshelf?
    private var gameSettings: GameSettings?
    private var today = Today(date: .distantPast)

    private struct Today: Codable, Equatable {
        var date: Date
        var adsWatched = 0
        var creditsTraded = 0
    }

    public init() {}

    public func gear(as heroClass: HeroClass) -> Gear { Gear(levels: levels, heroClass: heroClass) }

    public func level(of upgrade: Upgrade) -> Int { levels[upgrade] ?? 1 }

    public mutating func bank(_ haul: Quest.Haul) {
        gold += haul.gold
        defeated.merge(haul.defeated, uniquingKeysWith: +)
    }

    /// The turn-based game spends and earns as it goes, so it says what is in the purse now.
    public mutating func keep(_ stories: Bookshelf, gold: Int, defeated: [Enemy.ID: Int]) {
        self.stories = stories
        self.gold = gold
        self.defeated.merge(defeated, uniquingKeysWith: +)
    }

    public var stories: Bookshelf {
        get { shelf ?? Bookshelf(journey: journey) }
        set {
            shelf = newValue
            journey = newValue.journey
        }
    }

    public var settings: GameSettings {
        get { gameSettings ?? GameSettings() }
        set { gameSettings = newValue }
    }

    public func canBuy(_ upgrade: Upgrade) -> Bool {
        upgrade.price(from: level(of: upgrade)).map { $0 <= gold } ?? false
    }

    public mutating func buy(_ upgrade: Upgrade) {
        guard canBuy(upgrade), let price = upgrade.price(from: level(of: upgrade)) else { return }
        gold -= price
        levels[upgrade] = level(of: upgrade) + 1
    }

    // MARK: Credits

    public func tradesLeft(on date: Date = Date()) -> Int {
        (Prices.creditsFromGoldPerDay - on(date).creditsTraded) / Prices.creditsPerTrade
    }

    public func canTrade(on date: Date = Date()) -> Bool {
        gold >= Prices.goldPerTrade && tradesLeft(on: date) > 0
    }

    public mutating func trade(on date: Date = Date()) {
        guard canTrade(on: date) else { return }
        today = on(date)
        today.creditsTraded += Prices.creditsPerTrade
        gold -= Prices.goldPerTrade
        credits += Prices.creditsPerTrade
    }

    public func adsLeft(on date: Date = Date()) -> Int { Prices.adsPerDay - on(date).adsWatched }

    public mutating func earnFromAd(on date: Date = Date()) {
        guard adsLeft(on: date) > 0 else { return }
        today = on(date)
        today.adsWatched += 1
        credits += Prices.creditsPerAd
    }

    public func canRedeem(_ tier: ModelTier) -> Bool { tier.price.map { $0 <= credits } ?? false }

    public mutating func redeem(_ tier: ModelTier) {
        guard canRedeem(tier), let price = tier.price else { return }
        credits -= price
        passes[tier, default: 0] += 1
    }

    /// The daily limits start over at midnight where the player is.
    private func on(_ date: Date) -> Today {
        Calendar.current.isDate(today.date, inSameDayAs: date) ? today : Today(date: date)
    }
}
