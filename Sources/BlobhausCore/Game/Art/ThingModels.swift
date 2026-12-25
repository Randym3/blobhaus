import Foundation

/// Things that lie or stand around outside.
enum ThingModels {
    static func cover(_ cover: Cover, clock: Double) -> Model {
        var model = Model()
        switch cover.kind {
        case .boulder:
            let rock = Material(Ink(0x9396A0), 0.6, edge: Ink(0x50555F)).rough, turn = Double(cover.id) * 1.3
            model.ball(0, 3.4, 0, 7.2, 5.6, 6, rock)
            model.ball(cos(turn) * 4, 2, 2, 4.4, 3.4, 4, rock)
            model.ball(-cos(turn) * 3.6, 2.8, 1.4, 4.6, 4.2, 4.2, rock)
        case .crate:
            let wood = Material(Ink(0xA89880), 0.6).rough, beam = Material(Ink(0xC4B294), 0.7), turn = 0.25 + Double(cover.id) * 0.4
            model.block(0, 4.6, 0, 5.2, 4.5, 4.8, turn: turn, wood)
            // Planks around the edges, so it reads as a crate.
            for up in [0.7, 8.6] { model.block(0, up, 0, 5.6, 0.7, 5.2, turn: turn, beam) }
            for x in [-1.0, 1] {
                for z in [-1.0, 1] {
                    let corner = Vector(Float(x * 5.1), 4.6, Float(z * 4.7)).turned(toward: Heading(sin(turn), cos(turn)))
                    model.block(Double(corner.x), 4.6, Double(corner.z), 0.6, 4.4, 0.6, turn: turn, beam)
                }
            }
        case .server:
            let metal = Material(Ink(0x7F8696), 0.6, edge: Ink(0x4DA3C8), polish: 0.4)
            model.block(0, 7.5, 0, 5, 7.5, 4.4, metal)
            for row in 0..<5 {
                let up = 2.2 + Double(row) * 2.6
                model.block(0, up, 4.4, 4.2, 0.9, 0.3, Material(Ink(0x1A1D28), 0.4))
                for light in 0..<4 {
                    let isOn = sin(clock * (3 + Double(light)) + Double(row * 5 + light * 3 + cover.id)) > -0.2
                    if isOn { model.ball(Double(light) * 1.5 - 3, up, 4.9, 0.45, .light(light == 0 ? Ink(0xFFB24A) : Ink(0x5CE0A0), 1.1)) }
                }
            }
        }
        return model
    }

    static func drop(_ kind: Drop.Kind, clock: Double) -> Model {
        var model = Model()
        switch kind {
        case .gold(let amount):
            let gold = Material(Ink(0xFFC83A), 0.9, shining: 0.25, polish: 1)
            func coin(_ x: Double, _ up: Double, _ turn: Double) { model.ball(x, up, 0, max(0.4, abs(cos(turn)) * 1.9), 1.9, 0.5, gold) }
            coin(0, 2.4, clock * 4)
            if amount > 6 { coin(2.4, 3.6, clock * 4 + 1) }
        case .heart:
            let red = Material(Ink(0xFF5C7A), 0.9, shining: 0.35, polish: 0.6)
            for side in [-1.0, 1] { model.ball(side * 1.05, 4, 0, 1.45, 1.4, 1, lean: side * 0.4, red) }
            model.cone(0, 2.2, 0, 0.1, top: 22, 1.6, red)
        case .coffee:
            let cup = Material(Ink(0xEDEFF6), 0.85, polish: 0.5)
            model.cone(0, 1.8, 0, 1.5, top: 1.3, 1.8, cup)
            model.path([Vector(1.7, 2.8, 0), Vector(3, 2.6, 0), Vector(2.8, 1.2, 0), Vector(1.5, 1, 0)], 0.5, cup)
            model.write("~", sin(clock * 3) * 0.6, 5.2, 0, Ink(0xDADDE8))
        }
        return model
    }

    static func chest(isOpen: Bool, isLocked: Bool = false, clock: Double) -> Model {
        var model = Model()
        let color = isLocked ? Ink(0x7CC4FF) : Ink(0xFFC45C), wood = Material(Ink(0x9A7C5E), 0.6, edge: color), metal = Material(Ink(0xC9CEDA), 0.8, edge: color, polish: 0.7)
        model.block(0, 2.2, 0, 4.6, 2.2, 3, wood)
        if isOpen {
            model.block(0, 6, -3.4, 4.6, 2.2, 0.8, tip: -0.35, wood)
            model.ball(0, 4.2, 0, 3.6, 0.7, 2.2, .light(color, 0.7))
        } else {
            model.ball(0, 4.4, 0, 4.6, 2.2, 3, wood)
            model.ball(0, 4, 3.1, 1, 1.2, 0.6, .light(color, isLocked ? 0.6 + Float(sin(clock * 3)) * 0.3 : 0.9))
        }
        for side in [-1.0, 1] { model.block(side * 3.2, 2.3, 0, 0.5, 2.4, 3.2, metal) }
        return model
    }

    /// Up is from 0 to 1.
    static func flag(up: Double, clock: Double) -> Model {
        var model = Model()
        model.rod(.zero, Vector(0, 21, 0), 0.8, Material(Ink(0xD5DAE6), 0.8, polish: 0.6))
        model.ball(0, 21.4, 0, 1, .light(Ink(0xFFC45C), 1))
        let cloth = Material(Ink(0xFFC45C), 0.8, shining: 0.25)
        for strip in 0..<6 {
            let wave = sin(clock * 5 - Double(strip) * 0.8) * 0.28 * Double(strip) / 2
            model.block(1.2 + Double(strip) * 1.5, 3 + 14.6 * up + wave * 0.6, wave * 2, 0.9, 2.6, 0.25, turn: wave * 0.3, cloth)
        }
        return model
    }

    static func shot(_ shot: Shot, clock: Double) -> Model {
        var model = Model()
        switch shot.kind {
        case .fireball:
            model.ball(0, 0, 0, 2.3, .light(Ink(0xFFE9B0), 1.3))
            for tail in 1..<6 {
                let size = 2.2 - Double(tail) * 0.34, wiggle = sin(clock * 31 + Double(tail) * 1.7) * 0.6
                model.ball(wiggle, wiggle * 0.5, Double(tail) * -2, size, .light(Ink(0xF27A2D), 1.1 - Float(tail) * 0.13))
            }
        case .knife:
            model.rod(Vector(0, 0, -1.6), Vector(0, 0, 3), 1, end: 0.15, Material(Ink(0xE9EDF6), 1, edge: Ink(0x7FE0C0), shining: 0.3, polish: 1))
            model.rod(Vector(0, 0, -3), Vector(0, 0, -1.6), 0.8, Material(Ink(0x6A7280), 0.8))
        case .invite:
            model.block(0, 0, 0, 2.4, 1.9, 0.4, turn: clock * 6, Material(Ink(0xF2F3F7), 0.8, edge: Ink(0x4C93F2)))
        case .brick:
            model.block(0, 0, 0, 2.4, 1.3, 1.3, tip: clock * 5, turn: clock * 7, Material(Ink(0xB0796A), 0.8, edge: Ink(0xF0703A)))
        case .venom:
            model.ball(0, 0, 0, 1.9, 1.9, 2.4, Material(Ink(0x9CF06B), 0.6, shining: 0.5, polish: 1))
            model.ball(0, 0, -2.6, 1.1, .light(Ink(0x6FB84A), 0.7))
        case .spam:
            model.ball(0, 0, 0, max(0.5, abs(cos(clock * 9)) * 2), 2, 0.6, Material(Ink(0xFFC83A), 0.9, shining: 0.4, polish: 1))
        case .minute:
            model.ball(0, 0, 0, 1.8, 1.8, 1.8, Material(Ink(0xFF5A5A), 0.6, shining: 0.5))
            model.write(":59", 0, 2.8, 0, .white)
        }
        return shot.isReturned ? model.tinted(Ink(0xFFB46E), 0.5) : model
    }
}
