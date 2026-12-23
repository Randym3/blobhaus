import XCTest
@testable import BlobhausCore

final class QuestTests: XCTestCase {
    private let frame = 1.0 / 30

    private func fullGear(level: Int) -> Gear {
        Gear(levels: Dictionary(uniqueKeysWithValues: Upgrade.allCases.map { ($0, level) }))
    }

    /// Plays by itself until it faints, gets through all four places, or runs out of time.
    private func play(gear: Gear, seed: UInt64, minutes: Double = 8, watch: (Quest) -> Void = { _ in }) -> Quest {
        var quest = Quest(gear: gear, seed: seed)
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
        let quest = play(gear: fullGear(level: 5), seed: 2)
        XCTAssertEqual(quest.round, 2)
        for enemy in Enemy.all { XCTAssertNotNil(quest.haul.defeated[enemy.id], "\(enemy.name) never showed up") }
    }

    func testANewHeroCanBeatTheFirstBoss() {
        let quests = (1...5).map { play(gear: Gear(), seed: $0) }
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
            let look = enemy.look
            let art = look.art.split(separator: "\n", omittingEmptySubsequences: false)
            let paint = look.paint.split(separator: "\n", omittingEmptySubsequences: false)
            XCTAssertEqual(art.count, paint.count, enemy.name)
            for (line, letters) in zip(art, paint) { XCTAssertEqual(line.count, letters.count, "\(enemy.name): \(line)") }
            XCTAssertTrue(enemy.portrait().text.allSatisfy { $0 == "\n" || ($0.isASCII && !$0.isNewline) }, enemy.name)
        }
    }

    func testAFrameIsQuickToPaint() {
        var quest = Quest(gear: fullGear(level: 5), seed: 4)
        let player = AutoPilot()
        for _ in 0..<600 { quest.advance(by: frame, controls: player.controls(for: quest)) }
        measure { _ = quest.painted() }
    }
}
