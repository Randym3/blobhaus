import Foundation

/// A round body with two eyes. Every blob is one, the good and the evil, at home and outside.
struct BlobModel {
    enum Eyes: Equatable, Sendable { case open, closed, angry }
    enum Head: Equatable, Sendable { case bare, hood, hat }

    /// The color of the edge. The body itself stays gray.
    var color: Ink
    var word: Word?
    var body = Ink(0x8B8D98)
    var eyeColor = Ink(0xFFFFFF)
    var eyes = Eyes.open
    var head = Head.bare
    var radius = 5.0
    /// Swings the feet. Nil while it stands.
    var stride: Double?

    /// Where the middle of the body is.
    var middle: Double { radius * 0.96 + 0.5 }
    /// Where hands are, right and left of the body.
    var hand: Vector { Vector(Float(-radius * 1.12), Float(middle), Float(radius * 0.55)) }

    var skin: Material { Material(body, 0.5, edge: color, polish: 0.35) }
    var limb: Material { Material(body, 0.7, edge: color) }

    func model() -> Model {
        var model = Model()
        model.ball(0, middle, 0, radius, radius * 0.95, radius, skin.with(word: word))
        for side in [-1.0, 1] {
            let swing = stride.map { sin($0 + (side > 0 ? .pi : 0)) } ?? 0
            model.ball(side * 2.2, 0.75 + max(0, swing) * 1.1, 0.8 + swing * 2, 1.5, 0.85, 2.1, limb)
            addEye(side, to: &model)
        }
        switch head {
        case .bare: break
        case .hood:
            let cloth = Material(Ink(0x4A4E5C), 0.6, edge: color)
            model.ball(0, middle + 0.7, -1.2, radius * 1.06, radius * 1.02, radius * 0.98, cloth)
            model.cone(0, middle + radius * 1.2, -2.6, radius * 0.5, top: 0.05, radius * 0.55, tip: -0.5, cloth)
        case .hat:
            let felt = Material(Ink(0x4A4E5C), 0.6, edge: color)
            model.cone(0, middle + radius * 0.78, 0, radius * 1.45, top: 0.97, 0.35, felt)
            model.cone(0, middle + radius * 1.12, 0, radius * 0.74, top: 0.84, radius * 0.36, felt)
        }
        return model
    }

    private func addEye(_ side: Double, to model: inout Model) {
        let angle = side * 0.36, up = middle + radius * 0.2, reach = radius * 0.94
        let x = sin(angle) * reach, near = cos(angle) * reach
        switch eyes {
        case .open: model.ball(x, up, near, radius * 0.2, radius * 0.35, radius * 0.15, .light(eyeColor, 1.05))
        case .angry: model.ball(x, up, near, radius * 0.29, radius * 0.19, radius * 0.15, lean: side * 0.45, .light(eyeColor, 1.1))
        case .closed: model.ball(x, up - 0.3, near, radius * 0.24, radius * 0.08, radius * 0.12, .light(eyeColor, 0.7))
        }
    }
}

extension HeroClass {
    /// Quiet, so only the edges tell them apart.
    var color: Ink {
        switch self {
        case .knight: return Ink(0xFFB46E)
        case .mage: return Ink(0xA99BFF)
        case .rogue: return Ink(0x7FE0C0)
        }
    }

    /// What this class wears and carries, besides the revolver. `strike` runs from 0 to 1 during a blow and is 1 at rest.
    func dress(_ model: inout Model, _ blob: BlobModel, strike: Double = 1, isMirrored: Bool = false, isGuarding: Bool = false) {
        let steel = Material(Ink(0xC9CEDA), 0.8, edge: color, polish: 0.7), side = Double(-blob.hand.x)
        switch self {
        case .knight:
            // Swings from one side to the other. Otherwise it rests on the shoulder.
            let swing = strike < 1 ? (isMirrored ? 1 - strike * 2 : strike * 2 - 1) * 1.5 : 0
            if strike < 1 {
                let way = Vector(Float(sin(swing)), 0.12, Float(cos(swing))), grip = Vector(0, 5, 0) + way * 5
                model.rod(grip, grip + way * 12, 1.7, end: 0.5, steel)
            } else {
                model.rod(Vector(2.4, 4.6, -4.8), Vector(-4.4, 14.6, -5.6), 1.5, end: 0.6, steel)
                model.rod(Vector(0.4, 8.4, -5), Vector(3.4, 6.6, -5), 0.8, steel)
            }
            let shield = Material(Ink(0xA8ADBA), 0.75, edge: color, polish: 0.5)
            if isGuarding {
                model.ball(0, 5.4, 6.8, 5.6, 6, 0.9, shield)
                model.ball(0, 5.6, 7.7, 1.3, 1.3, 0.6, .light(color, 0.9))
            } else {
                model.ball(side, 4.6, 0.8, 0.8, 3.3, 3, shield)
            }
        case .mage:
            let wood = Material(Ink(0xA08A74), 0.7), lift = strike < 1 ? sin(strike * .pi) * 3 : 0
            model.rod(Vector(Float(side), Float(0.4 + lift), 1), Vector(Float(side + 0.4), Float(13 + lift), 1.6), 0.8, wood)
            model.ball(side + 0.4, 14 + lift, 1.7, 1.35, .light(color, 1.15))
        case .rogue:
            // A band across the brow, and a dagger in the other hand.
            model.cone(0, blob.middle + 2.9, 0, blob.radius * 0.88, top: 0.9, 0.55, Material(Ink(0x4C5662), 0.7, edge: color))
            let thrust = strike < 1 ? sin(strike * .pi) * 7 : 0
            for hand in strike < 1 ? [-1.0, 1] : [1] {
                let grip = Vector(Float(side * hand), 4.2, Float(2 + thrust))
                model.rod(grip, grip + Vector(0, 0.5, 4.6), 1.1, end: 0.2, steel)
            }
        }
    }
}

/// Things that blobs hold in their hands. They point to the front.
enum Tools3D {
    /// Six chambers, a long barrel, and a curved grip.
    static func revolver(_ steel: Ink = Ink(0xC6CBD6), hammer: Double = 0, flash: Double = 0) -> Model {
        var model = Model()
        let metal = Material(steel, 0.8, polish: 0.8), wood = Material(Ink(0xA98A6B), 0.7)
        model.rod(Vector(0, 0.75, 0.6), Vector(0, 0.75, 6), 1.1, metal)
        model.rod(Vector(0, 0.55, -0.8), Vector(0, 0.55, 1.6), 1.9, metal)
        model.rod(Vector(0, 0.2, -0.8), Vector(0, -2, -1.9), 1.2, wood)
        model.rod(Vector(0, 1.2, -0.9), Vector(0, Float(2 - hammer * 0.4), Float(-1.4 - hammer * 0.9)), 0.5, metal)
        if flash > 0 {
            model.ball(0, 0.75, 6.8 + flash, 0.8 + flash * 1.1, .light(Ink(0xFFF3CF), 1.4))
            for turn in 0..<5 {
                let angle = Double(turn) / 5 * 2 * .pi
                model.rod(Vector(0, 0.75, 7), Vector(Float(cos(angle) * 3 * flash), Float(0.75 + sin(angle) * 3 * flash), Float(9 + flash * 3)), 0.8, end: 0.1, .light(Ink(0xFFD98A), 1.2))
            }
        }
        return model
    }
}
