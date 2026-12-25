import XCTest
@testable import BlobhausCore

final class AdventureTests: XCTestCase {
    private let frame = 1.0 / 60

    /// How often each class faints before it wins, with a player who needs this long to notice danger.
    private func faints(reaction: Double, on difficulty: Difficulty = .hard) -> [Int] {
        HeroClass.allCases.map { heroClass in
            var story = Playthrough(as: heroClass, on: difficulty, reaction: reaction, seed: 2)
            story.run(minutes: 45)
            XCTAssertTrue(story.isWon, "\(heroClass.name) got stuck at \(story.adventure.journey.stop)")
            return story.totalFaints
        }
    }

    private func hold(_ keys: Controls.Key...) -> Controls {
        var controls = Controls()
        keys.forEach { controls.press($0) }
        return controls
    }

    // MARK: Balance

    func testAnAttentivePlayerCanFinishTheStoryOnHardWithEveryClass() {
        for count in faints(reaction: 0.2) { XCTAssertLessThan(count, 5) }
    }

    func testASleepyPlayerFaintsOnHardButStillGetsThere() {
        XCTAssertGreaterThan(faints(reaction: 0.5).reduce(0, +), 2)
        XCTAssertLessThan(faints(reaction: 0.5, on: .easy).reduce(0, +), 3)
    }

    func testNothingEverGrowsPastItsLimit() {
        var story = Playthrough(as: .knight)
        story.run(minutes: 20) { adventure in
            guard let quest = adventure.quest else { return }
            XCTAssertLessThanOrEqual(quest.foes.count, Quest.Limit.foes)
            XCTAssertLessThanOrEqual(quest.effects.count, Quest.Limit.effects)
        }
    }

    // MARK: Classes

    /// A hero of the highest level, with one enemy in front of it.
    private func duel(_ heroClass: HeroClass, against id: Enemy.ID = .spaghettiCode, at distance: Double = 20) -> Quest {
        var quest = Quest(gear: Gear(heroClass: heroClass, level: 20, weapon: 1, armor: 1), difficulty: .easy, seed: 3)
        quest.covers = []
        quest.foes = []
        quest.summon(id, at: quest.hero.position.moved(.right, by: distance))
        while !quest.foes[0].hasArrived(at: quest.clock) { quest.advance(by: frame, controls: Controls()) }
        return quest
    }

    func testEachClassHasItsOwnFourPowers() {
        let powers = HeroClass.allCases.flatMap { heroClass in Power.Slot.allCases.map(heroClass.power) }
        XCTAssertEqual(powers.count, 12)
        XCTAssertEqual(Set(powers), Set(Power.allCases))
    }

    func testEveryPowerThatHurtsHurts() {
        for heroClass in HeroClass.allCases {
            for (slot, key) in [(Power.Slot.strike, Controls.Key.strike), (.first, .first), (.second, .second), (.finale, .finale)] {
                let power = heroClass.power(in: slot)
                guard ![.guardUp, .vanish, .warCry].contains(power) else { continue }
                var quest = duel(heroClass, at: slot == .strike ? 12 : 20)
                let before = quest.foes[0].health
                for _ in 0..<150 { quest.advance(by: frame, controls: hold(key)) }
                XCTAssertTrue(!quest.haul.defeated.isEmpty || quest.foes[0].health < before, power.name)
            }
        }
    }

    func testARaisedShieldTurnsHitsAway() {
        var quest = duel(.knight, at: 40)
        quest.advance(by: 0.1, controls: hold(.first))
        for _ in 0..<10 { quest.advance(by: frame, controls: Controls()) }
        XCTAssertTrue(quest.hero.isGuarding(at: quest.clock))
        XCTAssertEqual(quest.hurtHero(30, from: quest.hero.position.moved(quest.hero.aim, by: 10)), .bounced)
        XCTAssertEqual(quest.hero.health, quest.hero.gear.health)
    }

    func testNobodySeesARogueWhoVanished() {
        var quest = duel(.rogue, at: 40)
        for _ in 0..<20 { quest.advance(by: frame, controls: hold(.second)) }
        XCTAssertTrue(quest.hero.isHidden(at: quest.clock))
        XCTAssertGreaterThan(quest.hero.takeAdvantage(now: quest.clock), 2)
        XCTAssertFalse(quest.hero.isHidden(at: quest.clock), "The first hit gives it away")
    }

    func testPowersComeWithLevels() {
        let young = Gear(heroClass: .mage, level: 1, weapon: 1, armor: 1), grown = Gear(heroClass: .mage, level: 6, weapon: 1, armor: 1)
        XCTAssertFalse(young.has(.finale))
        XCTAssertTrue(Power.Slot.allCases.allSatisfy(grown.has))
        XCTAssertGreaterThan(grown.finaleDamage, young.finaleDamage)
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
        for stops in [0, 6, 9, 13] {
            var adventure = Adventure(journey: Journey(heroClass: .mage, level: 20, stops: stops))
            var player = AdventurePilot(heroClass: .mage)
            for tick in 0..<2400 {
                adventure.advance(by: frame, controls: player.controls(for: adventure))
                guard tick % 240 == 0 else { continue }
                let painted = adventure.painted()
                XCTAssertLessThan(painted.letters.count, 1500)
                for secret in secrets { XCTAssertFalse(painted.words.lowercased().contains(secret), secret) }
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
