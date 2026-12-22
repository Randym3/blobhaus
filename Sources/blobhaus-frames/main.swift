import BlobhausCore
import Foundation

// Plays the demo shift and prints one JSON frame per line, for Tools/render_frames.py.
// Usage: blobhaus-frames <seconds> <frames per second>

let arguments = CommandLine.arguments.dropFirst().compactMap(Double.init)
guard arguments.count == 2 else {
    FileHandle.standardError.write(Data("usage: blobhaus-frames <seconds> <frames per second>\n".utf8))
    exit(64)
}
let frameLength = 1 / arguments[1]

var world = World()
var demo = DemoShift()
for _ in 0..<Int(arguments[0] * arguments[1]) {
    for event in demo.advance(by: frameLength) { world.hear(event) }
    world.advance(by: frameLength)

    let canvas = world.painted()
    let colors = canvas.lines.map { line in
        line.map { String(format: "%02x%02x%02x", $0.color.red, $0.color.green, $0.color.blue) }.joined()
    }
    let frame = ["text": canvas.text.components(separatedBy: "\n"), "colors": colors]
    print(String(decoding: try JSONEncoder().encode(frame), as: UTF8.self))
}
