/// A color, in the steps that a screen can show.
public struct Ink: Hashable, Sendable {
    public let red: UInt8
    public let green: UInt8
    public let blue: UInt8

    /// From a web color, such as 0xFF8AB8.
    init(_ hex: UInt32) {
        red = UInt8(hex >> 16 & 0xFF)
        green = UInt8(hex >> 8 & 0xFF)
        blue = UInt8(hex & 0xFF)
    }

    private init(red: Double, green: Double, blue: Double) {
        func step(_ channel: Double) -> UInt8 { UInt8(min(255, max(0, channel))) }
        self.red = step(red)
        self.green = step(green)
        self.blue = step(blue)
    }

    static let black = Ink(0x000000)
    static let white = Ink(0xFFFFFF)

    func dimmed(to brightness: Double) -> Ink {
        Ink(red: Double(red) * brightness, green: Double(green) * brightness, blue: Double(blue) * brightness)
    }

    /// `share` runs from 0, only this color, to 1, only the other one.
    func mixed(with other: Ink, _ share: Double) -> Ink {
        func mix(_ mine: UInt8, _ theirs: UInt8) -> Double { Double(mine) + (Double(theirs) - Double(mine)) * share }
        return Ink(red: mix(red, other.red), green: mix(green, other.green), blue: mix(blue, other.blue))
    }

    /// Adds colored light. Bright colors have less room left, so they change less.
    func lit(by light: Ink, _ strength: Double) -> Ink {
        func add(_ mine: UInt8, _ theirs: UInt8) -> Double {
            Double(mine) + Double(theirs) * strength * (1 - Double(mine) / 255)
        }
        return Ink(red: add(red, light.red), green: add(green, light.green), blue: add(blue, light.blue))
    }
}
