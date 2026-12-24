import Foundation

/// The name tag and speech bubble above each blob.
struct Speech {
    let blob: Blob
    let activity: Activity?
    let clock: Double
    let palette: Palette

    func paint(showsName: Bool, isHighlighted: Bool, with brush: inout Brush) {
        let x = blob.position.feet.x
        var y = blob.position.feet.y - BlobArt.height - 0.9
        if showsName || isHighlighted {
            brush.writeBold(blob.persona.name, x: x, y: y, size: 1.1, palette.name(blob.persona), on: palette.halo)
            y -= 1.5
        }
        if let words {
            paintBubble(words.text, words.color, x: x, y: y - 0.4, with: &brush)
            y -= 2.4
        }
        if isHighlighted {
            brush.figure(at: Position(x: x, y: y + 0.4), up: abs(sin(clock * 4)) * 1.6) { figure in
                figure.shape([(0, 0), (2.4, 2.3), (1, 2.3), (1, 4.2), (-1, 4.2), (-1, 2.3), (-2.4, 2.3)], .solid(palette.alarm), weight: 0.35)
            }
        }
    }

    /// A rounded bubble with a tail that points down.
    private func paintBubble(_ text: String, _ color: Ink, x: Double, y: Double, with brush: inout Brush) {
        let half = Double(max(3, text.count)) * 0.55 + 1.2, tall = 0.95, isAlarm = color == palette.alarm
        let paper = brush.tone.panel.lit(0.06), edge = isAlarm ? color : palette.quiet
        let outline = [
            (x - half + 0.8, y - tall), (x + half - 0.8, y - tall), (x + half, y - tall + 0.4), (x + half, y + tall - 0.4), (x + half - 0.8, y + tall),
            (x + 1, y + tall), (x, y + tall + 0.6), (x - 0.6, y + tall), (x - half + 0.8, y + tall), (x - half, y + tall - 0.4), (x - half, y - tall + 0.4),
        ]
        if isAlarm { brush.glow(x: x, y: y, radius: 9, color, 0.4) }
        brush.shape(outline.map { ($0.0 + 0.3, $0.1 + 0.3) }, .flat(brush.tone.shadow, 0.4))
        brush.line(outline, isClosed: true, width: 0.7, edge)
        brush.shape(outline, .down(paper.lit(0.06), paper))
        brush.write(text, x: x, y: y, size: 1.1, color)
    }

    private var beat: Int { Int(clock * 2) }

    private var words: (text: String, color: Ink)? {
        if case .roach = blob.destination { return beat % 4 < 2 ? ("SWAT!", palette.alarm) : nil }
        if blob.isWalking { return nil }
        let dots = String(repeating: ".", count: beat % 3 + 1)
        switch activity {
        case .thinking: return (dots, palette.line)
        case .coding, nil: return nil
        case .running: return (">_" + dots, palette.line)
        case .researching: return ("hmm" + dots, palette.line)
        case .discussing: return (["\"bla bla\"", "\"hmm?\"", "\"ok ok\""][beat / 3 % 3], palette.strong)
        case .askingYou: return (beat % 2 == 0 ? "?" : "!", palette.alarm)
        case .reportingBack: return ("\"done!\"", palette.good)
        case .resting: return (["z", "z Z", "z Z z"][beat % 3], palette.line)
        }
    }
}
