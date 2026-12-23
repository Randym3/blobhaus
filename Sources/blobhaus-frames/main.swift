import BlobhausCore
import Foundation

// Plays by itself and prints one JSON frame per line, for Tools/render_frames.py.
// Usage: blobhaus-frames <seconds> <frames per second> [day], for a work day in the room
//        blobhaus-frames game <seconds> <frames per second> [day], for a trip outside
//        blobhaus-frames adventure <seconds> <frames per second> [knight|mage|rogue] [level] [stops] [bag|run] [day], for the turn-based game
//        blobhaus-frames enemies, for the enemy list in ENEMIES.md
//        blobhaus-frames portraits, for one picture of each enemy
//        blobhaus-frames icon, for Tools/make_icon.py

func hex(_ color: Ink) -> String { String(format: "%02x%02x%02x", color.red, color.green, color.blue) }

func printLine(_ frame: [String: Any]) throws {
    FileHandle.standardOutput.write(try JSONSerialization.data(withJSONObject: frame) + Data("\n".utf8))
}

func describe(_ canvas: AsciiCanvas) -> [String: Any] {
    [
        "background": hex(canvas.background),
        "text": canvas.text.components(separatedBy: "\n"),
        "colors": canvas.lines.map { $0.map { hex($0.color) }.joined() },
    ]
}

func describe(_ picture: Picture) -> [String: Any] {
    func hundredths(_ value: Double) -> Int { Int((value * 100).rounded()) }
    let marks: [[String: Any]] = picture.marks.map { mark in
        switch mark {
        case .letters(let letters):
            // Four numbers for each letter: code, x, y, size.
            return [
                "letters": letters.flatMap { [Int($0.code), hundredths($0.x), hundredths($0.y), hundredths($0.size)] },
                "colors": letters.map { hex($0.color) }.joined(),
            ]
        case .shape(let corners, let fill):
            return ["shape": corners.flatMap { [hundredths($0.x), hundredths($0.y)] }, "color": hex(fill)]
        case .glow(let middle, let radius, let color, let strength):
            return ["glow": [hundredths(middle.x), hundredths(middle.y), hundredths(radius), hundredths(strength)], "color": hex(color)]
        }
    }
    return ["columns": picture.columns, "rows": picture.rows, "background": hex(picture.background), "marks": marks]
}

switch CommandLine.arguments.last {
case "icon":
    try printLine(describe(AppIcon.painted()))
    exit(0)
case "enemies":
    print(EnemyList.markdown)
    exit(0)
case "portraits":
    for enemy in Enemy.all { try printLine(describe(enemy.portrait())) }
    exit(0)
default:
    break
}

let numbers = CommandLine.arguments.dropFirst().compactMap(Double.init)
guard numbers.count >= 2 else {
    FileHandle.standardError.write(Data("usage: blobhaus-frames [game|adventure] <seconds> <frames per second> [day]\n".utf8))
    exit(64)
}
let frameLength = 1 / numbers[1]
var options = RoomOptions()
options.lighting = CommandLine.arguments.last == "day" ? .day : .night

/// Backdrops are big, and the same for many frames in a row, so each is printed only when it changes.
var lastBackdrop = ""

func printLine(_ frame: QuestFrame) throws {
    var line = describe(frame.front)
    if frame.backdropName != lastBackdrop { line["newBackdrop"] = describe(frame.backdrop) }
    lastBackdrop = frame.backdropName
    line["offset"] = [frame.offset.x, frame.offset.y]
    line["zoom"] = frame.zoom
    try printLine(line)
}

if CommandLine.arguments.dropFirst().first == "adventure" {
    let heroClass = CommandLine.arguments.compactMap(HeroClass.init(rawValue:)).first ?? .knight
    // Without a level it starts where a new player does.
    let journey = numbers.count > 2 ? Journey(heroClass: heroClass, level: Int(numbers[2]), stops: numbers.count > 3 ? Int(numbers[3]) : 0) : Journey()
    var adventure = Adventure(journey: journey, gold: 40, seed: 4)
    var player = AdventurePilot(heroClass: heroClass, timing: 0.75, hesitation: 0.45, isShy: CommandLine.arguments.contains("run"))
    for index in 0..<Int(numbers[0] * numbers[1]) {
        var controls = player.controls(for: adventure)
        if CommandLine.arguments.contains("bag") {
            // Only looks at the hero.
            controls = Controls()
            if index == 1 { controls.press(.bag) }
        }
        adventure.advance(by: frameLength, controls: controls)
        try printLine(adventure.painted(options.lighting))
    }
    exit(0)
}

if CommandLine.arguments.dropFirst().first == "game" {
    // Level 3 of everything, so the enemies last long enough to be worth watching.
    var quest = Quest(gear: Gear(levels: Dictionary(uniqueKeysWithValues: Upgrade.allCases.map { ($0, 3) })), seed: 2)
    let player = AutoPilot()
    for _ in 0..<Int(numbers[0] * numbers[1]) where !quest.isOver {
        quest.advance(by: frameLength, controls: player.controls(for: quest))
        try printLine(quest.painted(options.lighting))
    }
    exit(0)
}

var world = World()
var demo = DemoShift()
for _ in 0..<Int(numbers[0] * numbers[1]) {
    for event in demo.advance(by: frameLength) { world.hear(event) }
    world.advance(by: frameLength)
    try printLine(describe(world.painted(options)))
}
