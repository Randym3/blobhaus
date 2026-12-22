public struct Color: Hashable, Sendable {
    public let red: UInt8
    public let green: UInt8
    public let blue: UInt8

    init(_ red: UInt8, _ green: UInt8, _ blue: UInt8) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    func dimmed(to brightness: Double) -> Color {
        func dim(_ channel: UInt8) -> UInt8 { UInt8(Double(channel) * brightness) }
        return Color(dim(red), dim(green), dim(blue))
    }
}

extension Color {
    public static let night = Color(17, 16, 27)

    static let chalk = Color(236, 236, 244)
    static let mist = Color(150, 152, 176)
    static let shadow = Color(82, 82, 110)
    static let floorboard = Color(46, 45, 66)
    static let wall = Color(98, 92, 138)
    static let brick = Color(52, 47, 78)
    static let neon = Color(255, 96, 170)
    static let wood = Color(196, 140, 88)
    static let darkWood = Color(138, 94, 60)
    static let metal = Color(136, 144, 170)
    static let leaf = Color(104, 196, 116)
    static let terracotta = Color(206, 112, 78)
    static let couch = Color(98, 126, 214)
    static let rug = Color(98, 60, 104)
    static let coffee = Color(222, 178, 120)
    static let moonlight = Color(250, 236, 170)
    static let roach = Color(198, 92, 42)
    static let roachLegs = Color(140, 66, 36)
    static let splat = Color(170, 220, 70)
    static let alarm = Color(255, 214, 90)
}
