import Foundation

/// A page of characters in rows, each with a color of its own. This is what a diorama looks like in the end.
public struct Sheet: Sendable {
    /// Fits the shape of the screen, and keeps the characters big enough to tell apart. Change it with `useBiggerCharacters`, before the first picture.
    private(set) nonisolated(unsafe) static var usualColumns = 240, usualRows = 80

    /// For the small screens of phones, where 240 characters in a row would turn into dust. It is also less work.
    public static func useBiggerCharacters() { (usualColumns, usualRows) = (180, 60) }

    public let columns: Int, rows: Int
    /// Row by row. The code of the character, then red, green, and blue, in 8 bits each. 0 is empty.
    public private(set) var cells: [UInt32]

    init(columns: Int = Sheet.usualColumns, rows: Int = Sheet.usualRows) {
        (self.columns, self.rows) = (columns, rows)
        cells = Array(repeating: 0, count: columns * rows)
    }

    init(columns: Int, rows: Int, cells: [UInt32]) {
        (self.columns, self.rows, self.cells) = (columns, rows, cells)
    }

    /// Dims a part of the page, so that words on top of it can be read. Measured in cells of the floor plan.
    mutating func dim(left: Double, top: Double, right: Double, bottom: Double, to share: Double) {
        let across = Double(columns) / Eye.columns, down = Double(rows) / Eye.rows
        let first = max(0, Int((left * across).rounded())), last = min(columns, Int((right * across).rounded()))
        guard first < last else { return }
        for row in max(0, Int((top * down).rounded()))..<max(0, min(rows, Int((bottom * down).rounded()))) {
            for column in first..<last { cells[row * columns + column] = Self.dimmed(cells[row * columns + column], to: share) }
        }
    }

    /// The whole page, for fading in and out.
    mutating func dim(to share: Double) { dim(left: 0, top: 0, right: Eye.columns, bottom: Eye.rows, to: share) }

    private static func dimmed(_ cell: UInt32, to share: Double) -> UInt32 {
        guard share > 0.02 else { return 0 }
        func part(_ shift: UInt32) -> UInt32 { UInt32(Double(cell >> shift & 0xFF) * share) << shift }
        return cell & 0xFF00_0000 | part(16) | part(8) | part(0)
    }

    static func cell(_ code: UInt8, _ color: Glow) -> UInt32 {
        func part(_ value: Float) -> UInt32 { UInt32(max(0, min(255, value * 255))) }
        return UInt32(code) << 24 | part(color.x) << 16 | part(color.y) << 8 | part(color.z)
    }
}
