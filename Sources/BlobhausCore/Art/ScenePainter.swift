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
    /// Draws back to front, so whatever stands lower on screen covers what is behind it.
    public func painted(_ options: RoomOptions = RoomOptions()) -> PictureFrame {
        let palette = Palette.of(options.lighting), room = RoomArt.of(options.lighting), art = FurnitureArt(palette: palette)
        var brush = Brush(columns: Double(FloorPlan.columns), rows: Double(FloorPlan.rows), tone: .of(options.lighting))

        var layers = art.standing.filter(hidesSomething).map { furniture in Layer(baseRow: furniture.baseRow, paint: furniture.paintAgain) }
        for (index, corner) in FloorPlan.desks.enumerated() {
            guard let typist = typist(at: index) else { continue }
            layers.append(Layer(baseRow: Double(corner.row + 7)) { art.paintBusyDesk(at: corner, codeColor: typist.persona.color, clock: clock, with: &$0) })
        }
        layers += blobs.map { blob in
            let art = BlobArt(persona: blob.persona, position: blob.position, facesLeft: blob.facesLeft, pose: pose(of: blob), clock: clock, palette: palette)
            return Layer(baseRow: blob.position.y) { $0.with(colorfulness: Calm.blobs, art.paint) }
        }
        layers += roaches.map { roach in
            Layer(baseRow: roach.position.y) { $0.with(colorfulness: Calm.things, RoachArt(roach: roach, clock: clock, palette: palette).paint) }
        }
        // Furniture that is painted again has to match the backdrop.
        brush.colorfulness = Calm.places
        for layer in layers.sorted(by: { $0.baseRow < $1.baseRow }) { layer.paint(&brush) }

        brush.colorfulness = Calm.blobs
        for (index, desk) in FloorPlan.desks.enumerated() {
            guard options.showsCode, let typist = typist(at: index), activity(of: typist)?.isTyping == true else { continue }
            CodeSprinkles.paint(above: desk, color: palette.name(typist.persona), clock: clock, with: &brush)
        }
        for blob in blobs {
            Speech(blob: blob, activity: activity(of: blob), clock: clock, palette: palette)
                .paint(showsName: options.showsNames, isHighlighted: blob.id == options.highlighted, with: &brush)
        }
        options.beacon.paint(clock: clock, sinceSomebodyFinished: clock - lastFinishAt, with: &brush)
        return PictureFrame(backdrop: room, backdropName: "room" + options.lighting.rawValue, offset: Position(x: 0, y: 0), zoom: 1, front: brush.picture)
    }

    private struct Layer {
        let baseRow: Double
        let paint: (inout Brush) -> Void
    }

    /// The sizes are generous, with room for a broom and for feelers.
    private func hidesSomething(_ furniture: Furniture) -> Bool {
        blobs.contains { furniture.covers($0.position, halfWidth: 11, height: 8) } || roaches.contains { furniture.covers($0.position, halfWidth: 6, height: 3) }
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
