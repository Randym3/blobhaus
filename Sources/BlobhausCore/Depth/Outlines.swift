import Foundation

/// Finds the lines that somebody with a pencil would draw: where one thing ends in front of another, and where a surface has a corner.
/// Everything between the lines stays empty.
extension Exposure {
    /// How a spot of the picture is drawn.
    enum Mark: UInt8 { case nothing, line, full }

    private enum Kind { case solid, ground, water, sky }

    @inline(__always)
    private static func kind(of owner: Int32) -> Kind {
        if owner >= 0 { return .solid }
        return owner == ground ? .ground : (owner == sky ? .sky : .water)
    }

    /// Goes over the whole picture once. What shines, like eyes and fire, is marked as full already and stays that way.
    func findOutlines() {
        for row in 0..<height {
            for column in 0..<width {
                let index = row * width + column
                guard marks[index] != .full else { continue }
                let isLine = (column + 1 < width && isEdge(index, index + 1, isAfter: true)) || (row + 1 < height && isEdge(index, index + width, isAfter: true))
                    || (column > 0 && isEdge(index, index - 1, isAfter: false)) || (row > 0 && isEdge(index, index - width, isAfter: false))
                marks[index] = isLine ? .line : .nothing
            }
        }
    }

    /// Whether the line between two spots belongs to the first one. The one in front gets it, so no line is drawn twice.
    @inline(__always)
    private func isEdge(_ here: Int, _ there: Int, isAfter: Bool) -> Bool {
        let owner = owners[here], other = owners[there]
        if owner == Self.ground { return false }
        let surface = surfaces[here], next = surfaces[there], kind = Self.kind(of: owner), otherKind = Self.kind(of: other)
        guard kind == otherKind else { return kind == .solid || (kind == .water && otherKind == .ground) }
        // Mountains and hills know how far away they are, and so does their reflection.
        if owner == other, kind != .solid, owner > Self.firstReflection { return next.w > surface.w * 1.28 }
        let jump = next.w - surface.w
        if abs(jump) > 0.5 + surface.w * 0.006 { return jump > 0 && (owner != other || jump > 2) }
        // They touch. Only a corner counts, and it belongs to whichever comes first.
        let turn = surface.x * next.x + surface.y * next.y + surface.z * next.z
        return isAfter && turn < (owner == other ? 0.6 : 0.8)
    }
}
