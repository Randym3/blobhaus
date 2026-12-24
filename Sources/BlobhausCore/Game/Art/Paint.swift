import Foundation

/// How a shape is colored in. The light always comes from the top left.
enum Paint {
    case flat(Ink, Double = 1)
    /// From the top of the shape to its bottom.
    case down([Picture.Stop])
    /// From the left of the shape to its right.
    case across([Picture.Stop])
    /// A flat side of something solid: light at the top left, dark at the bottom right.
    case solid(Ink)
    /// Something round, with a bright spot and a dark side.
    case round(Ink)
    /// Rings from the middle of the shape to its edge.
    case rings([Picture.Stop])

    static func across(_ left: Ink, _ right: Ink) -> Paint { .across([.init(left), .init(right, at: 1)]) }
    static func down(_ top: Ink, _ bottom: Ink) -> Paint { .down([.init(top), .init(bottom, at: 1)]) }

    /// The same, but darker.
    func shaded(_ share: Double) -> Paint {
        guard share > 0 else { return self }
        func darker(_ stops: [Picture.Stop]) -> [Picture.Stop] { stops.map { .init($0.color.shaded(share), $0.opacity, at: $0.share) } }
        switch self {
        case .flat(let ink, let opacity): return .flat(ink.shaded(share), opacity)
        case .down(let stops): return .down(darker(stops))
        case .across(let stops): return .across(darker(stops))
        case .solid(let ink): return .solid(ink.shaded(share))
        case .round(let ink): return .round(ink.shaded(share))
        case .rings(let stops): return .rings(darker(stops))
        }
    }

    /// `flash` is what everything turns to for a moment, for example when hit.
    func fill(within edges: Bounds, opacity: Double, flash: Ink?) -> Picture.Fill {
        func lit(_ stops: [Picture.Stop]) -> [Picture.Stop] {
            stops.map { stop in .init(flash.map { stop.color.mixed(with: $0, 0.75) } ?? stop.color, stop.opacity * opacity, at: stop.share) }
        }
        let middle = edges.middle
        switch self {
        case .flat(let ink, let strength): return .flat(flash.map { ink.mixed(with: $0, 0.75) } ?? ink, opacity: strength * opacity)
        case .down(let stops): return .fade(lit(stops), from: Position(x: middle.x, y: edges.top), to: Position(x: middle.x, y: edges.bottom))
        case .across(let stops): return .fade(lit(stops), from: Position(x: edges.left, y: middle.y), to: Position(x: edges.right, y: middle.y))
        case .solid(let ink):
            let stops: [Picture.Stop] = [.init(ink.lit(0.22)), .init(ink, at: 0.4), .init(ink.shaded(0.5), at: 1)]
            // Steeper than the diagonal, because light falls down more than it goes sideways.
            let lean = min(edges.width, edges.height) * 0.25
            return .fade(lit(stops), from: Position(x: middle.x - lean, y: edges.top), to: Position(x: middle.x + lean, y: edges.bottom))
        case .round(let ink):
            let stops: [Picture.Stop] = [.init(ink.lit(0.5)), .init(ink.lit(0.08), at: 0.34), .init(ink.shaded(0.42), at: 0.72), .init(ink.shaded(0.72), at: 1)]
            let spot = Position(x: middle.x - edges.width * 0.16, y: middle.y - (edges.bottom - edges.top) * 0.24)
            return .round(lit(stops), middle: spot, radius: edges.width * 0.76, squash: edges.squash)
        case .rings(let stops): return .round(lit(stops), middle: middle, radius: edges.width / 2, squash: edges.squash)
        }
    }

    /// The smallest box around a shape, in cells.
    struct Bounds {
        var left = Double.infinity, top = Double.infinity, right = -Double.infinity, bottom = -Double.infinity

        init(_ outlines: [Picture.Outline]) {
            for outline in outlines {
                for point in outline.points {
                    left = min(left, point.x)
                    right = max(right, point.x)
                    top = min(top, point.y)
                    bottom = max(bottom, point.y)
                }
            }
        }

        var middle: Position { Position(x: (left + right) / 2, y: (top + bottom) / 2) }
        var width: Double { max(0.01, right - left) }
        /// In columns, like the width.
        var height: Double { max(0.01, (bottom - top) * 2) }
        var squash: Double { height / width }
    }
}

extension Picture.Stop {
    init(_ color: Ink, _ opacity: Double = 1, at share: Double = 0) { self.init(color: color, opacity: opacity, share: share) }
}

extension Ink {
    /// Closer to the warm white of a lamp.
    func lit(_ share: Double) -> Ink { mixed(with: Ink(0xFFF8EA), share) }
    /// Closer to the deep blue that shadows have at night.
    func shaded(_ share: Double) -> Ink { mixed(with: Ink(0x05060F), share) }
}
