import Foundation

/// A place on the stage, in points. The top left corner is 0, 0.
public struct StagePoint: Equatable, Sendable {
    public var x: Double
    public var y: Double

    func moved(right: Double = 0, up: Double = 0) -> StagePoint { StagePoint(x: x + right, y: y - up) }
}

/// The camera that looks down into the room. Tools/art/studio.py renders the pictures with the same numbers.
enum Projection {
    static let pointsPerMeter = 60.0
    private static let backCorner = StagePoint(x: 540, y: 176)
    private static let tilt = 34.0 * .pi / 180

    static func point(of position: Position, height: Double = 0) -> StagePoint {
        let right = (position.x - position.y) * 0.5.squareRoot()
        let down = (position.x + position.y) * 0.5.squareRoot() * sin(tilt) - height * cos(tilt)
        return StagePoint(x: backCorner.x + right * pointsPerMeter, y: backCorner.y + down * pointsPerMeter)
    }

    /// Things with more depth are closer to the viewer and cover the rest.
    static func depth(of position: Position) -> Double { position.x + position.y }
}
