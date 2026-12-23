/// The character that acts out one agent. It outlives the agent long enough to walk out the door.
struct Blob: Identifiable, Sendable {
    enum Destination: Hashable, Sendable {
        case spot(Station, Int)
        case roach(Int)
        case door
    }

    let id: AgentID
    let persona: Persona
    var position = Position(FloorPlan.door)
    var destination: Destination = .door
    var route: [Cell] = []
    var facesLeft = false
    var arrivedAt: Double?
    var routedAt = 0.0

    var isWalking: Bool { !route.isEmpty }

    mutating func head(to destination: Destination, at cell: Cell, now: Double) {
        self.destination = destination
        route = Route.from(position.cell, to: cell)
        arrivedAt = nil
        routedAt = now
    }

    mutating func walk(_ distance: Double, now: Double) {
        guard let corner = route.first else { return }
        let target = Position(corner)
        if abs(target.x - position.x) > 0.5 { facesLeft = target.x < position.x }
        position = position.moved(toward: target, by: distance)
        guard position == target else { return }
        route.removeFirst()
        if route.isEmpty { arrivedAt = now }
    }
}
