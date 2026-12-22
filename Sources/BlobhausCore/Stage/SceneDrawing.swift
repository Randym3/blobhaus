extension World {
    public func scene(_ options: StageOptions = StageOptions()) -> StageScene {
        var layers = FloorPlan.furniture.filter { !$0.isAgainstWall }.map { layer(for: $0, lighting: options.lighting) }
        for blob in blobs { layers += BlobDrawing(blob: blob, activity: activity(of: blob), clock: clock).layers }
        for roach in roaches { layers += RoachDrawing.layers(for: roach, clock: clock) }

        var scene = StageScene()
        scene.pictures = [Picture(name: "\(options.lighting)-room", place: StagePoint(x: 0, y: 0))]
        scene.pictures += layers.sorted { $0.depth < $1.depth }.map(\.picture)
        for (index, spot) in FloorPlan.deskSpots.enumerated() where options.showsCode {
            guard let typist = typist(at: index), activity(of: typist)?.isTyping == true else { continue }
            scene.captions += CodeSprinkles.captions(above: spot, desk: index, color: typist.persona.color, lighting: options.lighting, clock: clock)
        }
        for blob in blobs {
            let speech = Speech(blob: blob, activity: activity(of: blob), clock: clock)
            scene.captions += speech.captions(showsName: options.showsNames, isHighlighted: blob.id == options.highlighted)
        }
        return scene
    }

    private func layer(for furniture: Furniture, lighting: Lighting) -> Layer {
        let isLit = FloorPlan.desks.firstIndex { $0.name == furniture.name }.map { typist(at: $0) != nil } ?? false
        return Layer(
            depth: Projection.depth(of: furniture.area.center),
            picture: Picture(name: "\(lighting)-\(furniture.name)" + (isLit ? "-lit" : ""), place: StagePoint(x: 0, y: 0))
        )
    }

    private func typist(at desk: Int) -> Blob? {
        blobs.first { $0.destination == .spot(.desk, desk) && !$0.isWalking }
    }

    private func activity(of blob: Blob) -> Activity? {
        crew[blob.id].map(crew.activity(of:))
    }
}

struct Layer {
    let depth: Double
    let picture: Picture
}

private extension Activity {
    var isTyping: Bool {
        switch self {
        case .coding, .running: return true
        default: return false
        }
    }
}
