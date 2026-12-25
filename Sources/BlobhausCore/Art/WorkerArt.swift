import Foundation

/// One agent at work. Every blob has the same round body, and only its color, its pose, and the squash change.
struct WorkerArt {
    enum Pose: Sendable {
        case standing, walking, typing, reading, chatting, sleeping, sweeping
    }

    let persona: Persona
    /// Where its feet are.
    let spot: Vector
    let facesLeft: Bool
    let pose: Pose
    let clock: Double

    static let height = 10.0

    /// Blobs move out of step, because each counts from its own name.
    private var beat: Double { clock + Double(persona.name.count) * 0.37 }
    private var steps: Double { beat * 10 }
    private var isMoving: Bool { pose == .walking || pose == .sweeping }

    func add(to world: inout Diorama) {
        let up = isMoving ? abs(sin(steps)) * 1.8 : 0, lifted = spot + Vector(0, Float(up), 0)
        // Leans back a little, so you see faces from up there.
        var tipped = Model()
        for solid in model.solids { tipped.append(solid.moved(to: .zero, turned: heading, size: 1.12, stretch: Float(stretch)).tipped(by: -0.4)) }
        world.add(tipped, at: lifted + Vector(0, 0.6, 1.6))
        world.shade(at: lifted, halfWidth: 5.4)
    }

    private var stretch: Double {
        if isMoving { return 1 + (abs(sin(steps)) - 0.5) * 0.2 }
        return pose == .sleeping ? 0.8 + 0.05 * sin(beat * 1.6) : 1 + 0.02 * sin(beat * 2.4)
    }

    private var heading: Heading {
        switch pose {
        case .walking, .sweeping: return Heading(facesLeft ? -0.8 : 0.8, 0.5)
        case .typing: return Heading(0.75, 0.6)
        case .standing, .chatting: return Heading(sin(beat * 0.7) * 0.3, 1)
        case .reading, .sleeping: return Heading(0, 1)
        }
    }

    private var model: Model {
        var blob = BlobModel(color: persona.color, body: Ink(0xA6A8B4))
        blob.stride = isMoving ? steps : nil
        if pose == .sleeping || beat.truncatingRemainder(dividingBy: 3.9) < 0.13 { blob.eyes = .closed }
        var model = blob.model()
        let paper = Material(Ink(0xF4F1E6), 0.85), wood = Material(Ink(0xC4A078), 0.7)
        switch pose {
        case .typing:
            // Both hands on the keys, one after the other.
            for hand in 0..<2 { model.ball(Double(hand) * 2.6 - 1.3, 5.6 + abs(sin(beat * 13 + Double(hand) * 1.6)) * 1.1, 5.8, 1.1, blob.limb) }
        case .chatting:
            for side in [-1.0, 1] { model.ball(side * 5.4, 4.6 + sin(beat * 4 + side) * 1.2, 2, 1.2, blob.limb) }
            model.ball(0, 4.2, 4.7, 0.9, 0.25 + 0.5 * abs(sin(beat * 7)), 0.4, .light(.white, 0.7))
        case .reading:
            for side in [-1.0, 1] { model.block(side * 2.1, 3 + sin(beat * 1.5) * 0.2, 6, 2.2, 1.7, 0.25, tip: -0.5, turn: side * -0.35, paper) }
        case .sweeping:
            let swing = sin(beat * 9) * 2, grip = Vector(5, 9, 2.6), foot = Vector(Float(6.4 + swing), 1.6, 5)
            model.rod(grip, foot, 0.7, wood)
            model.cone(Double(foot.x), 1, Double(foot.z), 2, top: 0.5, 1.2, Material(Ink(0xE0B45A), 0.7).rough)
            model.ball(5, 7, 2.8, 1.2, blob.limb)
        case .standing, .walking, .sleeping: break
        }
        return model
    }
}

struct RoachArt {
    static let color = Ink(0xF08A4E), splat = Ink(0xB9D95A)

    let roach: Roach
    let clock: Double

    func add(to world: inout Diorama) {
        let feet = roach.position.feet, spot = Vector(Float(feet.x), 0, Float(feet.y * 2))
        if case .squashed(let time) = roach.state { return addSplat(at: spot, age: clock - time, to: &world) }
        world.shade(at: spot, halfWidth: 3)
        world.add(roach.state == .cornered ? onItsBack : running, at: spot, facing: Heading(roach.facesLeft ? -1 : 1, 0.15), size: 1.15)
    }

    private var shell: Material { Material(Ink(0xA07A66), 0.55, edge: Self.color, polish: 0.8) }
    private var leg: Material { Material(Self.color, 0.6) }

    private var running: Model {
        var model = Model()
        let kick = roach.position != roach.target ? sin(clock * 34) * 0.9 : 0
        for side in [-1.0, 1] {
            for pair in 0..<3 {
                let near = Double(pair - 1) * 1.6, swing = pair == 1 ? -kick * side : kick * side
                model.rod(Vector(Float(side), 1.2, Float(near)), Vector(Float(side * 3), 0.1, Float(near + swing)), 0.55, leg)
            }
            model.rod(Vector(Float(side * 0.4), 1.8, 3), Vector(Float(side * 1.6), Float(3 + sin(clock * 9 + side) * 0.5), 6), 0.4, leg)
        }
        model.ball(0, 1.6, -0.4, 1.9, 1.4, 3.2, shell)
        model.ball(0, 1.6, 2.9, 1.2, 1, 1.1, shell)
        for side in [-1.0, 1] { model.ball(side * 0.6, 2.1, 3.7, 0.4, .light(.white, 1)) }
        return model
    }

    private var onItsBack: Model {
        var model = Model()
        model.ball(0, 1.5, 0, 1.9, 1.4, 3.2, shell)
        for side in [-1.0, 1] {
            for pair in 0..<3 { model.rod(Vector(Float(side * 0.8), 2.4, Float(pair - 1) * 1.5), Vector(Float(side * 1.6 + sin(clock * 24 + Double(pair) * 2) * 0.7), 4.6, Float(pair - 1) * 1.7), 0.55, leg) }
        }
        model.write("x x", 0, 3, 3, .white)
        return model
    }

    private func addSplat(at spot: Vector, age: Double, to world: inout Diorama) {
        let grown = min(1, age * 9), fade = min(1, max(0, 1.6 - age) * 2.5)
        guard fade > 0 else { return }
        for step in 0..<18 {
            let angle = Double(step) / 18 * 2 * .pi, reach = (step % 2 == 0 ? 6 : 3) * (1 + 0.25 * sin(Double(step * 5 + roach.id))) * grown
            world.write(step % 2 == 0 ? "*" : "o", at: spot + Vector(Float(cos(angle) * reach), 0.4, Float(sin(angle) * reach)), Self.splat, brightness: fade)
        }
        world.write("%#%", at: spot + Vector(0, 0.4, 0), Self.splat, brightness: 1.2 * fade)
    }
}

/// Bits of code that fly out of a laptop like water from a fountain.
enum CodeSprinkles {
    private static let snippets = ["{", "}", "</>", "=>", "()", "0", "1", ";", "[]", "if", "let", "&&", "fn", "#", "++", "!=", "*", "::"]
    private static let count = 10
    private static let lifetime = 2.2

    static func add(above desk: Cell, color: Ink, clock: Double, to world: inout Diorama) {
        let start = RoomArt.deskSpot(desk) + FurnitureModels.laptop + Vector(0, 7, -1)
        for index in 0..<count {
            let age = clock / lifetime + Double(index) / Double(count)
            let round = Int(age)
            let share = age - Double(round)
            // The same bit gets the same path in every frame of its life.
            // Counted in 64 bits, because an Int in a browser only has 32.
            var dice = Dice(seed: UInt64(desk.column * 97 + desk.row) * 1_000_003 + UInt64(index * 7919) + UInt64(round) * 104_729)
            let drift = Double.random(in: -10...10, using: &dice), peak = Double.random(in: 7...14, using: &dice)
            // Up fast, then slowly over the top.
            let up = peak * (1 - (1 - share) * (1 - share))
            world.write(snippets.randomElement(using: &dice)!, at: start + Vector(Float(drift * share), Float(up), 0), color, brightness: 1.2 * min(1, share * 8) * min(1, 1.5 * (1 - share)), isOnTop: true)
        }
    }

    private static let source = ["if ok {", "  run()", "  x += 1", "}", "let y = 2", "for b in", "  n -= 1", "}", "return ok"]

    /// What scrolls by on a busy screen, and the light it gives off.
    static func addScreen(at desk: Cell, color: Ink, clock: Double, to world: inout Diorama) {
        let hinge = RoomArt.deskSpot(desk) + FurnitureModels.laptop, first = Int(clock * 2.5) + desk.column
        world.add(FurnitureModels.laptop(color: color), at: hinge + Vector(0, 0.05, 0.05), facing: Heading(-0.12, 1))
        for row in 0..<3 {
            let line = source[(first + row) % source.count].padding(toLength: 9, withPad: " ", startingAt: 0)
            world.write(line, at: hinge + Vector(-0.2, Float(6.6 - Double(row) * 2.3), 0.6), color, brightness: 1.15)
        }
        world.lamp(at: hinge + Vector(0, 5, 6), color, reach: 7, 0.8)
    }
}
