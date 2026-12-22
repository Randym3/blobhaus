import BlobhausCore
import Foundation

// Helps the scripts in Tools, which can't read Swift.
// blobhaus-frames plan                      prints the floor plan and the cast, for Tools/art/bake.py
// blobhaus-frames demo <seconds> <per second> [day]   prints one frame of the demo per line, for Tools/render_demo.py

func printJSON(_ object: Any) throws {
    let data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
    print(String(decoding: data, as: UTF8.self))
}

func hex(_ color: Ink) -> String { String(format: "%02x%02x%02x", color.red, color.green, color.blue) }

func printPlan() throws {
    try printJSON([
        "width": FloorPlan.width,
        "depth": FloorPlan.depth,
        "door": ["x": FloorPlan.door.x, "y": FloorPlan.door.y],
        "cushions": FloorPlan.cushions.map { ["x": $0.x, "y": $0.y] },
        "furniture": FloorPlan.furniture.map { furniture -> [String: Any] in
            let area = furniture.area
            return [
                "name": furniture.name,
                "x": [area.x.lowerBound, area.x.upperBound],
                "y": [area.y.lowerBound, area.y.upperBound],
            ]
        },
        "personas": Persona.cast.map { ["name": $0.name, "color": hex($0.color)] },
    ])
}

func printDemo(seconds: Double, framesPerSecond: Double, lighting: Lighting) throws {
    var options = StageOptions()
    options.lighting = lighting
    var world = World()
    var demo = DemoShift()
    for _ in 0..<Int(seconds * framesPerSecond) {
        for event in demo.advance(by: 1 / framesPerSecond) { world.hear(event) }
        world.advance(by: 1 / framesPerSecond)
        try printJSON(describe(world.scene(options), lighting: lighting))
    }
}

func describe(_ scene: StageScene, lighting: Lighting) -> [String: Any] {
    [
        "backdrop": hex(.backdrop(lighting)),
        "pictures": scene.pictures.map { picture -> [String: Any] in
            [
                "name": picture.name, "x": picture.place.x, "y": picture.place.y,
                "across": picture.stretch.across, "up": picture.stretch.up, "opacity": picture.opacity,
            ]
        },
        "captions": scene.captions.map { caption -> [String: Any] in
            [
                "text": caption.text, "color": hex(caption.color), "x": caption.place.x, "y": caption.place.y,
                "size": caption.size, "style": caption.style.rawValue, "alignment": caption.alignment.rawValue,
                "opacity": caption.opacity,
            ]
        },
    ]
}

let arguments = CommandLine.arguments.dropFirst()
let numbers = arguments.dropFirst().compactMap(Double.init)
switch (arguments.first, numbers.count) {
case ("plan", 0): try printPlan()
case ("demo", 2): try printDemo(seconds: numbers[0], framesPerSecond: numbers[1], lighting: arguments.last == "day" ? .day : .night)
default:
    FileHandle.standardError.write(Data("usage: blobhaus-frames plan | demo <seconds> <frames per second> [day]\n".utf8))
    exit(64)
}
