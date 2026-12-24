import XCTest
@testable import BlobhausCore

final class QuestTests: XCTestCase {
    private let frame = 1.0 / 30

    private func fullGear(level: Int) -> Gear {
        Gear(levels: Dictionary(uniqueKeysWithValues: Upgrade.allCases.map { ($0, level) }))
    }

    /// Plays by itself until it faints, gets through all four places, or runs out of time.
    private func play(gear: Gear, on difficulty: Difficulty = .hard, seed: UInt64, minutes: Double = 8, watch: (Quest) -> Void = { _ in }) -> Quest {
        var quest = Quest(gear: gear, difficulty: difficulty, seed: seed)
        let player = AutoPilot()
        var time = 0.0
        while !quest.isOver, quest.round == 1, time < minutes * 60 {
            quest.advance(by: frame, controls: player.controls(for: quest))
            watch(quest)
            time += frame
        }
        return quest
    }

    func testAStrongHeroCanFinishAllFourPlaces() {
        let quest = play(gear: fullGear(level: 5), on: .easy, seed: 2)
        XCTAssertEqual(quest.round, 2)
        for enemy in Enemy.all { XCTAssertNotNil(quest.haul.defeated[enemy.id], "\(enemy.name) never showed up") }
    }

    func testANewHeroCanBeatTheFirstBossOnEasy() {
        let quests = (1...5).map { play(gear: Gear(), on: .easy, seed: $0) }
        let winners = quests.filter { $0.haul.defeated[.scopeCreep] != nil }
        XCTAssertGreaterThanOrEqual(winners.count, 4)
    }

    func testNothingEverGrowsPastItsLimit() {
        _ = play(gear: fullGear(level: 5), seed: 5) { quest in
            XCTAssertLessThanOrEqual(quest.foes.count, Quest.Limit.foes)
            XCTAssertLessThanOrEqual(quest.shots.count, Quest.Limit.shots)
            XCTAssertLessThanOrEqual(quest.drops.count, Quest.Limit.drops)
            XCTAssertLessThanOrEqual(quest.effects.count, Quest.Limit.effects)
        }
    }

    func testFaintingCostsHalfOfTheGold() {
        var quest = Quest()
        quest.haul.gold = 101
        XCTAssertEqual(quest.finalHaul.gold, 101)
        quest.hurtHero(1000)
        XCTAssertTrue(quest.hasFainted)
        XCTAssertEqual(quest.finalHaul.gold, 50)
    }

    func testTheGameIsTheSameAtAnyFrameRate() {
        var smooth = Quest(seed: 9), choppy = Quest(seed: 9)
        var controls = Controls()
        controls.press(.right)
        for _ in 0..<240 { smooth.advance(by: 1.0 / 60, controls: controls) }
        for _ in 0..<60 { choppy.advance(by: 4.0 / 60, controls: controls) }
        XCTAssertEqual(smooth.hero.position.x, choppy.hero.position.x, accuracy: 1)
        XCTAssertEqual(smooth.clock, choppy.clock, accuracy: 0.05)
    }

    func testALongPauseIsNotCaughtUpOn() {
        var quest = Quest()
        quest.advance(by: 3600, controls: Controls())
        XCTAssertLessThan(quest.clock, 0.2)
    }

    func testAFlakyTestOnlyTakesDamageWhileItFails() {
        let foe = Foe(id: 1, enemy: .named(.flakyTest), position: Position(x: 50, y: 30), strength: 1, now: 0)
        let moments = stride(from: 2.0, to: 6, by: 0.1).map(foe.canBeHurt(at:))
        XCTAssertTrue(moments.contains(true))
        XCTAssertTrue(moments.contains(false))
    }

    func testEveryEnemyHasAPictureThatFits() {
        for enemy in Enemy.all {
            let portrait = enemy.portrait()
            XCTAssertGreaterThan(portrait.marks.count, 10, enemy.name)
            for mark in portrait.marks {
                guard case .shapes(let outlines, _) = mark else { continue }
                for point in outlines.flatMap(\.points) {
                    XCTAssertTrue((0...portrait.columns).contains(point.x) && (0...portrait.rows).contains(point.y), "\(enemy.name) sticks out at \(point)")
                }
            }
        }
    }

    func testAFrameIsQuickToPaint() {
        var quest = Quest(gear: fullGear(level: 5), seed: 4)
        let player = AutoPilot()
        for _ in 0..<600 { quest.advance(by: frame, controls: player.controls(for: quest)) }
        XCTAssertLessThan(quest.painted().front.letterCount, 1500)
        XCTAssertLessThan(quest.painted().front.marks.count, 1500)
        measure { _ = quest.painted() }
    }

    // MARK: Moving

    private func hold(_ keys: Controls.Key...) -> Controls {
        var controls = Controls()
        keys.forEach { controls.press($0) }
        return controls
    }

    /// An empty field to try things in.
    private func field(covers: [Cover] = []) -> Quest {
        var quest = Quest(seed: 3)
        quest.covers = covers
        quest.foes = []
        quest.summon(.bug, at: Position(x: 140, y: 16))
        return quest
    }

    func testTheHeroSpeedsUpAndSlidesToAStop() {
        var quest = field()
        let start = quest.hero.position.x
        quest.advance(by: 0.05, controls: hold(.right))
        let slow = quest.hero.velocity.speed
        for _ in 0..<10 { quest.advance(by: 0.05, controls: hold(.right)) }
        XCTAssertGreaterThan(quest.hero.velocity.speed, slow * 1.5)
        let released = quest.hero.position.x
        XCTAssertGreaterThan(released, start)
        quest.advance(by: 0.05, controls: Controls())
        XCTAssertGreaterThan(quest.hero.position.x, released)
        for _ in 0..<20 { quest.advance(by: 0.05, controls: Controls()) }
        XCTAssertEqual(quest.hero.velocity.speed, 0, accuracy: 0.1)
    }

    func testThePointerAimsWhereItIsOnScreen() {
        var quest = field()
        var controls = Controls()
        controls.point(atColumn: 75, row: 1)
        quest.advance(by: 0.05, controls: controls)
        let offset = quest.camera.offset(at: 0)
        XCTAssertEqual(quest.crosshair.x * Camera.zoom + offset.x, 75, accuracy: 0.5)
        XCTAssertLessThan(quest.hero.aim.y, -0.5)
    }

    func testCalmColorsKeepTheirBrightness() {
        let red = Ink(0xFF3B3B)
        XCTAssertEqual(red.calmed(to: 1), red)
        let gray = red.calmed(to: 0)
        XCTAssertEqual(gray.red, gray.green)
        XCTAssertEqual(gray.red, gray.blue)
        XCTAssertGreaterThan(Calm.alarms, Calm.things)
        XCTAssertGreaterThan(Calm.outlines, Calm.bodies)
        XCTAssertGreaterThan(Calm.things, Calm.places)
    }

    func testTheScreenNeverExplainsTheJoke() {
        let secrets = Enemy.all.map(\.name) + Place.allCases.map(\.name) + ["hacker"]
        _ = play(gear: fullGear(level: 5), on: .easy, seed: 2, minutes: 2) { quest in
            guard quest.clock - quest.stageBeganAt < 0.1 else { return }
            let painted = quest.painted(), words = (painted.backdrop.words + painted.front.words).lowercased()
            for secret in secrets { XCTAssertFalse(words.contains(secret.lowercased().filter { $0 != " " }), secret) }
        }
    }

    // MARK: Hard mode

    /// The computer player reacts quickly but plans badly. If it can win now and then, a person can.
    func testHardModeIsHardButCanBeBeaten() {
        let onHard = [10, 11, 18, 19].map { play(gear: fullGear(level: 5), seed: $0) }
        let wins = onHard.filter { $0.round == 2 }.count
        XCTAssertGreaterThan(wins, 0, "Nobody ever wins")
        XCTAssertLessThan(wins, onHard.count, "Too easy")
        for quest in (1...4).map({ play(gear: Gear(), seed: $0) }) { XCTAssertNotEqual(quest.round, 2, "Not without better gear") }
    }

    /// One enemy that has arrived, and nothing else.
    private func duel(with id: Enemy.ID, on difficulty: Difficulty, at distance: Double = 60) -> Quest {
        var quest = Quest(difficulty: difficulty, seed: 3)
        quest.covers = []
        quest.foes = []
        quest.summon(id, at: quest.hero.position.moved(.right, by: distance))
        while !quest.foes[0].hasArrived(at: quest.clock) { quest.advance(by: frame, controls: Controls()) }
        return quest
    }

    func testAShieldTakesTheDamageAndBreakingItStuns() {
        var quest = duel(with: .scriptKiddie, on: .hard)
        let foe = quest.foes[0]
        quest.hurt(0, foe.shield.full / 2, push: 0)
        XCTAssertTrue(quest.foes[0].shield.isUp)
        quest.hurt(0, foe.shield.full, push: 0)
        XCTAssertFalse(quest.foes[0].shield.isUp)
        XCTAssertEqual(quest.foes[0].health, foe.health, "Nothing gets through a shield")
        XCTAssertTrue(quest.foes[0].shield.isOwnerStunned(at: quest.clock))
        quest.hurt(0, 5, push: 0)
        XCTAssertEqual(quest.foes[0].health, foe.health - 5)
    }

    func testAShieldComesBackWhenLeftAlone() {
        var shield = Shield(40)
        XCTAssertTrue(shield.hurt(40, now: 0))
        shield.recover(by: 1, now: 3)
        XCTAssertFalse(shield.isUp)
        for second in 7...10 { shield.recover(by: 1, now: Double(second)) }
        XCTAssertEqual(shield.left, 40)
    }

    func testOnlySomeEnemiesHaveShieldsAndNoneOnEasy() {
        let shielded = Enemy.all.filter { $0.shield > 0 }
        XCTAssertLessThan(shielded.count, Enemy.all.count * 2 / 3)
        for enemy in shielded {
            XCTAssertTrue(duel(with: enemy.id, on: .hard).foes[0].shield.isUp, enemy.name)
            XCTAssertFalse(duel(with: enemy.id, on: .easy).foes[0].shield.isUp, enemy.name)
        }
    }

    func testABossShowsWhereItWillChargeInTimeToStepAside() {
        for stepsAside in [false, true] {
            var quest = duel(with: .scopeCreep, on: .hard, at: 40)
            quest.foes[0].nextRushAt = quest.clock
            while quest.foes[0].rush?.isLocked(at: quest.clock) != true { quest.advance(by: 1.0 / 60, controls: Controls()) }
            let walk = stepsAside ? hold(.up) : Controls()
            while quest.foes[0].rush != nil { quest.advance(by: 1.0 / 60, controls: walk) }
            XCTAssertEqual(quest.hero.health == 100, stepsAside, "Walking is enough, even without a dash")
        }
    }

    func testABossRalliesOnceAtHalfHealth() {
        var quest = duel(with: .monolith, on: .hard)
        quest.hurt(0, 1000, push: 0)
        quest.hurt(0, quest.foes[0].maxHealth * 0.6, push: 0)
        XCTAssertTrue(quest.foes[0].shield.isUp)
        quest.hurt(0, 1000, push: 0)
        quest.hurt(0, 1, push: 0)
        XCTAssertFalse(quest.foes[0].shield.isUp)
    }

    // MARK: Gunfights

    func testTheRevolverClicksAndThenHitsAtOnce() {
        var quest = field()
        quest.foes = []
        quest.summon(.zombieProcess, at: Position(x: 90, y: 28))
        for _ in 0..<10 { quest.advance(by: 0.1, controls: Controls()) }
        let health = quest.foes[0].health

        quest.advance(by: 0.1, controls: hold(.shoot))
        XCTAssertEqual(quest.hero.act?.hasClicked, false)
        quest.advance(by: 0.1, controls: Controls())
        XCTAssertEqual(quest.hero.act?.hasClicked, true)
        XCTAssertEqual(quest.foes[0].health, health, "Only a click so far")
        XCTAssertEqual(quest.hero.rounds, 6)

        while quest.hero.rounds == 6 { quest.advance(by: 1.0 / 60, controls: Controls()) }
        XCTAssertLessThan(quest.foes[0].health, health, "The bang and the hit are one moment")
        XCTAssertTrue(quest.shots.isEmpty, "Nothing flies through the air")
        XCTAssertLessThan(quest.hero.velocity.x, 0, "The kick pushes back")
    }

    func testAnEmptyRevolverReloads() {
        var quest = field()
        var fewest = 6
        for _ in 0..<60 {
            quest.advance(by: 0.1, controls: hold(.shoot))
            fewest = min(fewest, quest.hero.rounds)
        }
        XCTAssertEqual(fewest, 0)
        XCTAssertGreaterThan(quest.hero.rounds, 0)
    }

    func testCoverStopsBulletsUnlessYouLeanOut() {
        let boulder = Cover(id: 0, kind: .boulder, position: Position(x: 60, y: 28))
        func gunshot(isLeaningOut: Bool) -> Quest.GunshotEnd {
            var quest = field(covers: [boulder])
            quest.hero.position = Position(x: 46, y: 28)
            if isLeaningOut { quest.hero.start(.shoot, now: quest.clock) }
            return quest.gunshot(from: Position(x: 72, y: 28), Heading(-1, 0), at: .hero, ignoring: nil)
        }
        guard case .cover = gunshot(isLeaningOut: false) else { return XCTFail("The boulder should stop it") }
        guard case .hero = gunshot(isLeaningOut: true) else { return XCTFail("Whoever leans out can be hit") }
    }

    func testNobodyWalksThroughCover() {
        let crate = Cover(id: 0, kind: .crate, position: Position(x: 60, y: 28))
        var quest = field(covers: [crate])
        for _ in 0..<80 {
            quest.advance(by: 0.05, controls: hold(.right))
            XCTAssertGreaterThan(quest.hero.position.distance(to: crate.position), crate.radius)
        }
    }

    func testHackersRunToCoverThenLeanOutAndShoot() {
        var quest = field(covers: Place.backlogFields.covers)
        quest.foes = []
        quest.summon(.scriptKiddie, at: Position(x: 120, y: 24))
        var seen: Set<String> = []
        for _ in 0..<(12 * 30) {
            quest.advance(by: frame, controls: Controls())
            guard let foe = quest.foes.first, let gunfight = foe.gunfight else { continue }
            switch gunfight.phase {
            case .running: seen.insert("runs")
            case .hiding: seen.insert("hides")
            case .aiming: seen.insert("aims")
            case .shooting: seen.insert("shoots")
            }
        }
        XCTAssertEqual(seen, ["runs", "hides", "aims", "shoots"])
        XCTAssertLessThan(quest.hero.health, 100, "Standing in the open is a bad idea")
    }

    func testFoesFindTheirWayAroundEveryCover() {
        for place in Place.allCases {
            for cover in place.covers {
                for angle in stride(from: 0.0, to: 6.2, by: 0.7) {
                    var quest = field(covers: place.covers)
                    quest.foes = []
                    let side = Heading(angle: angle)
                    quest.hero.position = quest.pushedOutOfCover(cover.position.moved(side, by: 20), radius: Hero.radius)
                    quest.summon(.zombieProcess, at: cover.position.moved(side.reversed, by: 20))
                    for _ in 0..<(12 * 30) where quest.hero.health == 100 { quest.advance(by: frame, controls: Controls()) }
                    XCTAssertLessThan(quest.hero.health, 100, "\(place) \(cover.id) \(angle)")
                }
            }
        }
    }

    func testEveryPlaceHasRoomBetweenItsCover() {
        for place in Place.allCases {
            for one in place.covers {
                for side in [Heading(0, 1), Heading(0, -1)] {
                    let gap = one.position.moved(side, by: one.radius + Hero.radius)
                    XCTAssertEqual(Quest.arena.keepInside(gap), gap, "\(place) \(one.id)")
                }
                for other in place.covers where other.id > one.id {
                    let gap = one.position.distance(to: other.position) - one.radius - other.radius
                    XCTAssertGreaterThan(gap, 2 * Hero.radius, "\(place) \(one.id) \(other.id)")
                }
            }
        }
    }
}
