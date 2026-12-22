public struct Ink: Hashable, Sendable {
    public let red: UInt8
    public let green: UInt8
    public let blue: UInt8

    init(_ red: UInt8, _ green: UInt8, _ blue: UInt8) {
        self.red = red
        self.green = green
        self.blue = blue
    }
}

extension Ink {
    /// The color around the room.
    public static func backdrop(_ lighting: Lighting) -> Ink {
        lighting == .night ? Ink(7, 13, 14) : Ink(226, 235, 231)
    }

    static let chalk = Ink(232, 246, 240)
    static let mist = Ink(134, 168, 158)
    static let mint = Ink(93, 255, 192)
    static let pine = Ink(10, 112, 84)
    static let deepTeal = Ink(12, 74, 92)
    static let alarm = Ink(255, 178, 84)
}
