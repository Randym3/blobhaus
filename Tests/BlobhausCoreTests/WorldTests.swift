import XCTest
@testable import BlobhausCore

final class WorldTests: XCTestCase {
    private let mochi = AgentID(provider: .claude, session: "mochi")
    private let pickle = AgentID(provider: .codex, session: "pickle")
    private let npmTest = ToolUse(kind: .running, subject: "npm test")

    private var world = World()

    override func setUp() { world = World() }

    private func tell(_ agent: AgentID, _ happening: Happening, parent: AgentID? = nil) {
        world.hear(AgentEvent(agent: agent, parent: parent, project: "demo", happening: happening))
    }

    private func wait(_ seconds: Double) {
        for _ in 0..<Int(seconds * 15) { world.advance(by: 1.0 / 15) }
    }

    private func station(of id: AgentID) -> Station? {
        guard let blob = world.blobs.first(where: { $0.id == id }), !blob.isWalking,
              case .spot(let station, _) = blob.destination else { return nil }
        return station
    }

    func testEachActivityHasItsPlace() {
        let places: [(Happening, Station)] = [
            (.startedTool(ToolUse(kind: .coding, subject: "a.swift")), .desk),
            (.startedTool(ToolUse(kind: .researching, subject: "README.md")), .bookshelf),
            (.neededYou("run git push?"), .meetingTable),
            (.finishedTurn, .lounge),
        ]
        for (happening, place) in places {
            tell(mochi, happening)
            wait(15)
            XCTAssertEqual(station(of: mochi), place)
        }
    }

    func testAgentsGetDifferentNamesColorsAndSeats() {
        let everyone = (0..<8).map { AgentID(provider: .claude, session: "\($0)") }
        everyone.forEach { tell($0, .gotNewTask) }
        wait(15)
        XCTAssertEqual(Set(world.crew.agents.map(\.persona.name)).count, 8)
        XCTAssertEqual(Set(world.crew.agents.map(\.persona.color)).count, 8)
        XCTAssertEqual(Set(world.blobs.map(\.position.cell)).count, 8)
    }

    func testAFailureReleasesARoachThatIsChasedUntilTheSameCheckPasses() {
        tell(mochi, .gotNewTask)
        tell(mochi, .failedTool(npmTest))
        wait(20)
        XCTAssertEqual(world.roaches.map(\.state), [.loose])
        XCTAssertEqual(world.crew.agents.map(world.crew.summary), ["chasing a bug: npm test"])

        tell(mochi, .finishedTool(ToolUse(kind: .running, subject: "npm run lint")))
        wait(20)
        XCTAssertEqual(world.roaches.map(\.state), [.loose])

        tell(mochi, .finishedTool(npmTest))
        wait(20)
        XCTAssertTrue(world.roaches.isEmpty)
        XCTAssertEqual(station(of: mochi), .desk)
    }

    func testRepeatedFailuresDoNotFloodTheRoom() {
        for _ in 0..<50 { tell(mochi, .failedTool(npmTest)) }
        wait(1)
        XCTAssertEqual(world.roaches.count, Crew.mostBugsPerCheck)
    }

    func testAnAgentWaitsAtTheTableForItsHelperWhichReportsBackAndLeaves() {
        tell(mochi, .gotNewTask)
        tell(pickle, .arrived, parent: mochi)
        tell(mochi, .finishedTurn)
        wait(15)
        XCTAssertEqual(station(of: mochi), .meetingTable)
        XCTAssertEqual(station(of: pickle), .desk)

        tell(pickle, .reportedBack, parent: mochi)
        wait(30)
        XCTAssertEqual(world.blobs.map(\.id), [mochi])
        XCTAssertEqual(station(of: mochi), .lounge)
    }

    func testLeavingEmptiesTheRoomIncludingRoachesAndHelpers() {
        tell(mochi, .gotNewTask)
        tell(pickle, .arrived, parent: mochi)
        tell(mochi, .failedTool(npmTest))
        wait(10)
        tell(mochi, .left)
        wait(20)
        XCTAssertTrue(world.blobs.isEmpty)
        XCTAssertTrue(world.roaches.isEmpty)
    }

    func testAnAnsweredBlobGoesBackToItsDesk() {
        tell(mochi, .neededYou("run git push?"))
        wait(15)
        tell(mochi, .finishedTool(ToolUse(kind: .running, subject: "git push")))
        wait(15)
        XCTAssertEqual(station(of: mochi), .desk)
    }

    func testLateReportsDoNotBringBackAgentsWhoLeft() {
        tell(mochi, .gotNewTask)
        tell(mochi, .left)
        tell(mochi, .finishedTool(npmTest))
        tell(mochi, .finishedTurn)
        XCTAssertTrue(world.crew.agents.isEmpty)
    }

    func testSilentAgentsEventuallyLeave() {
        tell(mochi, .gotNewTask)
        world.advance(by: Crew.silenceBeforeLeaving - 1)
        XCTAssertEqual(world.crew.agents.count, 1)
        world.advance(by: 2)
        XCTAssertTrue(world.crew.agents.isEmpty)
    }

    func testEverySpotCanBeReachedFromTheDoor() {
        for station in Station.allCases {
            for spot in FloorPlan.spots(at: station) {
                XCTAssertTrue(FloorPlan.walkableCells.contains(spot), "\(station) \(spot)")
                XCTAssertFalse(Route.from(FloorPlan.door, to: spot).isEmpty, "\(station) \(spot)")
            }
        }
        for hidingPlace in FloorPlan.roachTerritory {
            XCTAssertTrue(FloorPlan.walkableCells.contains(hidingPlace))
        }
    }

    func testDemoIsQuickToDrawAndEndsWithAnEmptyRoom() {
        var demo = DemoShift()
        var mostBlobs = 0
        for _ in 0..<(90 * 5) {
            demo.advance(by: 0.2).forEach { world.hear($0) }
            world.advance(by: 0.2)
            mostBlobs = max(mostBlobs, world.blobs.count)
            XCTAssertLessThan(world.painted().front.marks.count, 1200)
        }
        XCTAssertEqual(mostBlobs, 4)
        XCTAssertTrue(demo.isOver)
        XCTAssertTrue(world.blobs.isEmpty)
    }

    func testTheLogTellsWhatHappenedNewestFirst() {
        tell(mochi, .gotNewTask)
        tell(mochi, .startedTool(npmTest))
        tell(mochi, .failedTool(npmTest))
        tell(mochi, .startedTool(npmTest))
        tell(mochi, .finishedTool(npmTest))
        tell(mochi, .left)
        let log = world.crew.log.entries
        XCTAssertEqual(log.map(\.words), ["went home", "fixed npm test", "running npm test", "npm test failed", "running npm test", "got a new task"])
        XCTAssertEqual(log.filter(\.isTrouble).count, 1)
    }

    func testTheSidebarGroupsAgentsByWhatTheyNeed() {
        tell(mochi, .neededYou("run git push?"))
        tell(pickle, .startedTool(npmTest))
        XCTAssertEqual(world.crew.agents(.needsYou).map(\.id), [mochi])
        XCTAssertEqual(world.crew.agents(.working).map(\.id), [pickle])
        XCTAssertTrue(world.crew.agents(.resting).isEmpty)
    }

    func testNamesAndCodeCanBeHiddenAndABlobPointedOut() {
        tell(mochi, .startedTool(ToolUse(kind: .coding, subject: "a.swift")))
        wait(15)
        var options = RoomOptions()
        let everything = world.painted(options).front.words
        XCTAssertTrue(everything.contains("Mochi"))
        options.showsCode = false
        XCTAssertNotEqual(world.painted(options).front.words, everything)
        options.showsNames = false
        XCTAssertFalse(world.painted(options).front.words.contains("Mochi"))
        options.highlighted = mochi
        XCTAssertTrue(world.painted(options).front.words.contains("Mochi"))
    }

    func testOnlyWhatMovesIsDrawnAgain() throws {
        tell(mochi, .startedTool(npmTest))
        wait(15)
        let before = world.painted()
        wait(0.1)
        let after = world.painted()
        let changes = try XCTUnwrap(after.changes(since: before))
        let share = changes.reduce(0) { $0 + ($1.right - $1.left) * ($1.bottom - $1.top) } / (after.front.columns * after.front.rows)
        XCTAssertGreaterThan(share, 0)
        XCTAssertLessThan(share, 0.3)
        // Every point of the blob and its desk is inside.
        for mark in before.front.marks + after.front.marks {
            guard case .shapes(let outlines, _) = mark else { continue }
            for point in outlines.flatMap(\.points) where point.x >= 0 && point.y >= 0 {
                XCTAssertTrue(changes.contains { ($0.left...$0.right).contains(point.x) && ($0.top...$0.bottom).contains(point.y) })
            }
        }
        var day = RoomOptions()
        day.lighting = .day
        XCTAssertNil(world.painted(day).changes(since: before))
    }

    func testTheLightRoomHasTheSameDrawingsInOtherColors() {
        var day = RoomOptions()
        day.lighting = .day
        XCTAssertEqual(world.painted(day).front.words, world.painted().front.words)
        XCTAssertEqual(world.painted(day).front.marks.count, world.painted().front.marks.count)
        XCTAssertNotEqual(world.painted(day).backdropName, world.painted().backdropName)
        XCTAssertNotEqual(world.painted(day).backdrop.background, world.painted().backdrop.background)
    }
}
