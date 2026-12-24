/// A part of the screen, in cells.
public struct CellArea: Equatable, Sendable {
    public let left: Double, top: Double, right: Double, bottom: Double
}

extension PictureFrame {
    /// The areas to draw again to get from an earlier moment to this one. Nil means everything, for example because the camera moved.
    /// Only the front can change, so it is enough to look at where its marks are now and where they were.
    public func changes(since earlier: PictureFrame) -> [CellArea]? {
        guard backdropName == earlier.backdropName, offset == earlier.offset, zoom == earlier.zoom,
              front.columns == earlier.front.columns, front.rows == earlier.front.rows else { return nil }
        var tiles = Tiles(columns: front.columns, rows: front.rows)
        for mark in earlier.front.marks + front.marks { tiles.add(mark) }
        return tiles.areas
    }
}

/// The screen cut into a coarse grid. Remembers which tiles were touched.
private struct Tiles {
    private static let width = 6.0, height = 3.0
    /// For soft edges and the parts of letters that stick out.
    private static let margin = 0.5

    private let across: Int, down: Int
    private var isTouched: [Bool]

    init(columns: Double, rows: Double) {
        across = Int((columns / Self.width).rounded(.up))
        down = Int((rows / Self.height).rounded(.up))
        isTouched = Array(repeating: false, count: across * down)
    }

    mutating func add(_ mark: Picture.Mark) {
        switch mark {
        case .letters(let letters):
            for letter in letters { touch(letter.x, letter.y, letter.x, letter.y, reach: letter.size) }
        case .shapes(let outlines, _):
            touch(outlines, reach: 0)
        case .lines(let outlines, let width, _, _, _):
            touch(outlines, reach: width / 2)
        case .glow(let middle, let radius, let squash, _, _):
            touch(middle.x, middle.y, middle.x, middle.y, reach: radius, squash: squash)
        case .stamp(_, let corner, let picture):
            touch(corner.x, corner.y, corner.x + picture.columns, corner.y + picture.rows, reach: 0)
        }
    }

    private mutating func touch(_ outlines: [Picture.Outline], reach: Double) {
        for outline in outlines {
            let edges = Paint.Bounds([outline])
            touch(edges.left, edges.top, edges.right, edges.bottom, reach: reach)
        }
    }

    private mutating func touch(_ left: Double, _ top: Double, _ right: Double, _ bottom: Double, reach: Double, squash: Double = 1) {
        let side = reach + Self.margin, upright = reach * squash / 2 + Self.margin
        guard left - side < Double(across) * Self.width, right + side > 0, top - upright < Double(down) * Self.height, bottom + upright > 0 else { return }
        let columns = max(0, Int((left - side) / Self.width))...min(across - 1, Int((right + side) / Self.width))
        for row in max(0, Int((top - upright) / Self.height))...min(down - 1, Int((bottom + upright) / Self.height)) {
            for column in columns { isTouched[row * across + column] = true }
        }
    }

    /// Touched tiles next to each other become one area.
    var areas: [CellArea] {
        var areas: [CellArea] = []
        for row in 0..<down {
            var start: Int?
            for column in 0...across {
                let isTouched = column < across && self.isTouched[row * across + column]
                if isTouched, start == nil { start = column }
                guard !isTouched, let first = start else { continue }
                areas.append(CellArea(left: Double(first) * Self.width, top: Double(row) * Self.height, right: Double(column) * Self.width, bottom: Double(row + 1) * Self.height))
                start = nil
            }
        }
        return areas
    }
}
