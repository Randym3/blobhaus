import XCTest
@testable import BlobhausCore

final class StoryTests: XCTestCase {
    private let frame = 1.0 / 60

    private func press(_ keys: Controls.Key...) -> Controls {
        var controls = Controls()
        keys.forEach { controls.press($0) }
        return controls
    }

    /// Lets time pass, with a key at the start.
    private func play(_ adventure: inout Adventure, _ key: Controls.Key? = nil, seconds: Double = 0.1) {
        if let key { adventure.advance(by: frame * 1.5, controls: press(key)) }
        for _ in 0..<Int(seconds * 60) { adventure.advance(by: frame, controls: Controls()) }
    }

    private func lines(of moment: Moment) -> [Cinematic.Line] {
        moment.cinematic.shots.flatMap(\.lines) + (moment.cinematic.question?.replies.values.flatMap { $0 } ?? [])
    }

    // MARK: The story

    func testTheWholeStoryIsToldOnceAndInOrder() {
        var adventure = Adventure(stories: Bookshelf(), settings: GameSettings(), gold: 0, difficulty: .hard, seed: 1)
        var player = AdventurePilot(heroClass: .knight, timing: 0.8, hesitation: 0.05)
        var told: [Moment] = [], beacons: [Beacon] = [], tracks = Set<Track>(), last: Moment?
        for _ in 0..<(60 * 3600) where !(adventure.screen == .map && adventure.journey.seen.contains(.homeAgain)) {
            adventure.advance(by: frame, controls: player.controls(for: adventure))
            let now = adventure.screen == .scene ? adventure.projector?.cinematic.moment : nil
            if let now, now != last { told.append(now) }
            last = now
            tracks.insert(adventure.track)
            if beacons.last != adventure.journey.beacon { beacons.append(adventure.journey.beacon) }
            // An agent finishes something now and then.
            if adventure.clock.truncatingRemainder(dividingBy: 120) < frame { adventure.receive(Letter(sender: "Pickle", project: "poju")) }
        }
        XCTAssertEqual(told, Moment.allCases)
        XCTAssertEqual(beacons, [.none, .farAway, .crooked])
        XCTAssertNotNil(adventure.journey.ending)
        XCTAssertEqual(adventure.journey.pages.count, Notebook.pages.count, "Every page can be found")
        XCTAssertEqual(adventure.journey.charms.count, Charm.allCases.count)
        XCTAssertEqual(tracks, Set(Track.allCases), "Every piece of music is played somewhere")
    }

    func testTheWordsFitOnTheScreenAndCanBeWritten() {
        for moment in Moment.allCases {
            XCTAssertFalse(lines(of: moment).isEmpty)
            for line in lines(of: moment) {
                XCTAssertTrue(line.text.utf8.allSatisfy { (32..<127).contains($0) }, line.text)
                XCTAssertLessThanOrEqual(line.text.wrapped(to: 76).count, 4, line.text)
            }
        }
        for page in Notebook.pages {
            XCTAssertTrue(page.utf8.allSatisfy { (32..<127).contains($0) }, page)
            XCTAssertLessThanOrEqual(page.wrapped(to: 42).count, 11, page)
        }
    }

    func testEveryPictureOfTheStoryIsQuickToPaintAndKeepsItsSecrets() {
        let secrets = (Enemy.all.map(\.name) + Place.allCases.map(\.name) + ["hacker", "alchemist"]).map { $0.lowercased().filter { $0 != " " } }
        for name in Moment.allCases.map(\.rawValue) + ["title", "stories", "settings", "notebook", "letters", "camp", "1-1", "1-2", "1-3"] {
            var adventure = Adventure(watching: name, as: .mage)!
            var player = AdventurePilot(heroClass: .mage, readingTime: 0.2)
            for tick in 0..<1500 {
                let isScene = adventure.screen == .scene
                adventure.advance(by: frame, controls: isScene ? player.controls(for: adventure) : Controls())
                guard tick % 30 == 0 else { continue }
                let front = adventure.painted().front
                XCTAssertLessThan(front.letterCount, 1500, name)
                XCTAssertLessThan(front.marks.count, 1500, name)
                let words = front.marks.map { mark -> String in
                    guard case .letters(let letters) = mark else { return "" }
                    return String(decoding: letters.map(\.code), as: UTF8.self)
                }.joined().lowercased()
                for secret in secrets { XCTAssertFalse(words.contains(secret), "\(name): \(secret)") }
            }
        }
    }

    func testSkippingASceneNeverSkipsTheQuestion() {
        var adventure = Adventure(watching: Moment.theMirror.rawValue, as: .rogue)!
        play(&adventure, seconds: 1)
        play(&adventure, .back, seconds: 1)
        XCTAssertNotNil(adventure.projector?.question)
        play(&adventure, .down)
        play(&adventure, .confirm, seconds: 0.5)
        XCTAssertEqual(adventure.projector?.answer, .doItByHand)
        play(&adventure, .back, seconds: 3)
        XCTAssertEqual(adventure.journey.ending, .doItByHand)
    }

    func testWhoeverWantsNoScenesGetsNone() {
        var settings = GameSettings()
        settings.showsScenes = false
        var adventure = Adventure(stories: Bookshelf(), settings: settings, gold: 0, difficulty: .hard, seed: 1)
        play(&adventure, .confirm, seconds: 2)
        XCTAssertEqual(adventure.screen, .choosingClass)
        play(&adventure, .confirm)
        play(&adventure, .confirm, seconds: 2)
        XCTAssertEqual(adventure.screen, .field)
        XCTAssertTrue(adventure.journey.seen.isEmpty)
    }

    // MARK: Saving

    func testThreeStoriesAreSavedApart() throws {
        var adventure = Adventure(stories: Bookshelf(journey: Journey(heroClass: .mage, level: 9, stops: 5)), settings: GameSettings(), gold: 0, difficulty: .hard, seed: 1)
        play(&adventure, .down)
        play(&adventure, .confirm)
        XCTAssertEqual(adventure.screen, .stories)
        play(&adventure, .down)
        play(&adventure, .confirm, seconds: 2)
        XCTAssertEqual(adventure.projector?.cinematic.moment, .blankSlip)
        play(&adventure, .back, seconds: 2)
        play(&adventure, .right)
        play(&adventure, .right)
        play(&adventure, .confirm, seconds: 1)

        var wallet = Wallet()
        wallet.keep(adventure.stories, gold: 3, defeated: [:])
        wallet = try JSONDecoder().decode(Wallet.self, from: JSONEncoder().encode(wallet))
        XCTAssertEqual(wallet.stories.stories[0]?.level, 9)
        XCTAssertEqual(wallet.stories.stories[1]?.heroClass, .rogue)
        XCTAssertNil(wallet.stories.stories[2])
        XCTAssertEqual(wallet.stories.openStory, 1)
    }

    func testErasingAStoryTakesTwoPresses() {
        var adventure = Adventure(stories: Bookshelf(journey: Journey(heroClass: .mage, level: 9, stops: 5)), settings: GameSettings(), gold: 0, difficulty: .hard, seed: 1)
        play(&adventure, .down)
        play(&adventure, .confirm)
        play(&adventure, .swap)
        XCTAssertNotNil(adventure.stories.journey)
        play(&adventure, .down)
        play(&adventure, .up)
        play(&adventure, .swap)
        XCTAssertNotNil(adventure.stories.journey, "Looking around takes the first press back")
        play(&adventure, .swap)
        XCTAssertNil(adventure.stories.journey)
        XCTAssertTrue(adventure.needsSaving)
    }

    func testAGameFromBeforeTheStoryGoesOn() throws {
        var wallet = Wallet()
        wallet.keep(Bookshelf(journey: Journey(heroClass: .knight, level: 12, stops: 8)), gold: 70, defeated: [:])
        var saved = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(wallet)) as? [String: Any])
        var journey = try XCTUnwrap(saved["journey"] as? [String: Any])
        for key in ["seen", "openedVaults", "pages", "charms", "sparks", "letters", "unreadLetters"] { journey[key] = nil }
        saved["journey"] = journey
        saved["shelf"] = nil
        saved["gameSettings"] = nil
        wallet = try JSONDecoder().decode(Wallet.self, from: JSONSerialization.data(withJSONObject: saved))
        XCTAssertEqual(wallet.stories.journey?.level, 12)
        XCTAssertEqual(wallet.stories.journey?.sparks, 1)
        XCTAssertEqual(wallet.settings, GameSettings())

        var adventure = Adventure(stories: wallet.stories, settings: wallet.settings, gold: wallet.gold, difficulty: .hard, seed: 1)
        play(&adventure, .confirm, seconds: 2)
        XCTAssertEqual(adventure.projector?.cinematic.moment, .blankSlip, "The beginning is new for everybody")
        play(&adventure, .back, seconds: 3)
        XCTAssertEqual(adventure.screen, .map)
        XCTAssertEqual(adventure.journey.level, 12)
    }

    func testSettingsStayWithinTheirLimitsAndAreKept() throws {
        var adventure = Adventure(watching: "settings", as: .mage)!
        for _ in 0..<20 { play(&adventure, .right, seconds: 0.03) }
        XCTAssertEqual(adventure.settings.music, GameSettings.loudest)
        play(&adventure, .down)
        for _ in 0..<20 { play(&adventure, .left, seconds: 0.03) }
        XCTAssertEqual(adventure.settings.sounds, 0)
        play(&adventure, .down)
        play(&adventure, .right)
        XCTAssertEqual(adventure.settings.pace, .quick)
        var wallet = Wallet()
        wallet.settings = adventure.settings
        XCTAssertEqual(try JSONDecoder().decode(Wallet.self, from: JSONEncoder().encode(wallet)).settings, adventure.settings)
        XCTAssertEqual(try JSONDecoder().decode(GameSettings.self, from: Data(#"{"music": 2}"#.utf8)).music, 2)
    }

    // MARK: Locks

    func testAMistakeAtALockCostsTheBonusButNeverTheChest() {
        let stage = Stage.named("1-1"), vault = stage.vault!
        var game = LockGame(vault, at: stage, difficulty: .hard, seed: 3)
        func pass(until isReady: (LockGame) -> Bool) {
            for _ in 0..<1200 where !isReady(game) { game.advance(by: frame) }
        }
        pass { $0.clock > 1 && abs($0.pinHeight - $0.notches[0]) > 0.3 }
        _ = game.hear(.confirm, sparks: 0)
        XCTAssertEqual(game.mistakes, 1)
        for pin in 0..<LockGame.Limit.pins {
            pass { $0.clock - $0.pinSetAt > 0.3 && abs($0.pinHeight - $0.notches[pin]) < 0.03 }
            _ = game.hear(.confirm, sparks: 0)
        }
        pass { $0.isEmpty }
        XCTAssertTrue(game.isEmpty)
        XCTAssertEqual(game.gold, vault.gold)
    }

    func testTheFirstEchoIsTheSignalFromTheMountain() {
        let stage = Stage.all.first { $0.vault?.lock == .echo }!
        XCTAssertEqual(LockGame(stage.vault!, at: stage, difficulty: .hard, seed: 8).pattern, [true, true, true, false])
    }

    func testASparkLockTakesExactlyOneSpark() {
        let stage = Stage.all.first { $0.vault?.lock == .spark }!
        var game = LockGame(stage.vault!, at: stage, difficulty: .hard, seed: 8)
        XCTAssertFalse(game.hear(.confirm, sparks: 0))
        XCTAssertTrue(game.hear(.confirm, sparks: 1))
        XCTAssertFalse(game.hear(.confirm, sparks: 1), "Not twice")
    }

    // MARK: The workroom

    func testOnlyRealFinishedWorkWritesALetter() {
        var crew = Crew()
        func event(_ session: String, _ happening: Happening) -> AgentEvent { AgentEvent(agent: AgentID(provider: .claude, session: session), project: "poju", happening: happening) }
        for session in ["a", "demo-1"] { for happening in [Happening.arrived, .gotNewTask] { crew.hear(event(session, happening), at: 0, on: Date()) } }
        XCTAssertNil(crew.letter(about: event("a", .gotNewTask)))
        XCTAssertNil(crew.letter(about: event("demo-1", .finishedTurn)))
        XCTAssertNil(crew.letter(about: event("stranger", .finishedTurn)))
        XCTAssertNotNil(crew.letter(about: event("a", .finishedTurn)))
        crew.hear(event("a", .finishedTurn), at: 1, on: Date())
        XCTAssertNil(crew.letter(about: event("a", .finishedTurn)), "Said twice")
    }

    func testLettersBringSparksUpToALimit() {
        var adventure = Adventure(watching: "camp", as: .knight)!
        for index in 0..<20 { adventure.receive(Letter(sender: "Näcko \(index)", project: "p")) }
        XCTAssertEqual(adventure.journey.sparks, Journey.mostSparks)
        XCTAssertEqual(adventure.journey.letters.count, Letter.most)
        XCTAssertTrue(adventure.journey.letters.allSatisfy { $0.text.utf8.allSatisfy { (32..<127).contains($0) } })
    }

    // MARK: Sounds

    func testEverySoundAndPieceOfMusicHasAFile() throws {
        let resources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Resources")
        for cue in Cue.allCases { XCTAssertTrue(FileManager.default.fileExists(atPath: resources.appendingPathComponent("Sounds/\(cue.rawValue).wav").path), cue.rawValue) }
        let rounds = try JSONDecoder().decode([String: Double].self, from: Data(contentsOf: resources.appendingPathComponent("Music/rounds.json")))
        for track in Track.allCases {
            XCTAssertTrue(FileManager.default.fileExists(atPath: resources.appendingPathComponent("Music/\(track.rawValue).m4a").path), track.rawValue)
            XCTAssertGreaterThan(try XCTUnwrap(rounds[track.rawValue]), 30)
        }
    }

    // MARK: Touch screens

    func testEveryScreenOffersAWayOnOrOut() {
        for name in Moment.allCases.map(\.rawValue) + ["title", "stories", "settings", "notebook", "letters", "camp"] {
            let choices = Adventure(watching: name, as: .knight)!.choices
            XCTAssertNotNil(choices.go ?? choices.back, name)
        }
        for stage in Stage.all where stage.vault != nil { XCTAssertEqual(Adventure(watching: stage.id, as: .knight)!.choices.back, "Leave") }
    }

    func testAFingerOnAPortraitMovesTheCursorThere() {
        var adventure = Adventure(), controls = Controls()
        controls.point(atColumn: 117, row: 15)
        adventure.advance(by: 0.1, controls: controls)
        XCTAssertEqual(adventure.choices.cursor, 2)
        XCTAssertNil(adventure.journey.heroClass)
    }
}
