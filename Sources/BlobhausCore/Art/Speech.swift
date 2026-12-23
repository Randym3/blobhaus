/// The name tag and speech bubble above each blob.
struct Speech {
    let blob: Blob
    let activity: Activity?
    let clock: Double
    let palette: Palette

    func paint(showsName: Bool, isHighlighted: Bool, on canvas: inout AsciiCanvas) {
        let column = blob.position.cell.column
        var row = blob.position.cell.row - BlobArt.height - 1
        if showsName || isHighlighted {
            center(" \(blob.persona.name) ", palette.blob(blob.persona), canvas: &canvas, column: column, row: row)
            row -= 1
        }
        if let words {
            center(" \(words.text) ", words.color, canvas: &canvas, column: column, row: row)
            row -= 1
        }
        if isHighlighted {
            center("\\ /", palette.alarm, canvas: &canvas, column: column, row: row - 1 - beat % 2)
            center("V", palette.alarm, canvas: &canvas, column: column, row: row - beat % 2)
        }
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
        case .askingYou: return (beat % 2 == 0 ? "[ ? ]" : "[ ! ]", palette.alarm)
        case .reportingBack: return ("\"done!\"", palette.good)
        case .resting: return (["z", "z Z", "z Z z"][beat % 3], palette.line)
        }
    }

    private func center(_ text: String, _ color: Ink, canvas: inout AsciiCanvas, column: Int, row: Int) {
        canvas.write(text, color, column: column - text.count / 2, row: row)
    }
}
