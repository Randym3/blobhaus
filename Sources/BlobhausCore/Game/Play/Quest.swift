import Foundation

/// A gunfight: waves of enemies, in one stop of the story or on four small screens in a row until you go home.
public struct Quest: Sendable {
    /// What you bring home.
    public struct Haul: Equatable, Sendable {
        public internal(set) var gold = 0
        public internal(set) var defeated: [Enemy.ID: Int] = [:]
    }

    enum Stage: Equatable, Sendable {
        case fighting
        /// The way to the next screen is open.
        case cleared
        case fainted(at: Double)
    }

    /// Where feet can stand.
    static let arena = Area(columns: 7...142, rows: 14...42)

    /// Hard limits, so a long fight can never slow the computer down.
    enum Limit {
        static let foes = 14
        static let shots = 40
        static let drops = 24
        static let effects = 90
    }

    /// The game always moves in steps of this size. Slow computers draw fewer frames but play the same game.
    private static let step = 1.0 / 60
    /// After a hiccup, time is dropped instead of caught up on.
    private static let longestFrame = 0.1

    let difficulty: Difficulty
    private(set) var mission: Mission?
    public private(set) var place = Place.backlogFields
    public internal(set) var haul = Haul()
    /// Rises each time you get through all four places. Enemies grow with it.
    private(set) var round = 1
    private(set) var wave = 0
    private(set) var stage = Stage.fighting
    private(set) var stageBeganAt = 0.0
    private(set) var clock = 0.0
    /// Time that is too short for a step. Drawing looks this far ahead, so movement stays even.
    private(set) var unplayedTime = 0.0
    /// A hit from the revolver holds the world still for a blink.
    private var frozenFor = 0.0
    /// The rogue shoots everyone at once while this lasts, and time crawls.
    var deadeye: Deadeye?

    var hero: Hero
    private(set) var scarf: Scarf
    var camera: Camera
    var covers: [Cover]
    var foes: [Foe] = []
    var shots: [Shot] = []
    var drops: [Drop] = []
    /// Where the crosshair is.
    var crosshair = Position(x: 60, y: 28)
    var chest: Chest?
    var lockedChest: LockedChest?
    var foundAt = -10.0
    private var hasReachedFlag = false
    /// Whoever wins right next to the flag still gets to look for chests first.
    private var hasLeftFlag = false
    var events: [Event] = []
    /// What to play, since somebody last asked.
    var cues: [Cue] = []
    /// Where the hero was last seen. Foes go there.
    var quarry = Position(x: 24, y: 28)
    private(set) var effects: [Effect] = []
    var dice: Dice
    private var foesSoFar = 0

    public init(gear: Gear = Gear(), difficulty: Difficulty = .hard, seed: UInt64 = 1) {
        self.difficulty = difficulty
        let start = Position(x: 24, y: 28)
        hero = Hero(gear: gear, position: start)
        scarf = Scarf(at: start)
        camera = Camera(on: start)
        covers = place.covers
        dice = Dice(seed: seed)
        sendWave()
    }

    /// One stop of the story.
    init(_ mission: Mission, gear: Gear, difficulty: Difficulty, seed: UInt64) {
        self.init(gear: gear, difficulty: difficulty, seed: seed)
        self.mission = mission
        place = mission.place
        covers = place.covers
        foes = []
        hero.position = pushedOutOfCover(Position(x: 18, y: 30), radius: Hero.radius)
        camera = Camera(on: hero.position)
        scarf = Scarf(at: hero.position)
        placeTreasures(of: mission)
        sendWave()
    }

    /// True once the hero has fainted and had a moment to feel bad about it.
    public var isOver: Bool {
        if case .fainted(let time) = stage { return clock - time > 2.5 }
        return false
    }

    public var hasFainted: Bool { hero.hasFainted }

    /// Walking home keeps everything. Fainting costs half of the gold.
    public var finalHaul: Haul {
        var haul = haul
        if hero.hasFainted { haul.gold /= 2 }
        return haul
    }

    private var waves: [[Enemy.ID]] {
        if let mission { return mission.waves }
        return zip(place.waves, place.reinforcements).map { difficulty.hasReinforcements ? $0 + $1 : $0 }
    }

    var waveCount: Int { waves.count }
    var isCleared: Bool { stage == .cleared }
    /// Nobody is there who could shoot.
    var isCalm: Bool { foes.isEmpty }
    var isBossFight: Bool { foes.contains(where: \.enemy.isBoss) }

    private func toughness(of enemy: Enemy) -> Double { (enemy.isBoss ? mission?.bossToughness : mission?.toughness) ?? difficulty.quickToughness + 0.5 * Double(round - 1) }
    private func bite(of enemy: Enemy) -> Double { (enemy.isBoss ? mission?.bossBite : mission?.bite) ?? difficulty.quickBite + 0.5 * Double(round - 1) }

    public mutating func advance(by seconds: Double, controls: Controls) {
        unplayedTime += min(seconds, Self.longestFrame)
        while unplayedTime >= Self.step {
            unplayedTime -= Self.step
            playStep(Self.step, controls: controls)
        }
    }

    mutating func freeze(for seconds: Double) { frozenFor = seconds }

    private mutating func playStep(_ seconds: Double, controls: Controls) {
        if frozenFor > 0 {
            frozenFor -= seconds
            return
        }
        var seconds = seconds
        if deadeye != nil {
            aimAtEveryone(by: seconds)
            seconds *= Deadeye.slowness
        }
        clock += seconds
        effects.removeAll { $0.age(at: clock) >= 1 }
        camera.follow(cameraTarget, seconds: seconds)
        scarf.follow(hero.position, wind: -3 + 2 * sin(clock * 2.3), seconds: seconds)
        if case .fainted = stage { return }
        moveHero(controls, by: seconds)
        if !hero.isHidden(at: clock) { quarry = hero.position }
        moveFoes(by: seconds)
        moveShots(by: seconds)
        collectDrops(by: seconds)
        buryFoes()
        lookForTreasures()
        if hero.hasFainted, let left = mission?.spareHearts, left > 0 {
            mission?.spareHearts -= 1
            hero.getUp(now: clock)
            show(.sparkle, at: hero.position)
            show(.ring(radius: 24), at: hero.position)
            events.append(.usedSpareHeart)
            play(.heal)
        } else if hero.hasFainted {
            play(.fainted)
            change(to: .fainted(at: clock))
        } else if stage == .fighting, foes.isEmpty {
            finishWave()
        } else if stage == .cleared, mission != nil {
            let distance = hero.position.distance(to: Self.flag)
            if distance > 13 { hasLeftFlag = true }
            guard !hasReachedFlag, hasLeftFlag, distance < 9 else { return }
            hasReachedFlag = true
            events.append(.reachedFlag)
        } else if stage == .cleared, hero.position.x >= Double(Self.arena.columns.upperBound) {
            enterNextPlace()
        }
    }

    /// A little ahead of the hero, toward where things happen.
    private var cameraTarget: Position {
        hero.position.moved(hero.velocity, for: 0.25).moved(hero.isGunOut(at: clock) ? hero.aim : hero.facing, by: 7)
    }

    // MARK: Waves and places

    private mutating func finishWave() {
        if wave + 1 < waves.count {
            wave += 1
            stageBeganAt = clock
            sendWave()
        } else {
            hero.heal(hero.gear.health * 0.4)
            change(to: .cleared)
            play(.won)
        }
    }

    private mutating func sendWave() {
        for id in waves[wave] { summon(id, at: randomSpot()) }
    }

    private mutating func enterNextPlace() {
        if let next = place.next {
            place = next
        } else {
            place = .backlogFields
            round += 1
        }
        wave = 0
        shots = []
        drops = []
        covers = place.covers
        hero.position = pushedOutOfCover(Position(x: Double(Self.arena.columns.lowerBound + 6), y: hero.position.y), radius: Hero.radius)
        camera = Camera(on: hero.position)
        scarf = Scarf(at: hero.position)
        change(to: .fighting)
        sendWave()
    }

    private mutating func change(to stage: Stage) {
        self.stage = stage
        stageBeganAt = clock
    }

    /// Never right next to the hero.
    private mutating func randomSpot() -> Position {
        let options = (0..<8).map { _ in
            Position(Cell(column: .random(in: 30...138, using: &dice), row: .random(in: 17...41, using: &dice)))
        }
        return options.first { $0.distance(to: hero.position) > 45 } ?? options[0]
    }

    // MARK: Adding things, never more than the limits

    mutating func summon(_ id: Enemy.ID, at position: Position) {
        guard foes.count < Limit.foes else { return }
        foesSoFar += 1
        let enemy = Enemy.named(id), spot = pushedOutOfCover(position, radius: 6)
        foes.append(Foe(id: foesSoFar, enemy: enemy, position: spot, toughness: toughness(of: enemy), bite: bite(of: enemy), difficulty: difficulty, now: clock))
    }

    mutating func fire(_ shot: Shot) {
        if shots.count < Limit.shots { shots.append(shot) }
    }

    mutating func leave(_ kind: Drop.Kind, at position: Position) {
        if drops.count >= Limit.drops { drops.removeFirst() }
        drops.append(Drop(kind: kind, droppedAt: clock, position: pushedOutOfCover(position, radius: 2)))
    }

    mutating func play(_ cue: Cue) {
        if cues.count < 12 { cues.append(cue) }
    }

    mutating func show(_ kind: Effect.Kind, at position: Position) {
        if effects.count >= Limit.effects { effects.removeFirst() }
        effects.append(Effect(kind: kind, position: position, startedAt: clock))
        if let cue = kind.cue { play(cue) }
    }
}

extension Area {
    func keepInside(_ position: Position) -> Position {
        Position(
            x: min(Double(columns.upperBound), max(Double(columns.lowerBound), position.x)),
            y: min(Double(rows.upperBound), max(Double(rows.lowerBound), position.y))
        )
    }
}
