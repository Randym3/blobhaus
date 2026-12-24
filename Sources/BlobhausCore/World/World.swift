import Foundation

/// The room in motion. Feed it events, advance the clock, and paint it.
public struct World: Sendable {
    public private(set) var crew = Crew()
    private(set) var blobs: [Blob] = []
    private(set) var roaches: [Roach] = []
    private(set) var clock = 0.0
    /// Finished work gives off light. See `Beacon`.
    private(set) var lastFinishAt = -100.0
    private var dice: Dice

    private enum Pace {
        static let walking = 24.0
        static let hunting = 30.0
        static let roach = 34.0
    }
    private enum Pause {
        static let betweenTrips = 1.5
        static let toReportBack = 4.0
        static let betweenChaseTurns = 0.4
        static let splat = 1.6
    }
    private static let swattingDistance = 7.0
    private static let scareDistance = 14.0

    public init(seed: UInt64 = 1) {
        dice = Dice(seed: seed)
    }

    public mutating func hear(_ event: AgentEvent, on date: Date = Date()) {
        if event.happening == .finishedTurn, crew[event.agent] != nil { lastFinishAt = clock }
        crew.hear(event, at: clock, on: date)
    }

    public mutating func advance(by seconds: Double) {
        clock += seconds
        crew.dismissSilentAgents(at: clock)
        welcomeNewBlobs()
        releaseNewRoaches()
        for index in blobs.indices { blobs[index] = moved(blobs[index], by: seconds) }
        for index in roaches.indices { roaches[index] = moved(roaches[index], by: seconds) }
        squashCorneredRoaches()
        cleanUp()
    }

    private mutating func welcomeNewBlobs() {
        for agent in crew.agents where !blobs.contains(where: { $0.id == agent.id }) {
            var blob = Blob(id: agent.id, persona: agent.persona)
            if let parent = blobs.first(where: { $0.id == agent.parent }) { blob.position = Position(parent.position.cell) }
            blobs.append(blob)
        }
    }

    private func moved(_ blob: Blob, by seconds: Double) -> Blob {
        var blob = blob
        let destination = nextDestination(for: blob)
        let isReadyToLeave = destination != blob.destination && isFree(blob, toLeaveFor: destination)
        if isReadyToLeave || hasLostItsPrey(blob) {
            blob.head(to: destination, at: cell(of: destination), now: clock)
        }
        if case .roach = blob.destination {
            blob.walk(Pace.hunting * seconds, now: clock)
        } else {
            blob.walk(Pace.walking * seconds, now: clock)
        }
        return blob
    }

    private func nextDestination(for blob: Blob) -> Blob.Destination {
        guard let agent = crew[blob.id] else { return .door }
        if let prey = prey(for: blob, agent: agent) { return .roach(prey.id) }
        let station = crew.workplace(of: agent)
        if case .spot(station, _) = blob.destination { return blob.destination }
        return .spot(station, firstFreeSpot(at: station))
    }

    private func prey(for blob: Blob, agent: Agent) -> Roach? {
        roaches
            .filter { $0.owner == blob.id }
            .filter { $0.state == .cornered || (agent.activity.isWorking && $0.state == .loose) }
            .min { $0.position.distance(to: blob.position) < $1.position.distance(to: blob.position) }
    }

    private func firstFreeSpot(at station: Station) -> Int {
        let spotCount = FloorPlan.spots(at: station).count
        let taken = blobs.map(\.destination)
        let free = (0..<spotCount).first { !taken.contains(.spot(station, $0)) }
        return free ?? blobs.count % spotCount
    }

    /// Tool calls can last milliseconds. Finishing each trip keeps blobs from jittering between stations.
    private func isFree(_ blob: Blob, toLeaveFor destination: Blob.Destination) -> Bool {
        if case .spot = destination, case .spot = blob.destination {
            guard let arrivedAt = blob.arrivedAt else { return false }
            return clock - arrivedAt >= Pause.betweenTrips
        }
        return true
    }

    /// The roach has moved since the blob last looked.
    private func hasLostItsPrey(_ blob: Blob) -> Bool {
        guard case .roach = blob.destination else { return false }
        return clock - blob.routedAt >= Pause.betweenChaseTurns
    }

    private func cell(of destination: Blob.Destination) -> Cell {
        switch destination {
        case .door:
            return FloorPlan.door
        case .spot(let station, let index):
            return FloorPlan.spots(at: station)[index]
        case .roach(let id):
            return roaches.first { $0.id == id }?.position.cell ?? FloorPlan.door
        }
    }

    private mutating func releaseNewRoaches() {
        for agent in crew.agents {
            for bug in agent.bugs where !roaches.contains(where: { $0.id == bug.id }) {
                let start = Position(FloorPlan.roachTerritory.randomElement(using: &dice)!)
                roaches.append(Roach(id: bug.id, owner: agent.id, position: start, target: start))
            }
        }
    }

    private mutating func moved(_ roach: Roach, by seconds: Double) -> Roach {
        guard roach.state == .loose else { return roach }
        var roach = roach
        guard crew[roach.owner]?.bugs.contains(where: { $0.id == roach.id }) == true else {
            roach.state = .cornered
            return roach
        }
        let isScared = blobs.contains { $0.position.distance(to: roach.position) < Self.scareDistance }
        if roach.position == roach.target && (isScared || clock >= roach.pausedUntil) {
            roach.target = nextHidingPlace(for: roach)
            roach.pausedUntil = clock + Double.random(in: 1...3, using: &dice)
            roach.facesLeft = roach.target.x < roach.position.x
        }
        roach.position = roach.position.moved(toward: roach.target, by: Pace.roach * seconds)
        return roach
    }

    private mutating func nextHidingPlace(for roach: Roach) -> Position {
        let options = (0..<6).map { _ in Position(FloorPlan.roachTerritory.randomElement(using: &dice)!) }
        func distanceToNearestBlob(_ place: Position) -> Double {
            blobs.map { $0.position.distance(to: place) }.min() ?? 0
        }
        return options.max { distanceToNearestBlob($0) < distanceToNearestBlob($1) }!
    }

    private mutating func squashCorneredRoaches() {
        for index in roaches.indices where roaches[index].state == .cornered {
            let owner = blobs.first { $0.id == roaches[index].owner }
            let isCaught = owner.map { $0.position.distance(to: roaches[index].position) < Self.swattingDistance } ?? true
            if isCaught { roaches[index].state = .squashed(at: clock) }
        }
    }

    private mutating func cleanUp() {
        roaches.removeAll { roach in
            if case .squashed(let time) = roach.state { return clock - time > Pause.splat }
            return false
        }
        for blob in blobs where crew[blob.id]?.activity == .reportingBack {
            guard case .spot(.meetingTable, _) = blob.destination, let arrivedAt = blob.arrivedAt else { continue }
            if clock - arrivedAt > Pause.toReportBack { crew.dismiss(blob.id) }
        }
        blobs.removeAll { crew[$0.id] == nil && $0.destination == .door && !$0.isWalking }
    }
}
