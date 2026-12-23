import Foundation

/// Letters that can stand anywhere, not only in the cells of a grid. That is what lets things glide.
/// Measured in cells: `x` in columns, `y` in rows, and a row is twice as tall as a column is wide.
public struct Picture: Sendable {
    public struct Letter: Sendable {
        /// An ASCII code.
        public let code: UInt8
        /// The middle of the letter.
        public let x: Double
        public let y: Double
        /// 1 fills a cell.
        public let size: Double
        public let color: Ink
    }

    /// Painted in order, so later marks cover earlier ones.
    public enum Mark: Sendable {
        case letters([Letter])
        /// A shape filled with one color. It hides what is behind a body.
        case shape(corners: [Position], fill: Ink)
        /// Light that fades out toward `radius`, in columns.
        case glow(middle: Position, radius: Double, color: Ink, strength: Double)
    }

    public let columns: Double
    public let rows: Double
    public let background: Ink
    public private(set) var marks: [Mark] = []

    init(columns: Double, rows: Double, background: Ink) {
        self.columns = columns
        self.rows = rows
        self.background = background
    }

    public var letterCount: Int {
        marks.reduce(0) { count, mark in
            if case .letters(let letters) = mark { return count + letters.count }
            return count
        }
    }

    /// Letters in a row share one mark, which makes them quick to draw.
    mutating func add(_ letters: [Letter]) {
        guard !letters.isEmpty else { return }
        guard case .letters(var earlier)? = marks.last else { return marks.append(.letters(letters)) }
        marks.removeLast()
        earlier += letters
        marks.append(.letters(earlier))
    }

    mutating func add(_ mark: Mark) { marks.append(mark) }
}

/// One picture of the game: a still backdrop that slides, and everything that moves on top of it.
public struct QuestFrame: Sendable {
    /// Bigger than the screen. Stays the same for as long as `backdropName` does, so it only has to be drawn once.
    public let backdrop: Picture
    public let backdropName: String
    /// Where the backdrop's top left corner is on screen, in cells, and how much it is enlarged.
    public let offset: Position
    public let zoom: Double
    public let front: Picture
}
