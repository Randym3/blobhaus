import BlobhausCore
import Foundation

// Plays by itself and prints one JSON frame per line, for Tools/render_frames.py.
// Usage: blobhaus-frames <seconds> <frames per second> [day], for a work day in the room
//        blobhaus-frames game <seconds> <frames per second> [day], for a trip outside
//        blobhaus-frames adventure <seconds> <frames per second> [knight|mage|rogue] [level] [stops] [bag|run] [day], for the turn-based game
//        blobhaus-frames story <seconds> <frames per second> [knight|mage|rogue], for the turn-based game from the title on, with its story
//        blobhaus-frames scene <seconds> <frames per second> <theCrossing or another scene|title|stories|settings|notebook|letters|camp|2-1 or another stop, for its locked chest>
//        blobhaus-frames enemies, for the enemy list in ENEMIES.md
//        blobhaus-frames portraits, for one picture of each enemy
//        blobhaus-frames icon, for Tools/make_icon.py

func hex(_ color: Ink) -> String { String(format: "%02x%02x%02x", color.red, color.green, color.blue) }

func printLine(_ frame: [String: Any]) throws {
    FileHandle.standardOutput.write(try JSONSerialization.data(withJSONObject: frame) + Data("\n".utf8))
}

func describe(_ picture: Picture) -> [String: Any] {
    func hundredths(_ value: Double) -> Int { Int((value * 100).rounded()) }
    func numbers(_ outlines: [Picture.Outline]) -> [[Int]] {
        outlines.map { outline in [outline.isSmooth ? 1 : 0] + outline.points.flatMap { [hundredths($0.x), hundredths($0.y)] } }
    }
    func list(_ stops: [Picture.Stop]) -> [[Any]] { stops.map { [hex($0.color), $0.opacity, $0.share] } }
    let marks: [[String: Any]] = picture.marks.map { mark in
        switch mark {
        case .letters(let letters):
            // Five numbers for each letter: code, x, y, size, opacity.
            return [
                "letters": letters.flatMap { [Int($0.code), hundredths($0.x), hundredths($0.y), hundredths($0.size), hundredths($0.opacity)] },
                "colors": letters.map { hex($0.color) }.joined(),
            ]
        case .shapes(let outlines, let fill):
            switch fill {
            case .flat(let color, let opacity): return ["shapes": numbers(outlines), "color": hex(color), "opacity": opacity]
            case .fade(let stops, let start, let end): return ["shapes": numbers(outlines), "fade": [start.x, start.y, end.x, end.y], "stops": list(stops)]
            case .round(let stops, let middle, let radius, let squash): return ["shapes": numbers(outlines), "round": [middle.x, middle.y, radius, squash], "stops": list(stops)]
            }
        case .lines(let outlines, let width, let color, let opacity, let isClosed):
            return ["lines": numbers(outlines), "width": width, "color": hex(color), "opacity": opacity, "isClosed": isClosed]
        case .glow(let middle, let radius, let squash, let color, let strength):
            return ["glow": [middle.x, middle.y, radius, squash, strength], "color": hex(color)]
        case .stamp(let name, let corner, let picture):
            return ["stamp": describe(picture), "name": name, "corner": [corner.x, corner.y]]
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

func printLine(_ frame: PictureFrame, more: [String: Any] = [:]) throws {
    var line = describe(frame.front)
    if frame.backdropName != lastBackdrop { line["newBackdrop"] = describe(frame.backdrop) }
    lastBackdrop = frame.backdropName
    line["offset"] = [frame.offset.x, frame.offset.y]
    line["zoom"] = frame.zoom
    line.merge(more) { $1 }
    try printLine(line)
}

/// Plays in small steps, however few pictures are asked for, and says what can be heard.
func film(_ adventure: Adventure, with player: AdventurePilot) throws {
    var adventure = adventure, player = player, cues: [Cue] = []
    let steps = max(1, Int((60 / numbers[1]).rounded()))
    for _ in 0..<Int(numbers[0] * numbers[1]) {
        for _ in 0..<steps {
            adventure.advance(by: 1.0 / 60, controls: player.controls(for: adventure))
            cues += adventure.takeCues()
        }
        try printLine(adventure.painted(options.lighting), more: ["cues": cues.map(\.rawValue), "track": adventure.track.rawValue])
        cues = []
    }
}

if CommandLine.arguments.dropFirst().first == "story" {
    let player = AdventurePilot(heroClass: CommandLine.arguments.compactMap(HeroClass.init(rawValue:)).first ?? .mage, timing: 0.75, hesitation: 0.45, readingTime: 1.6)
    try film(Adventure(stories: Bookshelf(), settings: GameSettings(), gold: 40, difficulty: .hard, seed: 4), with: player)
    exit(0)
}

if CommandLine.arguments.dropFirst().first == "scene" {
    guard let adventure = Adventure(watching: CommandLine.arguments.last ?? "", as: .mage) else {
        FileHandle.standardError.write(Data("There is no such scene.\n".utf8))
        exit(64)
    }
    try film(adventure, with: AdventurePilot(heroClass: .mage, hesitation: 0.8, readingTime: 2.3))
    exit(0)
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
    try printLine(world.painted(options))
}
