/// The player's numbers. They come from the class and its level in the story, or from upgrades in the quick gunfights.
public struct Gear: Equatable, Sendable {
    let heroClass: HeroClass
    /// Decides which powers are there.
    let level: Int

    var revolverDamage: Double
    /// Of the strike, and of the three powers.
    var strikeDamage: Double
    var firstDamage: Double
    var secondDamage: Double
    var finaleDamage: Double
    var health: Double
    var focus: Double
    var focusPerSecond: Double
    /// 1 is the usual pace.
    var speed: Double
    /// What hits are multiplied by.
    var softening = 1.0

    /// Steps go from 0, at the start, to about 4.
    private init(_ heroClass: HeroClass, level: Int, revolver: Double, strike: Double, first: Double, second: Double, health: Double, focus: Double) {
        self.heroClass = heroClass
        self.level = level
        let build = heroClass.build
        revolverDamage = (18 + 8 * revolver) * build.aim
        strikeDamage = (12 + 6 * strike) * build.strike
        firstDamage = 20 + 9 * first
        secondDamage = 26 + 11 * second
        finaleDamage = 46 + 10 * (first + second)
        self.health = (build.health * (1 + 0.3 * health)).rounded()
        self.focus = (build.focus * (1 + 0.25 * focus)).rounded()
        focusPerSecond = (7 + 2 * focus) * build.focus / 100
        speed = build.speed
    }

    /// For the quick gunfights: every power is there from the start, and gold makes them better.
    public init(levels: [Upgrade: Int] = [:], heroClass: HeroClass = .knight) {
        func steps(_ upgrade: Upgrade) -> Double { Double((levels[upgrade] ?? 1) - 1) }
        self.init(
            heroClass, level: Level.top, revolver: steps(.revolver), strike: steps(.sword), first: steps(.fireball),
            second: steps(.lightning), health: steps(.health), focus: steps(.focus)
        )
    }

    /// For the story.
    init(heroClass: HeroClass, level: Int, weapon: Int, armor: Int) {
        let grown = Double(level - 1) / Double(Level.top - 1) * 3.4, edge = grown + Double(weapon - 1) * 0.35, plate = grown + Double(armor - 1) * 0.35
        self.init(heroClass, level: level, revolver: edge, strike: edge, first: edge, second: edge, health: plate, focus: grown)
        softening = 1 - 0.04 * Double(armor - 1)
    }

    func has(_ slot: Power.Slot) -> Bool { level >= slot.level }

    func damage(of slot: Power.Slot) -> Double {
        switch slot {
        case .strike: return strikeDamage
        case .first: return firstDamage
        case .second: return secondDamage
        case .finale: return finaleDamage
        }
    }
}
