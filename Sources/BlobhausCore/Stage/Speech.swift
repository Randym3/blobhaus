import Foundation

/// The name tag and speech bubble above a blob.
struct Speech {
    let blob: Blob
    let activity: Activity?
    let clock: Double

    func captions(showsName: Bool, isHighlighted: Bool) -> [Caption] {
        var captions: [Caption] = []
        var place = Projection.point(of: blob.position, height: blob.height).moved(up: 74)
        if showsName || isHighlighted {
            captions.append(Caption(text: blob.persona.name, color: blob.persona.color, place: place, size: 10, style: .tag))
            place = place.moved(up: 21)
        }
        if let words {
            captions.append(Caption(text: words.text, color: words.color, place: place, style: .bubble))
            place = place.moved(up: 21)
        }
        if isHighlighted {
            captions.append(Caption(text: "▼", color: .alarm, place: place.moved(up: abs(sin(clock * 4)) * 6), size: 16, style: .glowing))
        }
        return captions
    }

    private var words: (text: String, color: Ink)? {
        let beat = Int(clock * 2)
        if case .roach = blob.destination { return beat % 4 < 2 ? ("SWAT!", .alarm) : nil }
        if blob.isWalking { return nil }
        let dots = String(repeating: ".", count: beat % 3 + 1)
        switch activity {
        case .thinking: return (dots, .mist)
        case .coding, nil: return nil
        case .running: return (">_" + dots, .mint)
        case .researching: return ("hmm" + dots, .mist)
        case .discussing: return (["bla bla", "hmm?", "ok ok"][beat / 3 % 3], .chalk)
        case .askingYou: return (beat % 2 == 0 ? "?" : "!", .alarm)
        case .reportingBack: return ("done!", .mint)
        case .resting: return (["z", "z Z", "z Z z"][beat % 3], .mist)
        }
    }
}
