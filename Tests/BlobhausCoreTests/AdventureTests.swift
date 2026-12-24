import XCTest
@testable import BlobhausCore

final class AdventureTests: XCTestCase {
    private let frame = 1.0 / 60

    /// Plays by itself until both worlds are done or time is up.
    private func play(_ heroClass: HeroClass, timing: Double, on difficulty: Difficulty = .hard, minutes: Double = 90, seed: UInt64 = 1, watch: (Adventure) -> Void = { _ in }) -> (adventure: Adventure, losses: Int) {
        var adventure = Adventure(difficulty: difficulty, seed: seed)
        var player = AdventurePilot(heroClass: heroClass, timing: timing, hesitation: 0.05)
        var losses = 0, hasLost = false
        for _ in 0..<Int(minutes * 3600) where !adventure.journey.hasWon {
            adventure.advance(by: frame, controls: player.controls(for: adventure))
            watch(adventure)
            if case .lost? = adventure.battle?.phase {
                if !hasLost { losses += 1 }
                hasLost = true
            } else {
                hasLost = false
            }
        }
        return (adventure, losses)
    }

    private func hold(_ keys: Controls.Key...) -> Controls {
        var controls = Controls()
        keys.forEach { controls.press($0) }
        return controls
    }

    // MARK: Balance

    func testEveryClassCanWinOnHardWithGoodTiming() {
        for heroClass in HeroClass.allCases {
            let (adventure, _) = play(heroClass, timing: 0.75, minutes: 45)
            XCTAssertTrue(adventure.journey.hasWon, heroClass.name)
            XCTAssertGreaterThanOrEqual(adventure.journey.level, 15)
            XCTAssertLessThan(adventure.journey.level, 20, "Something should be left to learn")
        }
    }

    func testHardIsHardWithBadTimingAndEasyIsNot() {
        let hard = play(.mage, timing: 0.2, minutes: 40), easy = play(.mage, timing: 0.2, on: .easy, minutes: 90)
        XCTAssertGreaterThan(hard.losses, 3)
        XCTAssertLessThan(easy.losses, hard.losses)
        XCTAssertTrue(easy.adventure.journey.hasWon)
    }

    func testNothingEverGrowsPastItsLimit() {
        _ = play(.knight, timing: 0.6, minutes: 12) { adventure in
            guard let battle = adventure.battle else { return }
            XCTAssertLessThanOrEqual(battle.foes.count, Battle.Limit.foes)
            XCTAssertLessThanOrEqual(battle.effects.count, Battle.Limit.effects)
            XCTAssertLessThan(battle.fighters.count, 40)
        }
    }

    // MARK: Walking around

    func testAfterRunningAwayNobodyCanTouchYouForThreeSeconds() {
        var field = Field(stage: Stage.all[0], chestIsOpen: true, seed: 3)
        func walkUntilMet() -> Double {
            for _ in 0..<3600 {
                let heading = field.covers.way(to: field.groups[0].position, from: field.position, radius: Hero.radius)
                if case .met? = field.advance(by: frame, heading: heading) { return field.clock }
            }
            XCTFail("Never met anyone")
            return 0
        }
        _ = walkUntilMet()
        field.runAway()
        let ranAt = field.clock
        XCTAssertTrue(field.isSafe)
        XCTAssertGreaterThanOrEqual(walkUntilMet() - ranAt, Field.safeTimeAfterRunning - 0.01)
    }

    func testEveryStageCanBeWalkedThrough() {
        for stage in Stage.all where stage.kind != .camp {
            var field = Field(stage: stage, chestIsOpen: false, seed: 5)
            var hasFlag = false, foundChest = false
            for _ in 0..<(120 * 60) where !hasFlag {
                let goal = foundChest ? field.groups.first?.position ?? Field.flag : field.chest!.position
                switch field.advance(by: frame, heading: field.covers.way(to: goal, from: field.position, radius: Hero.radius)) {
                case .met(let id): field.beat(id)
                case .opened: foundChest = true
                case .reachedFlag: hasFlag = true
                case .touchedLock, nil: break
                }
            }
            XCTAssertTrue(hasFlag && foundChest, stage.id)
        }
    }

    // MARK: The map

    func testTheSecondWorldOpensWithTheFirstTower() {
        let second = Stage.all.first { $0.world == 2 }!
        XCTAssertFalse(Journey(heroClass: .knight, level: 5, stops: second.index - 1).isOpen(second))
        XCTAssertTrue(Journey(heroClass: .knight, level: 5, stops: second.index).isOpen(second))
        XCTAssertEqual(Set(Stage.all.map(\.world)), [1, 2])
        let met = Stage.all.flatMap { stage -> [Enemy.ID] in
            if case .fights(let groups) = stage.kind { return groups.flatMap { $0 } }
            return []
        }
        XCTAssertEqual(Set(met), Set(Enemy.ID.allCases), "Every enemy lives somewhere")
    }

    // MARK: Keys and mouse

    func testATapShorterThanAFrameStillCounts() {
        var adventure = Adventure()
        XCTAssertEqual(adventure.screen, .choosingClass)
        var controls = Controls()
        controls.press(.confirm)
        controls.release(.confirm)
        adventure.advance(by: frame * 1.5, controls: controls)
        XCTAssertEqual(adventure.screen, .map)
        XCTAssertEqual(adventure.journey.heroClass, .knight)
        XCTAssertTrue(adventure.needsSaving)
    }

    func testClickingAMenuPicksThatRow() {
        var adventure = Adventure()
        let spot = adventure.classMenu.spot(of: 2)
        var controls = Controls()
        controls.point(atColumn: spot.x + 5, row: spot.y - 6)
        controls.press(.click)
        adventure.advance(by: frame * 1.5, controls: controls)
        XCTAssertEqual(adventure.journey.heroClass, .rogue)
    }

    func testAMenuGoesAroundAndSkipsNothing() {
        var menu = Menu<Int>(rows: (0..<3).map { .init(name: "\($0)", isReady: $0 != 1, choice: $0) }, left: 0, top: 0, columnWidth: 10)
        XCTAssertNil(menu.hear(.up))
        XCTAssertEqual(menu.hear(.confirm), 2)
        _ = menu.hear(.up)
        XCTAssertNil(menu.hear(.confirm), "Not ready")
    }

    // MARK: Pictures

    func testTheScreenNeverExplainsTheJokeAndIsQuickToPaint() {
        let secrets = (Enemy.all.map(\.name) + Place.allCases.map(\.name) + ["hacker"]).map { $0.lowercased().filter { $0 != " " } }
        var ticks = 0
        for stops in [0, 6, 9, 13] {
            var adventure = Adventure(journey: Journey(heroClass: .mage, level: 20, stops: stops))
            var player = AdventurePilot(heroClass: .mage)
            for _ in 0..<2400 {
                adventure.advance(by: frame, controls: player.controls(for: adventure))
                ticks += 1
                guard ticks % 40 == 0 else { continue }
                let front = adventure.painted().front
                XCTAssertLessThan(front.letterCount, 1500)
                XCTAssertLessThan(front.marks.count, 1500)
                let words = front.marks.map { mark -> String in
                    guard case .letters(let letters) = mark else { return "" }
                    return String(decoding: letters.map(\.code), as: UTF8.self)
                }.joined().lowercased()
                for secret in secrets { XCTAssertFalse(words.contains(secret), secret) }
            }
        }
    }

    // MARK: Saving

    func testAGameSavedBeforeThereWereClassesStillOpens() throws {
        var wallet = Wallet()
        var saved = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(wallet)) as? [String: Any])
        saved["journey"] = nil
        wallet = try JSONDecoder().decode(Wallet.self, from: JSONSerialization.data(withJSONObject: saved))
        XCTAssertNil(wallet.journey)

        wallet.keep(Bookshelf(journey: Journey(heroClass: .rogue, level: 7, stops: 4)), gold: 55, defeated: [.bug: 2])
        let copy = try JSONDecoder().decode(Wallet.self, from: JSONEncoder().encode(wallet))
        XCTAssertEqual(copy, wallet)
        XCTAssertEqual(copy.journey?.level, 7)
        XCTAssertEqual(copy.gold, 55)
        XCTAssertEqual(copy.defeated[.bug], 2)
    }
}
