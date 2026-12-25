/// The whole story, played by the computer without drawing anything. Shows whether the game is too hard or too easy.
public struct Playthrough: Sendable {
    public private(set) var adventure: Adventure
    private var pilot: AdventurePilot
    /// How often the hero fainted at each stop.
    public private(set) var faints: [String: Int] = [:]
    /// When each stop was cleared for the first time, in minutes, and the hero's level then.
    public private(set) var log: [(stop: String, minutes: Double, level: Int)] = []
    private var hasFainted = false

    /// `reaction` is how long the computer player takes to notice danger, in seconds.
    public init(as heroClass: HeroClass, on difficulty: Difficulty = .hard, reaction: Double = 0.2, seed: UInt64 = 1) {
        var settings = GameSettings()
        settings.showsScenes = false
        adventure = Adventure(stories: Bookshelf(), settings: settings, gold: 0, difficulty: difficulty, seed: seed)
        pilot = AdventurePilot(heroClass: heroClass, hesitation: 0.05, reaction: reaction)
    }

    public var isWon: Bool { adventure.journey.hasWon }
    public var minutes: Double { adventure.clock / 60 }
    public var level: Int { adventure.journey.level }
    public var totalFaints: Int { faints.values.reduce(0, +) }

    /// Plays on until the story is won or the time is up.
    public mutating func run(minutes: Double, watch: (Adventure) -> Void = { _ in }) {
        let frame = 1.0 / 30
        while !isWon, self.minutes < minutes {
            let cleared = Stage.all.filter(adventure.journey.hasCleared).count
            adventure.advance(by: frame, controls: pilot.controls(for: adventure))
            watch(adventure)
            let isDown = adventure.quest?.hasFainted == true
            if isDown, !hasFainted { faints[adventure.stage.id, default: 0] += 1 }
            hasFainted = isDown
            if Stage.all.filter(adventure.journey.hasCleared).count > cleared { log.append((adventure.stage.id, self.minutes, level)) }
        }
    }
}
