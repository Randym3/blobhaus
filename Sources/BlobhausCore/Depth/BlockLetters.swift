import Foundation

/// Words that stand in the world as heavy blocks, with a front, sides, and a reflection if there is water.
enum BlockLetters {
    /// Five squares wide and five high.
    private static let shapes: [Character: [String]] = [
        "A": [" ### ", "#   #", "#####", "#   #", "#   #"],
        "B": ["#### ", "#   #", "#### ", "#   #", "#### "],
        "H": ["#   #", "#   #", "#####", "#   #", "#   #"],
        "L": ["#    ", "#    ", "#    ", "#    ", "#####"],
        "O": [" ### ", "#   #", "#   #", "#   #", " ### "],
        "S": [" ####", "#    ", " ### ", "    #", "#### "],
        "U": ["#   #", "#   #", "#   #", "#   #", " ### "],
    ]

    /// Standing on the ground, with `x` 0 in the middle. `size` is the side of one square.
    static func model(_ word: String, size: Double, _ material: Material) -> Model {
        var model = Model()
        let start = -(Double(word.count) * 6 - 1) / 2
        for (index, letter) in word.enumerated() {
            for (row, line) in (shapes[letter] ?? []).enumerated() {
                let left = start + Double(index) * 6, up = (4.5 - Double(row)) * size
                // Squares next to each other are one block, so there are no seams.
                for run in runs(in: Array(line)) {
                    model.block((left + Double(run.lowerBound + run.upperBound) / 2) * size, up, 0, Double(run.count) / 2 * size, size / 2, size * 0.8, material)
                }
            }
        }
        return model
    }

    private static func runs(in line: [Character]) -> [Range<Int>] {
        var runs: [Range<Int>] = [], start: Int?
        for (index, square) in (line + [" "]).enumerated() {
            if square == "#" { start = start ?? index } else if let first = start {
                runs.append(first..<index)
                start = nil
            }
        }
        return runs
    }
}
