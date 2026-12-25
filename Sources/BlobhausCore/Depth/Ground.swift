import Foundation

/// The ground around the place where things happen, worked out once because it never changes.
final class GroundMap: @unchecked Sendable {
    private static let left: Float = -90, back: Float = -30, detail: Float = 2.5
    private static let columns = 825, rows = 340

    /// Red, green, blue, and how far from the water it is.
    private let spots: UnsafeMutableBufferPointer<SIMD4<Float>>

    init(_ ground: Ground) {
        spots = .allocate(capacity: Self.rows * Self.columns)
        for index in 0..<Self.rows * Self.columns {
            let x = Self.left + Float(index % Self.columns) / Self.detail, z = Self.back + Float(index / Self.columns) / Self.detail
            (spots.baseAddress! + index).initialize(to: SIMD4(ground.color(x, z, share: min(1, max(0, (125 - z) / 420))), ground.shore(x, z)))
        }
    }

    deinit { spots.deallocate() }

    @inline(__always)
    func spot(_ x: Float, _ z: Float) -> SIMD4<Float>? {
        let column = Int((x - Self.left) * Self.detail), row = Int((z - Self.back) * Self.detail)
        guard column >= 0, column < Self.columns, row >= 0, row < Self.rows else { return nil }
        return spots[row * Self.columns + column]
    }
}

/// What you walk on, and the water in it. The ground is flat, and its height is 0.
struct Ground: Sendable {
    enum Kind: Sendable { case soil, planks, stone }

    /// Shallow water, or something hotter.
    struct Water: Sendable {
        let middle: Vector
        let halfWidth: Float, halfDepth: Float
        /// Bays and tongues, so it doesn't look like a plate.
        var seed: Float = 0

        /// Below 1 is wet. The shore is where it is 1.
        @inline(__always)
        func shore(_ x: Float, _ z: Float) -> Float {
            let across = (x - middle.x) / halfWidth, near = (z - middle.z) / halfDepth
            let away = across * across + near * near
            // Too far away for its bays to matter.
            guard away < 1.9 else { return 2 }
            return away.squareRoot() + (Noise.smooth(x * 0.16 + seed, z * 0.2) - 0.5) * 0.3
        }
    }

    let kind: Kind
    /// Up close, and at the horizon.
    let near: Glow, far: Glow
    var waters: [Water] = []
    var waterColor = Glow(0.1, 0.17, 0.26)
    /// Everything behind this line is a lake that goes on to the horizon.
    var lakeEdge: Float = -.infinity
    /// 0 is water. Lava gives off light of its own.
    var heat: Float = 0
    /// Past this it isn't ground any more. For rooms.
    var backEdge: Float = -.infinity
    /// Rooms end on both sides, too.
    var sides: ClosedRange<Float> = -.infinity ... .infinity
    /// Set for ground that is looked at again and again.
    private(set) var map: GroundMap?
    /// Everything is water, except for what is solid.
    var isSea = false

    mutating func remember() { map = GroundMap(self) }

    /// Below 1 is wet, whichever water it is.
    @inline(__always)
    func shore(_ x: Float, _ z: Float) -> Float {
        if isSea || z < lakeEdge - 45 { return 0 }
        var shore: Float = 9
        for water in waters { shore = min(shore, water.shore(x, z)) }
        if z < lakeEdge + 9 {
            let line = lakeEdge + (Noise.smooth(x * 0.045, 3) - 0.5) * 11 + (Noise.smooth(x * 0.21, 8) - 0.5) * 3
            shore = min(shore, max(0, 1 + (z - line) / 34))
        }
        return shore
    }

    /// The color of a dry spot in plain light.
    @inline(__always)
    func color(_ x: Float, _ z: Float, share: Float) -> Glow {
        let base = near * (1 - share) + far * share
        switch kind {
        case .soil:
            let patches = Noise.smooth(x * 0.075, z * 0.09), grain = Noise.smooth(x * 0.42, z * 0.3)
            let speck = Noise.smooth(x * 1.3, z * 0.9)
            return base * (0.03 + patches * patches * 0.5 + grain * grain * 0.3 + speck * speck * speck * 0.6)
        case .planks:
            guard sides.contains(x) else { return .zero }
            let board = (z / 5.6).rounded(.down), shift = Noise.smooth(board * 7.7, 3) * 40, piece = ((x + shift) / 26).rounded(.down)
            let seam = min(z / 5.6 - board, ((x + shift) / 26 - piece) * 4.6)
            return base * (0.72 + Noise.smooth(board * 3.3, piece * 5.1) * 0.45 + Noise.smooth(x * 0.12 + board * 9, z * 1.1) * 0.12) * (seam < 0.07 ? 0.35 : 1)
        case .stone:
            let row = (z / 9).rounded(.down), shifted = x / 14 + (Int(row) & 1 == 0 ? 0 : 0.5), column = shifted.rounded(.down)
            let seam = min(z / 9 - row, (shifted - column) * 1.5)
            return base * (0.7 + Noise.smooth(row * 3.7, column * 5.3) * 0.5) * (seam < 0.06 ? 0.4 : 1)
        }
    }
}
