import Foundation

/// Letters, shaded shapes, lines, and light that can stand anywhere, not only in the cells of a grid.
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
        /// From 0, invisible, to 1, solid.
        public let opacity: Double
    }

    /// The edge of a shape, or the path of a line.
    public struct Outline: Sendable {
        public let points: [Position]
        /// Smooth outlines curve past their points instead of turning a corner at each.
        public let isSmooth: Bool
    }

    /// One color on the way from the start of a fade to its end.
    public struct Stop: Hashable, Sendable {
        public let color: Ink
        public let opacity: Double
        /// From 0, the start, to 1, the end.
        public let share: Double

        public init(color: Ink, opacity: Double, share: Double) {
            self.color = color
            self.opacity = opacity
            self.share = share
        }
    }

    public enum Fill: Sendable {
        case flat(Ink, opacity: Double)
        case fade([Stop], from: Position, to: Position)
        /// Rings around `middle`. The radius is in columns, and `squash` is height divided by width.
        case round([Stop], middle: Position, radius: Double, squash: Double)
    }

    /// Painted in order, so later marks cover earlier ones.
    public enum Mark: Sendable {
        case letters([Letter])
        /// Any number of shapes that share one fill, because one big path is quicker than many small ones.
        case shapes([Outline], Fill)
        /// The width is in columns.
        case lines([Outline], width: Double, color: Ink, opacity: Double, isClosed: Bool)
        /// Light, or a soft shadow, that fades out toward `radius`, in columns.
        case glow(middle: Position, radius: Double, squash: Double, color: Ink, strength: Double)
        /// A part that looks the same in every frame, so it is drawn once and then only copied. The same name must always mean the same picture.
        /// The background of a stamp is see-through.
        case stamp(name: String, corner: Position, Picture)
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
            switch mark {
            case .letters(let letters): return count + letters.count
            case .stamp(_, _, let picture): return count + picture.letterCount
            case .shapes, .lines, .glow: return count
            }
        }
    }

    /// Everything that is written, without spaces.
    var words: String {
        marks.map { mark -> String in
            switch mark {
            case .letters(let letters): return String(decoding: letters.map(\.code), as: UTF8.self)
            case .stamp(_, _, let picture): return picture.words
            case .shapes, .lines, .glow: return ""
            }
        }.joined()
    }

    /// Letters in a row share one mark, which makes them quick to draw.
    mutating func add(_ mark: Mark) {
        guard case .letters(let letters) = mark else { return marks.append(mark) }
        guard !letters.isEmpty else { return }
        guard case .letters(var earlier)? = marks.last else { return marks.append(mark) }
        marks.removeLast()
        earlier += letters
        marks.append(.letters(earlier))
    }
}

/// One moment on screen: a still backdrop that slides, and everything that moves on top of it.
public struct PictureFrame: Sendable {
    /// Can be bigger than the screen. Stays the same for as long as `backdropName` does, so it only has to be drawn once.
    /// That is where the depth comes from for free: hills, slabs, and shadows on the ground cost nothing after the first picture.
    public let backdrop: Picture
    public let backdropName: String
    /// Where the backdrop's top left corner is on screen, in cells, and how much it is enlarged.
    public let offset: Position
    public let zoom: Double
    public let front: Picture
}
