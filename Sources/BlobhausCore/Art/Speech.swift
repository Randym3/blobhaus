/// The name tag and speech bubble above each blob.
enum Speech {
    static func paint(for blob: Blob, activity: Activity?, clock: Double, on canvas: inout AsciiCanvas) {
        let feet = blob.position.cell
        let aboveHead = feet.row - BlobArt.height
        let bubble = activity.flatMap { words(for: $0, blob: blob, beat: Int(clock * 2)) }
        center(blob.persona.name, blob.persona.color, on: &canvas, column: feet.column, row: aboveHead)
        if let bubble { center(bubble.text, bubble.color, on: &canvas, column: feet.column, row: aboveHead - 1) }
    }

    private static func words(for activity: Activity, blob: Blob, beat: Int) -> (text: String, color: Ink)? {
        if case .roach = blob.destination { return beat % 2 == 0 ? ("SWAT!", .alarm) : nil }
        if blob.isWalking { return nil }
        let dots = String(repeating: ".", count: beat % 3 + 1)
        switch activity {
        case .thinking: return (dots, .mist)
        case .coding: return nil
        case .running: return (">_" + dots, .mist)
        case .researching: return ("hmm" + dots, .mist)
        case .discussing: return (["\"bla bla\"", "\"hmm?\"", "\"ok ok\""][beat / 3 % 3], .chalk)
        case .askingYou: return (beat % 2 == 0 ? "[ ? ]" : "[ ! ]", .alarm)
        case .reportingBack: return ("\"done!\"", .leaf)
        case .resting: return (["z", "z Z", "z Z z"][beat % 3], .mist)
        }
    }

    private static func center(_ text: String, _ color: Ink, on canvas: inout AsciiCanvas, column: Int, row: Int) {
        canvas.write(text, color, column: column - text.count / 2, row: row)
    }
}
