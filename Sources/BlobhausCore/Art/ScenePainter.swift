extension World {
    public static let columns = FloorPlan.columns
    public static let rows = FloorPlan.rows + Roster.rows

    /// Draws back to front, so whatever stands lower on screen covers what is behind it.
    public func painted() -> Canvas {
        var canvas = Canvas(columns: Self.columns, rows: Self.rows)
        canvas.lay(RoomArt.backdrop)

        var layers: [(baseRow: Double, paint: (inout Canvas) -> Void)] = []
        for (index, corner) in FloorPlan.desks.enumerated() {
            let typist = blobs.first { $0.destination == .spot(.desk, index) && !$0.isWalking }
            add(FurnitureArt.desk(at: corner, codeColor: typist?.persona.color, clock: clock), to: &layers)
        }
        for furniture in FurnitureArt.standing { add(furniture, to: &layers) }
        for blob in blobs {
            layers.append((blob.position.y, { BlobArt.paint(blob, pose: pose(of: blob), clock: clock, on: &$0) }))
        }
        for roach in roaches {
            layers.append((roach.position.y, { RoachArt.paint(roach, clock: clock, on: &$0) }))
        }
        for layer in layers.sorted(by: { $0.baseRow < $1.baseRow }) { layer.paint(&canvas) }

        for blob in blobs { Speech.paint(for: blob, activity: activity(of: blob), clock: clock, on: &canvas) }
        Roster.paint(crew, on: &canvas, firstRow: FloorPlan.rows)
        return canvas
    }

    private func add(_ furniture: Furniture, to layers: inout [(baseRow: Double, paint: (inout Canvas) -> Void)]) {
        layers.append((Double(furniture.baseRow), { canvas in
            canvas.stamp(furniture.drawing, column: furniture.corner.column, row: furniture.corner.row)
        }))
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
