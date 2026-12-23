/// One kind of enemy. Everything the game and the enemy list need to know about it is here.
public struct Enemy: Identifiable, Equatable, Sendable {
    public enum ID: String, CaseIterable, Codable, Sendable {
        case bug, typo, meetingInvite, nullPointer, scopeCreep
        case spaghettiCode, zombieProcess, mergeConflict, techDebt, monolith
        case memoryLeak, raceCondition, mysteryPackage, infiniteLoop, dependencyHell
        case flakyTest, spamBot, phishingEmail, heisenbug, deadline
        case scriptKiddie, blackHat, ransomer, zeroDay
    }

    /// How it gets around.
    enum Movement: Equatable, Sendable {
        case chases
        case zigzags
        /// Vanishes and shows up closer to you.
        case blinks
        /// Backs off when you come near.
        case keepsDistance
        /// Stops, then dashes in a straight line.
        case charges
        case circles
        /// Pretends to be gold until you are close.
        case lurks
        /// Only moves while you look the other way.
        case sneaks
        /// Hides behind things and leans out to shoot. Only hackers do this.
        case takesCover
    }

    /// What makes it annoying.
    enum Trick: Equatable, Sendable {
        case summons(ID, every: Double)
        case shoots(Shot.Kind, every: Double)
        case fallsApart(into: ID, count: Int)
        case standsUpAgain
        case grows
        case slowsYou
        case takesGold(Int)
        case blowsUp
        /// Hits only count half of the time.
        case flickers
        case speedsUpWhenHurt
    }

    public let id: ID
    public let name: String
    /// The real-life problem it stands for.
    public let story: String
    /// What the player should know, in one sentence.
    public let advice: String
    public let place: Place
    public var isBoss = false
    public let health: Double
    public let damage: Double
    /// In columns per second.
    public let speed: Double
    public let gold: ClosedRange<Int>
    /// How close to its middle a hit has to land, in columns.
    let radius: Double
    let movement: Movement
    var tricks: [Trick] = []
    /// What you have to break before you can hurt it. Only on hard, and only some have one.
    public var shield = 0.0
    /// Only for hackers.
    var shotsInARow = 1

    public var isHacker: Bool { movement == .takesCover }

    public static func == (one: Enemy, other: Enemy) -> Bool { one.id == other.id }
}
