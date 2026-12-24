import XCTest
@testable import BlobhausCore

final class BattleTests: XCTestCase {
    private let frame = 1.0 / 60

    private func battle(_ heroClass: HeroClass = .knight, level: Int = 5, against foes: [Enemy.ID], foeLevel: Int = 5, seed: UInt64 = 1) -> Battle {
        let journey = Journey(heroClass: heroClass, level: level, stops: 0)
        return Battle(against: foes, level: foeLevel, in: .backlogFields, journey: journey, vitals: .full(for: journey.stats), difficulty: .hard, seed: seed)
    }

    private func waitForTurn(_ battle: inout Battle) {
        for _ in 0..<6000 {
            if case .choosing = battle.phase { return }
            battle.advance(by: frame)
        }
        XCTFail("The hero never got a turn")
    }

    /// Lets one bite land and returns the damage. `press` says how long before the hit the button goes down.
    private func bite(seed: UInt64, press: [Double]) -> Double {
        var battle = battle(against: [.bug], seed: seed)
        let foe = battle.foes[0].id
        battle.perform(Action(name: "Bite", style: .slash), by: foe, on: Battle.heroID, pause: 0.6)
        var waiting = press.sorted(by: >)
        let before = battle.hero.health
        while case .acting(let performance) = battle.phase {
            if let until = performance.untilNext(at: battle.clock), let next = waiting.first, until <= next {
                battle.pressInTime()
                waiting.removeFirst()
            }
            battle.advance(by: frame)
        }
        return before - battle.hero.health
    }

    // MARK: Blocking

    func testABlockInTimeStopsHalfOrEverything() {
        let full = bite(seed: 1, press: [])
        let blocked = (1...40).map { bite(seed: $0, press: [0.1]) }
        XCTAssertGreaterThan(full, 1)
        let stopped = blocked.filter { $0 == 0 }.count
        XCTAssertGreaterThan(stopped, 8)
        XCTAssertLessThan(stopped, 32)
        for damage in blocked where damage > 0 { XCTAssertEqual(damage, full / 2, accuracy: full * 0.15) }
    }

    func testPressingTooSoonDoesNothingAndCantBeTakenBack() {
        for seed in 1...10 {
            let damage = bite(seed: UInt64(seed), press: [0.6, 0.45, 0.3, 0.2, 0.1])
            XCTAssertGreaterThan(damage, bite(seed: UInt64(seed), press: []) * 0.8)
        }
    }

    func testTheHintShowsOnceJustBeforeAHitAndPressingThenCounts() {
        for difficulty in Difficulty.allCases {
            let window = difficulty.timingWindow
            let action = Action(name: "Bites", style: .slash, hits: 2)
            var performance = Performance(actor: 1, action: action, targets: [[0], [0]], pause: 0.6, beat: 0.42, now: 0)
            for hit in performance.strikes.indices {
                performance.landed = hit
                let time = performance.strikes[hit].time, start = hit == 0 ? 0 : performance.strikes[hit - 1].time
                let hints = stride(from: start, to: time, by: frame).filter { performance.isHinting(at: $0, window: window) }
                XCTAssertEqual(hints.last! - hints[0], Performance.hintTime, accuracy: 2 * frame)
                XCTAssertLessThan(time - hints[0], 0.5)
                var pressed = performance
                XCTAssertTrue(pressed.press(at: hints[0], window: window))
                XCTAssertFalse(pressed.isHinting(at: hints[1], window: window))
            }
        }
    }

    func testInAQuickRowOfHitsAPressRightAfterTheLastOneIsTooSoon() {
        let action = Action(name: "Cuts", style: .slash, hits: 2)
        var performance = Performance(actor: 0, action: action, targets: [[1], [1]], pause: 0.3, beat: 0.3, now: 0)
        performance.landed = 1
        XCTAssertFalse(performance.press(at: performance.strikes[0].time + 0.02, window: 0.34))
    }

    func testATimedAttackHitsHarder() {
        func strike(isTimed: Bool) -> Double {
            var battle = battle(against: [.scopeCreep])
            let foe = battle.foes[0]
            battle.perform(battle.heroClass.attack, by: Battle.heroID, on: foe.id)
            while case .acting(let performance) = battle.phase {
                if isTimed, let until = performance.untilNext(at: battle.clock), until < 0.1 { battle.pressInTime() }
                battle.advance(by: frame)
            }
            return foe.health - battle[foe.id].health
        }
        XCTAssertGreaterThan(strike(isTimed: true), strike(isTimed: false) * 1.2)
    }

    // MARK: Turns

    func testTimeStandsStillWhileYouChoose() {
        var battle = battle(against: [.bug, .typo])
        waitForTurn(&battle)
        let health = battle.hero.health
        for _ in 0..<1200 { battle.advance(by: frame) }
        XCTAssertEqual(battle.hero.health, health)
    }

    func testDefendingHalvesAHitUntilTheNextTurn() {
        var battle = battle(against: [.bug])
        waitForTurn(&battle)
        let energy = battle.hero.energy
        battle.carryOut(.guardUp, on: Battle.heroID)
        XCTAssertTrue(battle.hero.isGuarding)
        XCTAssertGreaterThan(battle.hero.energy, energy)
        waitForTurn(&battle)
        XCTAssertFalse(battle.hero.isGuarding)
    }

    func testSkillsCostEnergyOrManaAndNeedEnoughOfIt() {
        var battle = battle(.mage, against: [.bug])
        waitForTurn(&battle)
        let fireball = HeroClass.mage.skills[0], mana = battle.hero.mana
        battle.carryOut(.skill(fireball), on: battle.foes[0].id)
        XCTAssertEqual(battle.hero.mana, mana - fireball.mana)
        battle.hero.mana = 0
        XCTAssertFalse(battle.canPay(for: fireball))
    }

    func testRunningWorksSometimesButNeverFromABoss() {
        var escapes = 0
        for seed in 1...30 {
            var battle = battle(against: [.bug], seed: UInt64(seed))
            waitForTurn(&battle)
            battle.carryOut(.run, on: Battle.heroID)
            for _ in 0..<70 { battle.advance(by: frame) }
            if case .fled = battle.phase { escapes += 1 }
        }
        XCTAssertGreaterThan(escapes, 5)
        XCTAssertLessThan(escapes, 30)

        var boss = battle(against: [.scopeCreep])
        waitForTurn(&boss)
        XCTAssertEqual(boss.menus[0].rows.last?.isReady, false)
    }

    func testASpareHeartGetsYouUpOnce() {
        var battle = battle(against: [.bug])
        battle.bag[.spareHeart] = 1
        battle.hurt(Battle.heroID, by: 9999, tint: .pain)
        XCTAssertTrue(battle.hero.isStanding)
        battle.hurt(Battle.heroID, by: 9999, tint: .pain)
        XCTAssertFalse(battle.hero.isStanding)
        guard case .lost = battle.phase else { return XCTFail("Still going") }
    }

    func testEveryEnemyAndEverySkillCanFinishItsTurn() {
        for enemy in Enemy.all {
            for move in enemy.book.moves {
                var battle = battle(level: 20, against: [enemy.id])
                battle.perform(move, by: battle.foes[0].id, on: Battle.heroID, pause: 0.4)
                for _ in 0..<360 { battle.advance(by: frame) }
                if case .acting(let performance) = battle.phase, performance.startedAt == 0 { XCTFail("\(enemy.name): \(move.name) never ends") }
            }
        }
        for heroClass in HeroClass.allCases {
            for skill in heroClass.skills {
                var battle = battle(heroClass, level: 20, against: [.monolith], foeLevel: 20)
                let foe = battle.foes[0]
                battle.perform(skill.action, by: Battle.heroID, on: foe.id)
                while case .acting = battle.phase { battle.advance(by: frame) }
                XCTAssertEqual(battle[foe.id].health < foe.health, skill.action.isAttack, skill.name)
            }
        }
    }

    // MARK: Growing

    func testEveryClassLearnsEightSkillsUpToLevelTwenty() {
        for heroClass in HeroClass.allCases {
            let levels = heroClass.skills.map(\.level)
            XCTAssertEqual(levels, levels.sorted())
            XCTAssertEqual(levels.first, 1)
            XCTAssertEqual(levels.last, Level.top)
            XCTAssertEqual(levels.count, 8)
            XCTAssertGreaterThan(heroClass.stats(at: 20).health, heroClass.stats(at: 1).health * 3)
        }
        XCTAssertEqual(Level.reached(with: 0), 1)
        XCTAssertEqual(Level.reached(with: .max), 20)
        XCTAssertEqual(Level.progress(with: .max), 1)
    }
}
