import Foundation

/// A fight in turns. Everyone's gauge fills with time, and whoever is full acts. While you choose, time stands still.
struct Battle: Sendable {
    enum Phase: Sendable {
        case opening
        case filling
        case choosing
        case acting(Performance)
        /// The hero turns around and hopes for the best.
        case running(succeeds: Bool)
        case won
        case lost
        case fled
    }

    /// Whom to use something on.
    struct Aiming: Sendable {
        let order: Order
        var target: Fighter.ID
    }

    enum Limit {
        static let foes = 3
        static let effects = 60
    }

    static let heroID = 0
    /// How long the hero's gauge takes to fill, in seconds.
    private static let turnLength = 1.15

    let place: Place
    let difficulty: Difficulty
    let heroClass: HeroClass
    let foeLevel: Int
    let isBossFight: Bool

    var fighters: [Fighter]
    private(set) var clock = 0.0
    private(set) var phase = Phase.opening
    private(set) var phaseBeganAt = 0.0
    private(set) var effects: [Effect] = []
    private(set) var shaking = 0.0
    var mayShake = true
    /// What to play, since the last look.
    var cues: [Cue] = []
    private var frozenFor = 0.0

    var menus: [Menu<Order>] = []
    var aiming: Aiming?
    /// What the hero did last, so the cursor starts there.
    var lastCommand = 0
    var bag: [Item: Int]
    var turnsSpentRunning = 0

    /// What there is to take home.
    var gold = 0
    var experience = 0
    var loot: [Item] = []
    var defeated: [Enemy.ID: Int] = [:]
    var dice: Dice
    private var fightersSoFar = 1

    var hero: Fighter {
        get { fighters[0] }
        set { fighters[0] = newValue }
    }
    var foes: [Fighter] { fighters.filter { !$0.isHero && $0.isStanding } }

    init(against enemies: [Enemy.ID], level: Int, in place: Place, journey: Journey, vitals: Vitals, difficulty: Difficulty, seed: UInt64) {
        self.place = place
        self.difficulty = difficulty
        heroClass = journey.heroClass ?? .knight
        foeLevel = level
        isBossFight = enemies.contains { Enemy.named($0).isBoss }
        bag = Dictionary(uniqueKeysWithValues: Item.allCases.map { ($0, journey.count(of: $0)) })
        dice = Dice(seed: seed)
        fighters = [Fighter(
            id: Self.heroID, kind: .hero(heroClass), level: journey.level, stats: journey.stats, home: Self.heroSpot,
            health: vitals.health, mana: vitals.mana, energy: vitals.energy
        )]
        fighters[0].gauge = 0.75
        for id in enemies { join(id) }
    }

    // MARK: Who stands where

    static let heroSpot = Position(x: 50, y: 25)

    private static let foeSpots = [Position(x: 92, y: 24), Position(x: 109, y: 20.5), Position(x: 109, y: 28)]
    private static let bossFightSpots = [Position(x: 104, y: 25), Position(x: 80, y: 20.5), Position(x: 82, y: 28)]

    /// Adds an enemy where there is room. Nothing happens when there is none.
    mutating func join(_ id: Enemy.ID) {
        let taken = foes.map(\.home)
        guard let spot = (isBossFight ? Self.bossFightSpots : Self.foeSpots).first(where: { !taken.contains($0) }) else { return }
        let enemy = Enemy.named(id)
        // Friends that a boss calls are weaker than the boss.
        let level = isBossFight && !enemy.isBoss ? max(1, foeLevel - 2) : foeLevel
        var fighter = Fighter(id: fightersSoFar, kind: .foe(enemy), level: level, stats: enemy.stats(at: level, on: difficulty), home: spot, now: clock)
        fighter.gauge = .random(in: 0...0.45, using: &dice)
        fighter.nextMove = enemy.isBoss ? 0 : .random(in: 0..<enemy.book.moves.count, using: &dice)
        fightersSoFar += 1
        fighters.append(fighter)
    }

    subscript(id: Fighter.ID) -> Fighter {
        get { fighters.first { $0.id == id }! }
        set { fighters[fighters.firstIndex { $0.id == id }!] = newValue }
    }

    // MARK: Time

    mutating func advance(by seconds: Double) {
        if frozenFor > 0 {
            frozenFor -= seconds
            return
        }
        clock += seconds
        effects.removeAll { $0.age(at: clock) >= 1 }
        shaking = max(0, shaking - 2.6 * seconds)
        switch phase {
        case .opening:
            if clock - phaseBeganAt > 0.7 { change(to: .filling) }
        case .filling: fillGauges(by: seconds)
        case .choosing, .won, .lost, .fled: break
        case .acting(let performance): act(performance)
        case .running(let succeeds):
            guard clock - phaseBeganAt > 0.9 else { return }
            if succeeds { change(to: .fled) } else { endTurn(of: Self.heroID) }
        }
    }

    private mutating func fillGauges(by seconds: Double) {
        let pace = seconds / (Self.turnLength * heroClass.stats(at: hero.level).speed)
        for index in fighters.indices where fighters[index].isStanding { fighters[index].gauge += fighters[index].speed * pace }
        guard let ready = fighters.filter({ $0.isStanding && $0.gauge >= 1 }).max(by: { $0.gauge < $1.gauge }) else { return }
        startTurn(of: ready.id)
    }

    mutating func change(to phase: Phase) {
        self.phase = phase
        phaseBeganAt = clock
    }

    mutating func freeze(for seconds: Double) { frozenFor = max(frozenFor, seconds) }
    mutating func shake(_ strength: Double) { if mayShake { shaking = min(1, shaking + strength) } }

    /// `up` is height above the ground, in columns.
    mutating func show(_ kind: Effect.Kind, at position: Position) {
        if effects.count >= Limit.effects { effects.removeFirst() }
        effects.append(Effect(kind: kind, position: position, startedAt: clock))
    }

    // MARK: Turns

    private mutating func startTurn(of id: Fighter.ID) {
        self[id].isGuarding = false
        if self[id].has(.poisoned) {
            let fighter = self[id]
            hurt(id, by: max(1, fighter.stats.health * (fighter.isBoss ? 0.025 : 0.08)), tint: .healing)
            guard case .filling = phase, self[id].isStanding else { return }
        }
        if self[id].has(.stunned) {
            show(.number("...", .quiet), at: self[id].home)
            return endTurn(of: id)
        }
        if id == Self.heroID {
            hero.gain(energy: 14)
            openCommands()
            change(to: .choosing)
        } else {
            takeFoeTurn(id)
        }
    }

    mutating func endTurn(of id: Fighter.ID, keeping fresh: Ailment? = nil) {
        if fighters.contains(where: { $0.id == id }) {
            self[id].gauge = 0
            self[id].countDownAilments(except: fresh)
        }
        change(to: .filling)
    }

    private mutating func takeFoeTurn(_ id: Fighter.ID) {
        guard let moves = self[id].enemy?.book.moves else { return }
        var move = moves[self[id].nextMove % moves.count]
        self[id].nextMove += 1
        // Nobody else fits, or healing would be wasted.
        let isPointless = move.summons != nil && foes.count >= Limit.foes || move.healing > 0 && self[id].health > self[id].stats.health * 0.8
        if isPointless {
            move = moves.first { $0.isAttack } ?? move
        }
        let pause = Double.random(in: 0.3...0.95, using: &dice), beat = Double.random(in: 0.42...0.6, using: &dice)
        perform(move, by: id, on: Self.heroID, pause: pause, beat: beat)
    }

    /// `target` only matters for actions that reach one.
    mutating func perform(_ action: Action, by id: Fighter.ID, on target: Fighter.ID, pause: Double = 0.32, beat: Double = 0.3) {
        let others = id == Self.heroID ? foes.map(\.id) : [Self.heroID]
        let targets: [[Fighter.ID]] = (0..<action.hits).map { _ in
            switch action.reach {
            case .one: return [target]
            case .everyone: return others
            case .me: return [id]
            case .anyone: return [others.randomElement(using: &dice) ?? target]
            }
        }
        if let cue = action.openingCue { cues.append(cue) }
        // Eight hits in a row have to be quick.
        change(to: .acting(Performance(actor: id, action: action, targets: targets, pause: pause, beat: action.hits > 4 && id == Self.heroID ? 0.2 : beat, now: clock)))
    }

    private mutating func act(_ performance: Performance) {
        var performance = performance
        while let next = performance.next, clock >= next.time {
            performance.landed += 1
            phase = .acting(performance)
            land(next, of: performance)
            // The hit may have ended the fight.
            guard case .acting = phase else { return }
        }
        guard clock >= performance.endsAt else { return }
        if self[performance.actor].has(.charged), performance.action.isAttack { self[performance.actor].cure(.charged) }
        if performance.action.isLastAct { fall(performance.actor) }
        if foes.isEmpty { return change(to: .won) }
        endTurn(of: performance.actor, keeping: performance.action.reach == .me ? performance.action.lasting?.ailment : nil)
    }

    /// The button that makes your hits harder and blocks theirs.
    mutating func pressInTime() {
        guard case .acting(var performance) = phase, performance.action.isAttack || performance.action.healing > 0 else { return }
        let wasSpoiled = performance.next?.isSpoiled ?? false
        _ = performance.press(at: clock, window: difficulty.timingWindow)
        phase = .acting(performance)
        if !wasSpoiled, performance.next?.isSpoiled == true { show(.number("too soon", .quiet), at: hero.home) }
    }
}

/// What the hero carries from one fight to the next.
struct Vitals: Equatable, Sendable {
    var health: Double
    var mana: Double
    var energy: Double

    static func full(for stats: Stats) -> Vitals { Vitals(health: stats.health, mana: stats.mana, energy: 40) }
}
