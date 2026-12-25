import BlobhausCore
import Foundation

// Plays by itself and prints one picture after the other, for Tools/render_frames.py.
// Usage: blobhaus-frames <seconds> <frames per second> [day], for a work day in the room
//        blobhaus-frames game <seconds> <frames per second> [knight|mage|rogue], for quick gunfights
//        blobhaus-frames adventure <seconds> <frames per second> [knight|mage|rogue] [level] [stops] [bag], for the story from the map on
//        blobhaus-frames story <seconds> <frames per second> [knight|mage|rogue], for the story from the title on
//        blobhaus-frames scene <seconds> <frames per second> <theCrossing or another scene|title|stories|settings|notebook|letters|camp|2-1 or another stop, for its locked chest>
//        blobhaus-frames balance <reaction in seconds> <seed> [knight|mage|rogue] [easy], plays the whole story without pictures and says how hard it was
//        blobhaus-frames enemies, for the enemy list in ENEMIES.md
//        blobhaus-frames portraits, for one picture of each enemy
//        blobhaus-frames icon, for Tools/make_icon.py

/// Four numbers come first: the length of the notes, the columns, the rows, and the number of letters.
/// Then the notes, which say what can be heard, then the characters of the page, and then six numbers for each letter.
func write(_ frame: PictureFrame, notes: [String: Any] = [:]) throws {
    let text = notes.isEmpty ? Data() : try JSONSerialization.data(withJSONObject: notes)
    let letters = frame.letters.flatMap { letter in
        [Float(letter.code), Float(letter.x), Float(letter.y), Float(letter.size), Float(letter.opacity), Float(Int(letter.color.red) << 16 | Int(letter.color.green) << 8 | Int(letter.color.blue))]
    }
    var data = Data()
    for number in [text.count, frame.sheet.columns, frame.sheet.rows, frame.letters.count] { withUnsafeBytes(of: UInt32(number)) { data.append(contentsOf: $0) } }
    data.append(text)
    frame.sheet.cells.withUnsafeBytes { data.append(contentsOf: $0) }
    letters.withUnsafeBytes { data.append(contentsOf: $0) }
    FileHandle.standardOutput.write(data)
}

func stop(_ complaint: String) -> Never {
    FileHandle.standardError.write(Data((complaint + "\n").utf8))
    exit(64)
}

let words = Array(CommandLine.arguments.dropFirst())
switch words.last {
case "icon":
    try write(AppIcon.painted())
    exit(0)
case "enemies":
    print(EnemyList.markdown)
    exit(0)
case "portraits":
    for enemy in Enemy.all { try write(enemy.portrait()) }
    exit(0)
default: break
}

let numbers = words.compactMap(Double.init)
guard numbers.count >= 2 else { stop("usage: blobhaus-frames [game|adventure|story|scene] <seconds> <frames per second>") }
if words.first == "balance" {
    var story = Playthrough(as: words.compactMap(HeroClass.init(rawValue:)).first ?? .knight, on: words.contains("easy") ? .easy : .hard, reaction: numbers[0], seed: UInt64(numbers[1]))
    story.run(minutes: 60)
    let stops = story.log.map { "\($0.stop) at \(Int($0.minutes)) min, level \($0.level), \(story.faints[$0.stop] ?? 0) faints" }
    print(words.dropFirst().joined(separator: " "), story.isWon ? "won" : "stuck", "after \(Int(story.minutes)) min, level \(story.level), \(story.totalFaints) faints\n  " + stops.joined(separator: "\n  "))
    exit(0)
}
let pictures = Int(numbers[0] * numbers[1]), step = 1.0 / 60, steps = max(1, Int((60 / numbers[1]).rounded()))
let heroClass = words.compactMap(HeroClass.init(rawValue:)).first

/// Plays in small steps, however few pictures are asked for, and says what can be heard.
func film(_ adventure: Adventure, with player: AdventurePilot) throws {
    var adventure = adventure, player = player, cues: [String] = []
    for _ in 0..<pictures {
        for _ in 0..<steps {
            adventure.advance(by: step, controls: player.controls(for: adventure))
            cues += adventure.takeCues().map(\.rawValue)
        }
        try write(adventure.painted(), notes: ["cues": cues, "track": adventure.track.rawValue])
        cues = []
    }
}

switch words[0] {
case "story":
    let story = Adventure(stories: Bookshelf(), settings: GameSettings(), gold: 40, difficulty: .hard, seed: 4)
    try film(story, with: AdventurePilot(heroClass: heroClass ?? .mage, hesitation: 0.45, readingTime: 1.6))
case "scene":
    guard let adventure = Adventure(watching: words[words.count - 1], as: .mage) else { stop("There is no such scene.") }
    try film(adventure, with: AdventurePilot(heroClass: .mage, hesitation: 0.8, readingTime: 2.3))
case "adventure":
    let heroClass = heroClass ?? .knight
    // Without a level it starts where a new player does.
    let journey = numbers.count > 2 ? Journey(heroClass: heroClass, level: Int(numbers[2]), stops: numbers.count > 3 ? Int(numbers[3]) : 0) : Journey()
    var adventure = Adventure(journey: journey, gold: 40, seed: 4)
    guard words.contains("bag") else {
        try film(adventure, with: AdventurePilot(heroClass: heroClass, hesitation: 0.45))
        break
    }
    var controls = Controls()
    controls.press(.bag)
    for _ in 0..<pictures {
        adventure.advance(by: step * Double(steps), controls: controls)
        controls = Controls()
        try write(adventure.painted())
    }
case "game":
    // Level 3 of everything, so the enemies last long enough to be worth watching.
    var quest = Quest(gear: Gear(levels: Dictionary(uniqueKeysWithValues: Upgrade.allCases.map { ($0, 3) }), heroClass: heroClass ?? .knight), seed: 2)
    for _ in 0..<pictures where !quest.isOver {
        for _ in 0..<steps { quest.advance(by: step, controls: AutoPilot().controls(for: quest)) }
        try write(quest.painted(), notes: ["cues": quest.takeCues().map(\.rawValue)])
    }
default:
    var world = World(), demo = DemoShift(), options = RoomOptions()
    options.lighting = words.last == "day" ? .day : .night
    for _ in 0..<pictures {
        for _ in 0..<steps {
            for event in demo.advance(by: step) { world.hear(event) }
            world.advance(by: step)
        }
        try write(world.painted(options))
    }
}
