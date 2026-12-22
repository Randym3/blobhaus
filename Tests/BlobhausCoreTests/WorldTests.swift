import Foundation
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
                XCTAssertTrue(FloorPlan.walkableCells.contains(spot.position.cell), "\(station) \(spot)")
                XCTAssertEqual(Route.from(FloorPlan.door, to: spot.position).last, spot.position, "\(station)")
            }
        }
        for hidingPlace in FloorPlan.roachTerritory {
            XCTAssertFalse(Route.from(FloorPlan.door, to: hidingPlace.center).isEmpty, "\(hidingPlace)")
        }
    }

    func testDirectionsAreAsSeenOnScreen() {
        let middle = Position(x: 5, y: 5)
        XCTAssertEqual(Direction(from: middle, to: Position(x: 6, y: 6)), .south)
        XCTAssertEqual(Direction(from: middle, to: Position(x: 6, y: 5)), .southEast)
        XCTAssertEqual(Direction(from: middle, to: Position(x: 6, y: 4)), .east)
        XCTAssertEqual(Direction(from: middle, to: Position(x: 5, y: 4)), .northEast)
        XCTAssertEqual(Direction(from: middle, to: Position(x: 4, y: 4)), .north)
        XCTAssertEqual(Direction(from: middle, to: Position(x: 4, y: 5)), .northWest)
        XCTAssertEqual(Direction(from: middle, to: Position(x: 4, y: 6)), .west)
        XCTAssertEqual(Direction(from: middle, to: Position(x: 5, y: 6)), .southWest)
    }

    func testABlobBehindADeskIsDrawnBeforeIt() {
        tell(mochi, .startedTool(ToolUse(kind: .coding, subject: "a.swift")))
        wait(15)
        let names = world.scene().pictures.map(\.name)
        let blob = names.firstIndex { $0.hasPrefix("mochi-typing") }
        XCTAssertNotNil(blob)
        XCTAssertLessThan(blob ?? 0, names.firstIndex(of: "night-desk-0-lit") ?? 0)
        XCTAssertTrue(names.contains("night-desk-1"))
    }

    func testCodeSprinklesOnlyWhileTyping() {
        func sprinkles() -> Int { world.scene().captions.filter { $0.style == .glowing }.count }
        tell(mochi, .startedTool(ToolUse(kind: .coding, subject: "a.swift")))
        wait(15)
        XCTAssertGreaterThan(sprinkles(), 0)
        tell(mochi, .finishedTurn)
        wait(15)
        XCTAssertEqual(sprinkles(), 0)
    }

    func testDemoUsesOnlyPicturesThatExistAndEndsWithAnEmptyRoom() throws {
        let art = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../Resources/Art")
        let pictures = Set(try FileManager.default.contentsOfDirectory(atPath: art.path))
        var demo = DemoShift()
        var mostBlobs = 0
        for _ in 0..<(90 * 5) {
            demo.advance(by: 0.2).forEach { world.hear($0) }
            world.advance(by: 0.2)
            mostBlobs = max(mostBlobs, world.blobs.count)
            var day = StageOptions()
            day.lighting = .day
            for picture in world.scene().pictures + world.scene(day).pictures { XCTAssertTrue(pictures.contains("\(picture.name).png"), picture.name) }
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
        var options = StageOptions()
        options.showsNames = false
        options.showsCode = false
        XCTAssertTrue(world.scene(options).captions.isEmpty)
        options.highlighted = mochi
        XCTAssertEqual(world.scene(options).captions.map(\.text), ["Mochi", "▼"])
    }
}
