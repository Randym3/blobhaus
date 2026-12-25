import Foundation

/// What something is made of.
struct Material: Sendable {
    var color: Glow
    /// How much of the light it gives back.
    var brightness: Float
    /// The color along its edges, where it turns away from you. This is what tells the characters apart.
    var edge = Glow(repeating: 0)
    /// Light of its own, for eyes, fire, and screens.
    var shining: Float = 0
    /// A bright spot, for metal and glass.
    var polish: Float = 0
    /// Only the edge shows, like on a soap bubble.
    var isBubble = false
    /// Every other bit is missing, for ghosts and smoke.
    var isFaint = false
    /// Bark, rock, and leaves.
    var isRough = false
    /// Written across it, over and over.
    var word: Word?

    init(_ color: Ink, _ brightness: Float = 0.75, edge: Ink? = nil, shining: Float = 0, polish: Float = 0) {
        self.color = color.glow
        self.brightness = brightness
        self.edge = edge?.glow ?? .zero
        self.shining = shining
        self.polish = polish
    }

    static func light(_ color: Ink, _ strength: Float = 1) -> Material { Material(color, 0, shining: strength) }

    static func bubble(_ color: Ink, _ strength: Float = 1) -> Material {
        var material = Material(color, 0, shining: strength)
        material.isBubble = true
        return material
    }

    func with(word: Word?) -> Material {
        var material = self
        material.word = word
        return material
    }

    var rough: Material {
        var material = self
        material.isRough = true
        return material
    }

    var faint: Material {
        var material = self
        material.isFaint = true
        return material
    }
}

/// The words that bodies are made of.
enum Word: Int, CaseIterable, Sendable {
    case mochi, sudo, root, encrypted, zero

    static let letters: [[UInt8]] = allCases.map { Array($0.text.utf8) }

    private var text: String {
        switch self {
        case .mochi: return "mochi"
        case .sudo: return "sudo"
        case .root: return "rm-rf"
        case .encrypted: return "0x3F9A"
        case .zero: return "0day"
        }
    }
}

/// One simple body. Everything in the world is put together from these three shapes.
struct Solid: Sendable {
    enum Shape: Equatable, Sendable {
        case ball
        case block
        /// Upright, and `top` times as wide at the top as at the foot. 1 is a pillar and 0 a pointed hat.
        case cone(top: Float)
    }

    let shape: Shape
    var middle: Vector
    /// From the middle to the right side, to the top, and to the front.
    var right: Vector
    var up: Vector
    var front: Vector
    var material: Material

    /// The same thing upside down under the ground, which is what water shows.
    var mirrored: Solid {
        func flipped(_ vector: Vector) -> Vector { Vector(vector.x, -vector.y, vector.z) }
        var solid = self
        solid.middle = flipped(middle)
        solid.right = flipped(right)
        solid.up = flipped(up)
        solid.front = flipped(front)
        return solid
    }
}

/// A few solids that belong together, measured from the feet of whoever they are. It looks at you until it is turned.
struct Model: Sendable {
    /// Words that hang on it.
    struct Label: Sendable {
        let text: String
        let spot: Vector
        let color: Ink
        var isOnTop = false
    }

    private(set) var solids: [Solid] = []
    private(set) var labels: [Label] = []

    mutating func append(_ solid: Solid) { solids.append(solid) }

    mutating func write(_ text: String, _ x: Double, _ up: Double, _ near: Double, _ color: Ink, isOnTop: Bool = false) {
        labels.append(Label(text: text, spot: Vector(Float(x), Float(up), Float(near)), color: color, isOnTop: isOnTop))
    }

    /// White for a blink, when something hits it.
    var flashed: Model { changed { $0 = Material(.white, 0.9, shining: 0.45) } }
    var faint: Model { changed { $0 = $0.faint } }
    /// Everything keeps its shape but looks the same, like something made of light.
    func tinted(_ color: Ink, _ share: Float) -> Model {
        changed { material in
            material.color = material.color * (1 - share) + color.glow * share
            material.edge = color.glow
        }
    }

    private func changed(_ change: (inout Material) -> Void) -> Model {
        var model = self
        for index in model.solids.indices { change(&model.solids[index].material) }
        return model
    }

    mutating func ball(_ x: Double, _ up: Double, _ near: Double, _ radius: Double, _ material: Material) {
        ball(x, up, near, radius, radius, radius, material)
    }

    /// An egg, or anything else that is longer one way than the other.
    mutating func ball(_ x: Double, _ up: Double, _ near: Double, _ halfWidth: Double, _ halfHeight: Double, _ halfDepth: Double, lean: Double = 0, tip: Double = 0, _ material: Material) {
        add(.ball, x, up, near, halfWidth, halfHeight, halfDepth, lean, tip, 0, material)
    }

    mutating func block(_ x: Double, _ up: Double, _ near: Double, _ halfWidth: Double, _ halfHeight: Double, _ halfDepth: Double, lean: Double = 0, tip: Double = 0, turn: Double = 0, _ material: Material) {
        add(.block, x, up, near, halfWidth, halfHeight, halfDepth, lean, tip, turn, material)
    }

    /// `up` is the middle of its height.
    mutating func cone(_ x: Double, _ up: Double, _ near: Double, _ radius: Double, top: Double = 0, _ halfHeight: Double, lean: Double = 0, tip: Double = 0, _ material: Material) {
        add(.cone(top: Float(top)), x, up, near, radius, halfHeight, radius, lean, tip, 0, material)
    }

    /// From one spot to another, `width` thick at the start and `end` at the end.
    mutating func rod(_ from: Vector, _ to: Vector, _ width: Double, end: Double? = nil, _ material: Material) {
        let along = to - from, length = along.length
        guard length > 0.001 else { return }
        let up = along / length, helper = abs(up.y) < 0.9 ? Vector(0, 1, 0) : Vector(1, 0, 0)
        let right = up.cross(helper).normalized, front = right.cross(up), radius = Float(width / 2)
        solids.append(Solid(shape: .cone(top: Float((end ?? width) / width)), middle: (from + to) / 2, right: right * radius, up: along / 2, front: front * radius, material: material))
    }

    /// A rod with corners. Its joints are round.
    mutating func path(_ spots: [Vector], _ width: Double, _ material: Material) {
        for (from, to) in zip(spots, spots.dropFirst()) { rod(from, to, width, material) }
        for spot in spots.dropFirst().dropLast() { ball(Double(spot.x), Double(spot.y), Double(spot.z), width / 2, material) }
    }

    mutating func add(_ other: Model, at spot: Vector = .zero, turned heading: Heading = Heading(0, 1), size: Double = 1) {
        solids += other.solids.map { $0.moved(to: spot, turned: heading, size: Float(size), stretch: 1) }
        labels += other.labels.map { Label(text: $0.text, spot: spot + $0.spot.turned(toward: heading) * Float(size), color: $0.color, isOnTop: $0.isOnTop) }
    }

    private mutating func add(_ shape: Solid.Shape, _ x: Double, _ up: Double, _ near: Double, _ halfWidth: Double, _ halfHeight: Double, _ halfDepth: Double, _ lean: Double, _ tip: Double, _ turn: Double, _ material: Material) {
        func placed(_ vector: Vector) -> Vector {
            var vector = vector
            if turn != 0 { vector = vector.turned(toward: Heading(sin(turn), cos(turn))) }
            if tip != 0 { vector = vector.tipped(by: Float(tip)) }
            return lean == 0 ? vector : vector.leaned(by: Float(lean))
        }
        solids.append(Solid(
            shape: shape, middle: Vector(Float(x), Float(up), Float(near)), right: placed(Vector(Float(halfWidth), 0, 0)),
            up: placed(Vector(0, Float(halfHeight), 0)), front: placed(Vector(0, 0, Float(halfDepth))), material: material
        ))
    }
}

extension Solid {
    /// Around the hand that holds it.
    func tipped(by angle: Float) -> Solid {
        var solid = self
        solid.middle = middle.tipped(by: angle)
        solid.right = right.tipped(by: angle)
        solid.up = up.tipped(by: angle)
        solid.front = front.tipped(by: angle)
        return solid
    }

    /// Taller by `stretch` and thinner to make up for it, measured from the feet.
    func moved(to spot: Vector, turned heading: Heading, size: Float, stretch: Float, lean: Float = 0) -> Solid {
        let narrow = 1 / stretch.squareRoot()
        func placed(_ vector: Vector) -> Vector {
            let turned = vector.turned(toward: heading)
            let stretched = Vector(turned.x * narrow, turned.y * stretch, turned.z * narrow) * size
            return lean == 0 ? stretched : stretched.leaned(by: lean)
        }
        var solid = self
        solid.middle = spot + placed(middle)
        solid.right = placed(right)
        solid.up = placed(up)
        solid.front = placed(front)
        return solid
    }
}
