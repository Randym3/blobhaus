import BlobhausCore
import Foundation

// Plays the demo shift and prints one JSON frame per line, for Tools/render_frames.py.
// Usage: blobhaus-frames <seconds> <frames per second> [day]
//        blobhaus-frames icon, for Tools/make_icon.py

func hex(_ color: Ink) -> String { String(format: "%02x%02x%02x", color.red, color.green, color.blue) }

func printFrame(_ canvas: AsciiCanvas) throws {
    let frame = [
        "text": canvas.text.components(separatedBy: "\n"),
        "colors": canvas.lines.map { $0.map { hex($0.color) }.joined() },
        "backgrounds": canvas.lines.map { $0.map { hex($0.background) }.joined() },
    ]
    print(String(decoding: try JSONEncoder().encode(frame), as: UTF8.self))
}

if CommandLine.arguments.last == "icon" {
    try printFrame(AppIcon.painted())
    exit(0)
}

let numbers = CommandLine.arguments.dropFirst().compactMap(Double.init)
guard numbers.count == 2 else {
    FileHandle.standardError.write(Data("usage: blobhaus-frames <seconds> <frames per second> [day]\n".utf8))
    exit(64)
}
let frameLength = 1 / numbers[1]
var options = RoomOptions()
options.lighting = CommandLine.arguments.last == "day" ? .day : .night

var world = World()
var demo = DemoShift()
for _ in 0..<Int(numbers[0] * numbers[1]) {
    for event in demo.advance(by: frameLength) { world.hear(event) }
    world.advance(by: frameLength)
    try printFrame(world.painted(options))
}
