import BlobhausCore
import Foundation

// Plays the demo shift and prints one JSON frame per line, for Tools/render_frames.py.
// Usage: blobhaus-frames <seconds> <frames per second> [day]
//        blobhaus-frames game <seconds> <frames per second> [day], for a game that plays itself
//        blobhaus-frames enemies, for the enemy list in ENEMIES.md
//        blobhaus-frames portraits, for one picture of each enemy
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

switch CommandLine.arguments.last {
case "icon":
    try printFrame(AppIcon.painted())
    exit(0)
case "enemies":
    print(EnemyList.markdown)
    exit(0)
case "portraits":
    for enemy in Enemy.all { try printFrame(enemy.portrait()) }
    exit(0)
default:
    break
}

let numbers = CommandLine.arguments.dropFirst().compactMap(Double.init)
guard numbers.count == 2 else {
    FileHandle.standardError.write(Data("usage: blobhaus-frames [game] <seconds> <frames per second> [day]\n".utf8))
    exit(64)
}
let frameLength = 1 / numbers[1]
var options = RoomOptions()
options.lighting = CommandLine.arguments.last == "day" ? .day : .night

if CommandLine.arguments.dropFirst().first == "game" {
    // Level 4 of everything, with a seed that wins narrowly enough to be worth watching.
    var quest = Quest(gear: Gear(levels: Dictionary(uniqueKeysWithValues: Upgrade.allCases.map { ($0, 4) })), seed: 2)
    let player = AutoPilot()
    for _ in 0..<Int(numbers[0] * numbers[1]) where !quest.isOver {
        quest.advance(by: frameLength, controls: player.controls(for: quest))
        try printFrame(quest.painted(options.lighting))
    }
    exit(0)
}

var world = World()
var demo = DemoShift()
for _ in 0..<Int(numbers[0] * numbers[1]) {
    for event in demo.advance(by: frameLength) { world.hear(event) }
    world.advance(by: frameLength)
    try printFrame(world.painted(options))
}
