/// The name tag and speech bubble above each blob.
struct Speech {
    let blob: Blob
    let activity: Activity?
    let clock: Double
    let palette: Palette

    func paint(showsName: Bool, isHighlighted: Bool, on canvas: inout AsciiCanvas) {
        let column = blob.position.cell.column
        var row = blob.position.cell.row - BlobArt.height
        if showsName || isHighlighted {
            center(" \(blob.persona.name) ", nameColor, on: palette.label, canvas: &canvas, column: column, row: row)
            row -= 1
        }
        if let words {
            center(" \(words.text) ", palette.label, on: words.color, canvas: &canvas, column: column, row: row)
            row -= 1
        }
        if isHighlighted {
            center("\\ /", palette.alarm, on: nil, canvas: &canvas, column: column, row: row - 1 - beat % 2)
            center("V", palette.alarm, on: nil, canvas: &canvas, column: column, row: row - beat % 2)
        }
    }

    private var beat: Int { Int(clock * 2) }

    /// Pastel names would vanish on the light label.
    private var nameColor: Ink {
        palette.glow < 1 ? blob.persona.color.mixed(with: Ink(0x24124A), 0.55) : blob.persona.color
    }

    private var words: (text: String, color: Ink)? {
        if case .roach = blob.destination { return beat % 4 < 2 ? ("SWAT!", palette.alarm) : nil }
        if blob.isWalking { return nil }
        let dots = String(repeating: ".", count: beat % 3 + 1)
        switch activity {
        case .thinking: return (dots, palette.quietText)
        case .coding, nil: return nil
        case .running: return (">_" + dots, palette.good)
        case .researching: return ("hmm" + dots, palette.quietText)
        case .discussing: return (["bla bla", "hmm?", "ok ok"][beat / 3 % 3], palette.text)
        case .askingYou: return (beat % 2 == 0 ? "?" : "!", palette.alarm)
        case .reportingBack: return ("done!", palette.good)
        case .resting: return (["z", "z Z", "z Z z"][beat % 3], palette.quietText)
        }
    }

    private func center(_ text: String, _ color: Ink, on fill: Ink?, canvas: inout AsciiCanvas, column: Int, row: Int) {
        canvas.write(text, color, on: fill, column: column - text.count / 2, row: row)
    }
}
