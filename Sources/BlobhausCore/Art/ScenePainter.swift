public struct RoomOptions: Equatable, Sendable {
    public var lighting = Lighting.night
    public var showsNames = true
    public var showsCode = true
    /// This agent's blob gets an arrow above it.
    public var highlighted: AgentID?

    public init() {}
}

extension World {
    /// Draws back to front, so whatever stands lower on screen covers what is behind it.
    public func painted(_ options: RoomOptions = RoomOptions()) -> AsciiCanvas {
        let palette = Palette.of(options.lighting)
        let art = FurnitureArt(palette: palette)
        var canvas = options.lighting == .night ? RoomArt.night : RoomArt.day

        var layers = art.standing.map(layer)
        layers += FloorPlan.desks.enumerated().map { index, corner in
            layer(for: art.desk(at: corner, isBusy: typist(at: index) != nil, clock: clock))
        }
        layers += blobs.map { blob in
            let art = BlobArt(
                persona: blob.persona, position: blob.position, facesLeft: blob.facesLeft,
                pose: pose(of: blob), clock: clock, palette: palette
            )
            return Layer(baseRow: blob.position.y) { art.paint(on: &$0) }
        }
        layers += roaches.map { roach in
            Layer(baseRow: roach.position.y) { RoachArt.paint(roach, clock: clock, palette: palette, on: &$0) }
        }
        for layer in layers.sorted(by: { $0.baseRow < $1.baseRow }) { layer.paint(&canvas) }

        for (index, desk) in FloorPlan.desks.enumerated() {
            guard let typist = typist(at: index) else { continue }
            canvas.shine(palette.signTail, strength: 0.4 * palette.glow, column: desk.column + 14, row: desk.row + 2, radius: 17)
            let isTyping = activity(of: typist)?.isTyping == true
            if isTyping && options.showsCode { CodeSprinkles.paint(above: desk, clock: clock, palette: palette, on: &canvas) }
        }
        for blob in blobs {
            Speech(blob: blob, activity: activity(of: blob), clock: clock, palette: palette)
                .paint(showsName: options.showsNames, isHighlighted: blob.id == options.highlighted, on: &canvas)
        }
        return canvas
    }

    private struct Layer {
        let baseRow: Double
        let paint: (inout AsciiCanvas) -> Void
    }

    private func layer(for furniture: Furniture) -> Layer {
        Layer(baseRow: Double(furniture.baseRow)) { canvas in
            canvas.stamp(furniture.drawing, column: furniture.corner.column, row: furniture.corner.row)
        }
    }

    private func typist(at desk: Int) -> Blob? {
        blobs.first { $0.destination == .spot(.desk, desk) && !$0.isWalking }
    }

    private func activity(of blob: Blob) -> Activity? {
        crew[blob.id].map(crew.activity(of:))
    }

    private func pose(of blob: Blob) -> BlobArt.Pose {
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

private extension Activity {
    var isTyping: Bool {
        switch self {
        case .coding, .running: return true
        case .thinking, .researching, .discussing, .askingYou, .reportingBack, .resting: return false
        }
    }
}
