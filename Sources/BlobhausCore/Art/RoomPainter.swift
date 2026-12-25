import Foundation

public struct RoomOptions: Equatable, Sendable {
    public var lighting = Lighting.night
    public var showsNames = true
    public var showsCode = true
    /// This agent's blob gets an arrow above it.
    public var highlighted: AgentID?
    /// What the story has left in the window.
    public var beacon = Beacon.none

    public init() {}
}

extension World {
    public func painted(_ options: RoomOptions = RoomOptions()) -> PictureFrame { pen(options).frame }

    func pen(_ options: RoomOptions = RoomOptions()) -> Pen {
        let room = RoomArt.of(options.lighting)
        var world = room.diorama(clock: clock)
        for (index, desk) in FloorPlan.desks.enumerated() {
            guard let typist = typist(at: index) else { continue }
            CodeSprinkles.addScreen(at: desk, color: typist.persona.color, clock: clock, to: &world)
            if options.showsCode, activity(of: typist)?.isTyping == true { CodeSprinkles.add(above: desk, color: typist.persona.color, clock: clock, to: &world) }
        }
        for blob in blobs { WorkerArt(persona: blob.persona, spot: spot(of: blob), facesLeft: blob.facesLeft, pose: pose(of: blob), clock: clock).add(to: &world) }
        for roach in roaches { RoachArt(roach: roach, clock: clock).add(to: &world) }
        options.beacon.add(to: &world, clock: clock, sinceSomebodyFinished: clock - lastFinishAt)

        var pen = Pen(on: world.printed(on: room.still))
        // The name in neon.
        if let sign = RoomArt.eye.onScreen(RoomArt.sign)?.place { pen.write("BLOBHAUS", x: sign.x, y: sign.y, size: 4, Ink(0xFF9AC4)) }
        for blob in blobs {
            guard let head = RoomArt.eye.onScreen(spot(of: blob) + Vector(0, Float(WorkerArt.height), 0))?.place else { continue }
            Speech(blob: blob, activity: activity(of: blob), clock: clock).paint(above: head, showsName: options.showsNames, isHighlighted: blob.id == options.highlighted, with: &pen)
        }
        return pen
    }

    /// On the floor, or on the couch.
    private func spot(of blob: Blob) -> Vector {
        let feet = blob.position.feet
        if case .spot(.lounge, let seat) = blob.destination, seat < 2, !blob.isWalking { return Vector(Float(feet.x), 4.4, 65.5) }
        return Vector(Float(feet.x), 0, Float(feet.y * 2))
    }

    private func typist(at desk: Int) -> Blob? {
        blobs.first { $0.destination == .spot(.desk, desk) && !$0.isWalking }
    }

    private func activity(of blob: Blob) -> Activity? {
        crew[blob.id].map(crew.activity(of:))
    }

    private func pose(of blob: Blob) -> WorkerArt.Pose {
        if case .roach = blob.destination { return .sweeping }
        if blob.isWalking { return .walking }
        guard case .spot(let station, _) = blob.destination, let activity = activity(of: blob) else { return .standing }
        switch station {
        case .desk: return .typing
        case .bookshelf: return .reading
        case .meetingTable: return .chatting
        case .lounge: return activity == .resting ? .sleeping : .standing
        }
    }
}

extension Position {
    /// The middle of a cell's lower edge, which is where feet touch the floor.
    var feet: Position { Position(x: x + 0.5, y: y + 1) }
}

private extension Activity {
    var isTyping: Bool {
        switch self {
        case .coding, .running: return true
        case .thinking, .researching, .discussing, .askingYou, .reportingBack, .resting: return false
        }
    }
}

private extension Beacon {
    /// On the mountain behind the glass, or on the sill.
    func add(to world: inout Diorama, clock: Double, sinceSomebodyFinished age: Double) {
        switch self {
        case .none: break
        case .farAway:
            let light = Signal.repeating(at: clock)
            guard light > 0.02 else { return }
            var star = Model()
            for (x, up) in [(3.4, 0.35), (0.4, 2.6), (0.8, 0.8)] { star.ball(0, 0, 0, x * light, up * light, 0.3, .light(Ink(0xFFD98A), Float(1.3 * light))) }
            world.add(star, at: RoomArt.windowMiddle + Vector(-3, 1.4, 1.6))
        case .crooked, .byHand:
            // The whole room gets a little brighter for a moment when somebody finishes.
            let thanks = max(0, 1 - age / 3), round = clock.truncatingRemainder(dividingBy: 40)
            let flame = self == .crooked ? 0.45 + 0.55 * Signal.repeating(at: clock) : (round < Signal.length ? 0.3 + 0.7 * Signal.brightness(at: round) : 0.85)
            LanternFigure(clock: clock, flame: min(1, flame + thanks)).add(to: &world, at: RoomArt.windowMiddle + Vector(6, -8.6, 2.6), size: 0.8)
            world.lamp(at: Vector(30, 26, 30), Ink(0xFFD98A), reach: 40, 1.2 * thanks)
        }
    }
}
