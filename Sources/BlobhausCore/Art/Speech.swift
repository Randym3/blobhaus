import Foundation

/// The name tag and speech bubble above each blob.
struct Speech {
    let blob: Blob
    let activity: Activity?
    let clock: Double

    /// `head` is the spot right above it, in cells of the screen.
    func paint(above head: Position, showsName: Bool, isHighlighted: Bool, with pen: inout Pen) {
        var y = head.y - 0.7
        if showsName || isHighlighted {
            pen.writeClearly(blob.persona.name, x: head.x, y: y, size: 1.05, blob.persona.color)
            y -= 1.5
        }
        if let words {
            let isAlarm = words.color == pen.tone.fire
            pen.writeClearly(isAlarm ? "( \(words.text) )" : words.text, x: head.x, y: y, size: 1.15, words.color)
            y -= 1.6
        }
        if isHighlighted {
            let hop = abs(sin(clock * 4)) * 0.8
            for (row, line) in ["|||", "\\ /", "V"].enumerated() { pen.write(line, x: head.x, y: y - 1.8 + Double(row) * 0.85 - hop, size: 1.3, pen.tone.fire) }
        }
    }

    private var beat: Int { Int(clock * 2) }

    private var words: (text: String, color: Ink)? {
        let tone = Tone.night, quiet = tone.gray(0.75)
        if case .roach = blob.destination { return beat % 4 < 2 ? ("SWAT!", tone.fire) : nil }
        if blob.isWalking { return nil }
        let dots = String(repeating: ".", count: beat % 3 + 1)
        switch activity {
        case .thinking: return (dots, quiet)
        case .coding, nil: return nil
        case .running: return (">_" + dots, quiet)
        case .researching: return ("hmm" + dots, quiet)
        case .discussing: return (["\"bla bla\"", "\"hmm?\"", "\"ok ok\""][beat / 3 % 3], tone.gray(1))
        case .askingYou: return (beat % 2 == 0 ? "?" : "!", tone.fire)
        case .reportingBack: return ("\"done!\"", tone.good)
        case .resting: return (["z", "z Z", "z Z z"][beat % 3], quiet)
        }
    }
}
