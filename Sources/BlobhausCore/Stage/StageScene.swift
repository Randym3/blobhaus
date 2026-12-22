/// One frame, ready to put on screen: pictures from back to front, then text on top.
public struct StageScene: Sendable {
    public static let width = 1200.0
    public static let height = 840.0

    public internal(set) var pictures: [Picture] = []
    public internal(set) var captions: [Caption] = []
}

/// The room comes in a dark and a light version.
public enum Lighting: String, Sendable {
    case night, day
}

public struct StageOptions: Equatable, Sendable {
    public var lighting = Lighting.night
    public var showsNames = true
    public var showsCode = true
    /// This agent's blob gets an arrow above it.
    public var highlighted: AgentID?

    public init() {}
}

/// A picture from Resources/Art.
public struct Picture: Equatable, Sendable {
    public let name: String
    /// Where the picture's anchor goes. The anchor of a character is the middle of its feet.
    public var place: StagePoint
    /// Stretches the picture around its anchor.
    public var stretch = Stretch()
    public var opacity = 1.0

    public struct Stretch: Equatable, Sendable {
        public var across = 1.0
        public var up = 1.0
    }
}

public struct Caption: Equatable, Sendable {
    public enum Style: String, Sendable {
        case plain
        /// Shines like a screen.
        case glowing
        /// On a dark label.
        case tag
        /// In a speech bubble.
        case bubble
    }
    public enum Alignment: String, Sendable {
        case leading, center
    }

    public let text: String
    public let color: Ink
    /// The left or the middle of the text, halfway up.
    public let place: StagePoint
    public var size = 11.0
    public var style = Style.plain
    public var alignment = Alignment.center
    public var opacity = 1.0
}
