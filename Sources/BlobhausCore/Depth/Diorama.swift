import Foundation

/// A small world, ready to be looked at: what stands in it, the ground, the light, and the sky.
struct Diorama: Sendable {
    /// Soft darkness on the ground under something.
    struct Shade: Sendable {
        let middle: Vector
        let halfWidth: Float, halfDepth: Float
        let strength: Float
    }

    /// A light that is close by, like a fire or the flash of a gun.
    struct Lamp: Sendable {
        let place: Vector
        let color: Glow
        /// How far away it is half as strong.
        let reach: Float
        let strength: Float
    }

    /// A few characters that hang in the world. They are as big as every other character, however far away they are.
    struct Writing: Sendable {
        let place: Vector
        let letters: [UInt8]
        let color: Glow
        /// Stands in front of everything.
        var isOnTop = false
    }

    /// Where the moon is.
    static let moon = Vector(-0.52, 0.72, 0.46).normalized

    var eye: Eye
    var sky: Sky?
    var ground: Ground?
    var solids: [Solid] = []
    var shades: [Shade] = []
    var lamps: [Lamp] = []
    var writings: [Writing] = []
    var clock = 0.0
    /// How bright the light on the mountain is right now, from 0 to 1.
    var beacon = 0.0
    /// The sky moves a little when you walk.
    var skyShift = 0.0
    var moonlight: Float = 0.95
    /// Light from everywhere.
    var dusk: Float = 0.2
    /// Things far away turn into this.
    var haze = Glow(0.1, 0.12, 0.18)
    var hazeStart: Float = 110, hazeLength: Float = 260

    init(eye: Eye) { self.eye = eye }

    mutating func add(_ model: Model, at spot: Vector, facing heading: Heading = Heading(0, 1), size: Double = 1, stretch: Double = 1, lean: Double = 0) {
        solids += model.solids.map { $0.moved(to: spot, turned: heading, size: Float(size), stretch: Float(stretch), lean: Float(lean)) }
        for label in model.labels {
            write(label.text, at: spot + label.spot.turned(toward: heading) * Float(size), label.color, isOnTop: label.isOnTop)
        }
    }

    /// Falls away from the moon, and gets lighter the higher something floats.
    mutating func shade(at spot: Vector, halfWidth: Double, halfDepth: Double? = nil, strength: Double = 0.75) {
        let up = spot.y, moon = Self.moon
        let middle = Vector(spot.x - moon.x / moon.y * up + Float(halfWidth) * 0.22, 0, spot.z - moon.z / moon.y * up - Float(halfWidth) * 0.12)
        shades.append(Shade(middle: middle, halfWidth: Float(halfWidth) * 1.25, halfDepth: Float(halfDepth ?? halfWidth * 0.95), strength: Float(strength) / (1 + up * 0.07)))
    }

    mutating func lamp(at spot: Vector, _ color: Ink, reach: Double, _ strength: Double = 1) {
        guard strength > 0.01 else { return }
        lamps.append(Lamp(place: spot, color: color.glow, reach: Float(reach), strength: Float(strength)))
    }

    /// Never inlined, because the optimizer of Swift 6.4 on the Mac crashes when it is.
    @inline(never)
    mutating func write(_ text: String, at spot: Vector, _ color: Ink, brightness: Double = 1, isOnTop: Bool = false) {
        writings.append(Writing(place: spot, letters: Array(text.utf8), color: color.glow * Float(brightness), isOnTop: isOnTop))
    }
}
