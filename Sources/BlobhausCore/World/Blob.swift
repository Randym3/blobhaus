/// The character that acts out one agent. It outlives the agent long enough to walk out the door.
struct Blob: Identifiable, Sendable {
    enum Destination: Hashable, Sendable {
        case spot(Station, Int)
        case roach(Int)
        case door
    }

    let id: AgentID
    let persona: Persona
    var position = FloorPlan.door
    var destination: Destination = .door
    var route: [Position] = []
    var facing = Direction.southEast
    private(set) var stop = Spot(position: FloorPlan.door, facing: .northWest)
    var arrivedAt: Double?
    var routedAt = 0.0

    var isWalking: Bool { !route.isEmpty }

    /// How high the blob is above the floor. It climbs onto a seat during the last steps.
    var height: Double {
        stop.height * max(0, 1 - position.distance(to: stop.position) / 0.7)
    }

    mutating func head(to destination: Destination, at spot: Spot, now: Double) {
        self.destination = destination
        stop = spot
        route = Route.from(position, to: spot.position)
        arrivedAt = nil
        routedAt = now
    }

    mutating func walk(_ distance: Double, now: Double) {
        guard let corner = route.first else { return }
        if corner.distance(to: position) > 0.05 { facing = Direction(from: position, to: corner) }
        position = position.moved(toward: corner, by: distance)
        guard position == corner else { return }
        route.removeFirst()
        guard route.isEmpty else { return }
        arrivedAt = now
        if case .spot = destination { facing = stop.facing }
    }
}
