import Foundation

/// Picks the picture for a blob and makes it hop, breathe, and squash.
struct BlobDrawing {
    private enum Pose {
        case standing, walking, typing, reading, chatting, asking, sleeping, sweeping
    }

    let blob: Blob
    let activity: Activity?
    let clock: Double

    var layers: [Layer] {
        let depth = Projection.depth(of: blob.position)
        let feet = Projection.point(of: blob.position, height: blob.height)
        let bounce = bounce
        var shadow = Picture(name: "shadow", place: feet, opacity: 1 - bounce.lift / 30)
        shadow.stretch = .init(across: 1 - bounce.lift / 50, up: 1 - bounce.lift / 50)
        let body = Picture(
            name: "\(blob.persona.look)-\(look)", place: feet.moved(up: bounce.lift),
            stretch: .init(across: 1 + (1 - bounce.tallness) * 0.7, up: bounce.tallness)
        )
        return [Layer(depth: depth - 0.02, picture: shadow), Layer(depth: depth, picture: body)] + broom(at: feet, depth: depth)
    }

    /// How far the blob is off the floor, and how tall it is compared to a blob at rest.
    private var bounce: (lift: Double, tallness: Double) {
        switch pose {
        case .walking, .sweeping:
            let height = abs(sin(time * 9))
            return (height * 11, 0.86 + height * 0.2)
        case .typing:
            return (0, 1 + sin(time * 14) * 0.018)
        case .chatting, .asking:
            let height = max(0, sin(time * 5))
            return (height * 4, 0.96 + height * 0.06)
        case .standing, .reading:
            return (0, 1 + sin(time * 2.4) * 0.015)
        case .sleeping:
            return (0, 0.93 + sin(time * 1.5) * 0.04)
        }
    }

    private var look: String {
        let blink = isBlinking ? "-blink" : ""
        switch pose {
        case .typing: return "typing" + blink
        case .reading: return "reading" + blink
        case .asking: return "asking"
        case .sleeping: return "\(blob.facing)-blink"
        case .standing, .walking, .chatting, .sweeping: return "\(blob.facing)" + (blob.facing.showsFace ? blink : "")
        }
    }

    private var pose: Pose {
        if case .roach = blob.destination { return .sweeping }
        if blob.isWalking { return .walking }
        guard case .spot(let station, _) = blob.destination, let activity else { return .standing }
        switch station {
        case .desk: return .typing
        case .bookshelf: return .reading
        case .meetingTable:
            if case .askingYou = activity { return blob.facing == .south ? .asking : .chatting }
            return .chatting
        case .lounge: return activity == .resting ? .sleeping : .standing
        }
    }

    private func broom(at feet: StagePoint, depth: Double) -> [Layer] {
        guard pose == .sweeping else { return [] }
        let side = blob.facing.pointsLeft ? "left" : "right"
        let picture = Picture(name: "broom-\(side)-\(Int(clock * 6) % 2)", place: feet)
        return [Layer(depth: depth + (blob.facing.showsFace ? 0.02 : -0.01), picture: picture)]
    }

    private var isBlinking: Bool { time.truncatingRemainder(dividingBy: 3.7) < 0.14 }

    /// Each blob runs on its own clock, so the crew doesn't bounce in step.
    private var time: Double {
        clock + Double(blob.persona.name.unicodeScalars.reduce(0) { $0 + Int($1.value) } % 37) * 0.31
    }
}

private extension Direction {
    var showsFace: Bool {
        switch self {
        case .north, .northEast, .northWest: return false
        case .south, .southEast, .east, .west, .southWest: return true
        }
    }

    var pointsLeft: Bool {
        switch self {
        case .west, .southWest, .northWest: return true
        case .north, .northEast, .east, .southEast, .south: return false
        }
    }
}
