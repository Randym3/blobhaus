public struct Ink: Hashable, Sendable {
    public let red: UInt8
    public let green: UInt8
    public let blue: UInt8

    init(_ red: UInt8, _ green: UInt8, _ blue: UInt8) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    func dimmed(to brightness: Double) -> Ink {
        func dim(_ channel: UInt8) -> UInt8 { UInt8(Double(channel) * brightness) }
        return Ink(dim(red), dim(green), dim(blue))
    }
}

extension Ink {
    public static let night = Ink(17, 16, 27)

    static let chalk = Ink(236, 236, 244)
    static let mist = Ink(150, 152, 176)
    static let shadow = Ink(82, 82, 110)
    static let floorboard = Ink(46, 45, 66)
    static let wall = Ink(98, 92, 138)
    static let brick = Ink(52, 47, 78)
    static let neon = Ink(255, 96, 170)
    static let wood = Ink(196, 140, 88)
    static let darkWood = Ink(138, 94, 60)
    static let metal = Ink(136, 144, 170)
    static let leaf = Ink(104, 196, 116)
    static let terracotta = Ink(206, 112, 78)
    static let couch = Ink(98, 126, 214)
    static let rug = Ink(98, 60, 104)
    static let coffee = Ink(222, 178, 120)
    static let moonlight = Ink(250, 236, 170)
    static let roach = Ink(198, 92, 42)
    static let roachLegs = Ink(140, 66, 36)
    static let splat = Ink(170, 220, 70)
    static let alarm = Ink(255, 214, 90)
}
