import BlobhausCore
import Foundation

func dump(_ frame: PictureFrame) {
    let letters = frame.letters.flatMap { [Float($0.code), Float($0.x), Float($0.y), Float($0.size), Float($0.opacity), Float(Int($0.color.red) << 16 | Int($0.color.green) << 8 | Int($0.color.blue))] }
    var header: [UInt32] = [0, UInt32(frame.sheet.columns), UInt32(frame.sheet.rows), UInt32(letters.count / 6)]
    var data = Data(bytes: &header, count: 16)
    frame.sheet.cells.withUnsafeBytes { data.append(contentsOf: $0) }
    letters.withUnsafeBytes { data.append(contentsOf: $0) }
    FileHandle.standardOutput.write(data)
}
let arguments = CommandLine.arguments
let seconds = Double(arguments[2])!, fps = Double(arguments[3])!
let heroClass = arguments.compactMap(HeroClass.init(rawValue:)).first ?? .knight
var quest = Quest(gear: Gear(levels: Dictionary(uniqueKeysWithValues: Upgrade.allCases.map { ($0, 3) }), heroClass: heroClass), seed: 2)
let start = Date(); var spent = 0.0
for _ in 0..<Int(seconds * fps) where !quest.isOver {
    for _ in 0..<Int(60 / fps) { quest.advance(by: 1 / 60, controls: AutoPilot().controls(for: quest)) }
    let before = Date(); let f = quest.painted(); spent += Date().timeIntervalSince(before)
    dump(f)
}
FileHandle.standardError.write(Data("\(spent / seconds / fps * 1000) ms a picture\n".utf8))
