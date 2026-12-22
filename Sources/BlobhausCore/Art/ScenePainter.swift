extension World {
    public static let columns = FloorPlan.columns
    public static let rows = FloorPlan.rows + Roster.rows

    /// Draws back to front, so whatever stands lower on screen covers what is behind it.
    public func painted() -> AsciiCanvas {
        var canvas = AsciiCanvas(columns: Self.columns, rows: Self.rows)
        canvas.lay(RoomArt.backdrop)

        let furnitureLayers = (desks + FurnitureArt.standing).map { furniture in
            Layer(baseRow: Double(furniture.baseRow)) { canvas in
                canvas.stamp(furniture.drawing, column: furniture.corner.column, row: furniture.corner.row)
            }
        }
        let blobLayers = blobs.map { blob in
            Layer(baseRow: blob.position.y) { BlobArt.paint(blob, pose: pose(of: blob), clock: clock, on: &$0) }
        }
        let roachLayers = roaches.map { roach in
            Layer(baseRow: roach.position.y) { RoachArt.paint(roach, clock: clock, on: &$0) }
        }
        let layers = furnitureLayers + blobLayers + roachLayers
        for layer in layers.sorted(by: { $0.baseRow < $1.baseRow }) { layer.paint(&canvas) }

        for blob in blobs { Speech.paint(for: blob, activity: activity(of: blob), clock: clock, on: &canvas) }
        Roster.paint(crew, on: &canvas, firstRow: FloorPlan.rows)
        return canvas
    }

    private struct Layer {
        let baseRow: Double
        let paint: (inout AsciiCanvas) -> Void
    }

    private var desks: [Furniture] {
        FloorPlan.desks.enumerated().map { index, corner in
            let typist = blobs.first { $0.destination == .spot(.desk, index) && !$0.isWalking }
            return FurnitureArt.desk(at: corner, codeColor: typist?.persona.color, clock: clock)
        }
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
        case .meetingTable:
            if case .askingYou = activity { return .asking }
            return .chatting
        case .lounge: return activity == .resting ? .sleeping : .standing
        }
    }
}
