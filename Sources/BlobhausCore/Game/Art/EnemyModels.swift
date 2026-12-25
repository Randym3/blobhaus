import Foundation

extension Enemy {
    /// The color of its edges.
    var color: Ink {
        switch id {
        case .bug: return Ink(0xF0703A)
        case .typo: return Ink(0xE4E6F2)
        case .meetingInvite: return Ink(0x4C93F2)
        case .nullPointer: return Ink(0xA98CF5)
        case .scopeCreep: return Ink(0x45B878)
        case .spaghettiCode: return Ink(0xF2C14E)
        case .zombieProcess: return Ink(0x82B868)
        case .mergeConflict: return Ink(0xF25F5F)
        case .techDebt: return Ink(0xB58450)
        case .monolith: return Ink(0x7E8AA3)
        case .memoryLeak: return Ink(0x45B4EC)
        case .raceCondition: return Ink(0xF5529C)
        case .mysteryPackage: return Ink(0xCB935A)
        case .infiniteLoop: return Ink(0x35CDB4)
        case .dependencyHell: return Ink(0xA94FC9)
        case .flakyTest: return Ink(0xF2594C)
        case .spamBot: return Ink(0x93A0BC)
        case .phishingEmail: return Ink(0xEFE9D6)
        case .heisenbug: return Ink(0x7080FA)
        case .deadline: return Ink(0xD9A441)
        case .ransomer: return Ink(0xFFD23F)
        case .zeroDay: return Ink(0xFF4B4B)
        case .scriptKiddie, .blackHat: return Ink(0x4DF08A)
        }
    }

    /// Of its shadow.
    var halfWidth: Double { isBoss ? radius * 1.05 : (id == .infiniteLoop ? 7 : 5.4) }

    /// Hackers are blobs like you. Their eyes give them away.
    var blob: BlobModel {
        var blob = BlobModel(color: color, eyes: .angry)
        blob.eyeColor = color
        blob.body = Ink(0x7C7F8A)
        blob.head = id == .blackHat ? .hat : .hood
        switch id {
        case .blackHat: blob.word = .root
        case .ransomer: blob.word = .encrypted
        case .zeroDay: blob.word = .zero
        default: blob.word = .sudo
        }
        return blob
    }
}

/// Every enemy that isn't a blob, put together from balls, blocks, cones, rods, and a few words. Measured in columns from its feet, looking at you.
struct EnemyModels {
    let clock: Double
    /// A Flaky Test turns green while it passes.
    var isPassing = false

    func model(of enemy: Enemy) -> Model {
        var model = Model()
        let color = enemy.color
        switch enemy.id {
        case .bug: bug(color, &model)
        case .typo: typo(color, &model)
        case .meetingInvite: meetingInvite(color, &model)
        case .nullPointer: nullPointer(color, &model)
        case .scopeCreep: scopeCreep(color, &model)
        case .spaghettiCode: spaghettiCode(color, &model)
        case .zombieProcess: zombieProcess(color, &model)
        case .mergeConflict: mergeConflict(color, &model)
        case .techDebt: techDebt(color, &model)
        case .monolith: monolith(color, &model)
        case .memoryLeak: memoryLeak(color, &model)
        case .raceCondition: raceCondition(color, &model)
        case .mysteryPackage: mysteryPackage(color, &model)
        case .infiniteLoop: infiniteLoop(color, &model)
        case .dependencyHell: dependencyHell(color, &model)
        case .flakyTest: flakyTest(isPassing ? Ink(0x4DF08A) : color, &model)
        case .spamBot: spamBot(color, &model)
        case .phishingEmail: phishingEmail(color, &model)
        case .heisenbug: heisenbug(color, &model)
        case .deadline: deadline(color, &model)
        case .scriptKiddie, .blackHat, .ransomer, .zeroDay: model = enemy.blob.model()
        }
        return model
    }

    // MARK: Parts that many of them share

    private func skin(_ color: Ink, _ share: Double = 0.3, polish: Float = 0) -> Material {
        Material(Ink(0x8B8D98).mixed(with: color, share), 0.62, edge: color, polish: polish)
    }

    private func eyes(_ x: Double, _ up: Double, _ near: Double, gap: Double, _ size: Double, _ color: Ink, isAngry: Bool = true, _ model: inout Model) {
        for side in [-1.0, 1] { model.ball(x + side * gap, up, near, size, size * (isAngry ? 0.75 : 1.4), size * 0.6, lean: isAngry ? side * 0.4 : 0, .light(color, 1.1)) }
    }

    private func eyes(_ x: Double, _ up: Double, _ near: Double, gap: Double, _ size: Double, _ model: inout Model) { eyes(x, up, near, gap: gap, size, .white, &model) }

    /// Neighbors are out of step.
    private func step(_ number: Int) -> Double { sin(clock * 12 + Double(number) * 2.1) }

    private func feet(_ spots: [(x: Double, near: Double)], height: Double, _ material: Material, _ model: inout Model) {
        for (index, spot) in spots.enumerated() {
            let lift = max(0, step(index)) * 1.2, ahead = step(index) * 1.2
            model.rod(Vector(Float(spot.x * 0.8), Float(height), Float(spot.near * 0.8)), Vector(Float(spot.x), Float(0.3 + lift), Float(spot.near + ahead)), 0.9, end: 0.7, material)
        }
    }

    // MARK: Fields

    private func bug(_ color: Ink, _ model: inout Model) {
        let shell = skin(color, 0.5, polish: 0.5), leg = skin(color, 0.1)
        for row in -1...1 {
            for side in [-1.0, 1] {
                let swing = step(row + (side > 0 ? 3 : 0)) * 0.9
                model.path([Vector(Float(side * 2.4), 2.6, Float(row) * 2.2), Vector(Float(side * 5.2), 4.2, Float(Double(row) * 2.8 + swing)), Vector(Float(side * 6.4), 0.2, Float(Double(row) * 3.4 + swing))], 0.7, leg)
            }
        }
        model.ball(0, 3.8, -1, 4.2, 3.2, 4.8, shell)
        model.rod(Vector(0, 7, -1.4), Vector(0, 5.4, 3.2), 0.4, .light(color, 0.35))
        model.ball(0, 3.4, 4.2, 2.6, 2.3, 2.2, leg)
        eyes(0, 4.2, 6, gap: 1.2, 0.8, &model)
        for side in [-1.0, 1] { model.rod(Vector(Float(side * 0.9), 5, 5), Vector(Float(side * 2.6), Float(8 + step(5) * 0.4), 7), 0.4, end: 0.2, leg) }
    }

    /// A key that fell off a keyboard.
    private func typo(_ color: Ink, _ model: inout Model) {
        let key = skin(color, 0.6, polish: 0.4)
        feet([(-2.2, 0.6), (2.2, 0.6)], height: 2.4, key, &model)
        model.block(0, 5, 0, 3.6, 3.2, 1.6, lean: sin(clock * 9) * 0.12, key)
        model.block(0, 5.2, 1.3, 2.7, 2.3, 0.7, lean: sin(clock * 9) * 0.12, skin(color, 0.9))
        model.write("teh", 0, 4.2, 2.6, Ink(0xFF8A8A))
        eyes(0, 6.4, 2.2, gap: 1.2, 0.7, Ink(0x14161F), &model)
    }

    /// A page from a calendar.
    private func meetingInvite(_ color: Ink, _ model: inout Model) {
        let paper = skin(Ink(0xF2F3F7), 0.8)
        feet([(-2.4, 0.4), (2.4, 0.4)], height: 2, skin(color), &model)
        model.block(0, 5.6, 0, 4.4, 4, 0.8, tip: -0.1, paper)
        model.block(0, 8.7, 0.4, 4.5, 1.1, 0.9, tip: -0.1, skin(color, 0.95))
        for side in [-1.0, 1] { model.rod(Vector(Float(side * 2.2), 9, 0.4), Vector(Float(side * 2.2), 11, 0.4), 0.7, skin(color, 0.2)) }
        eyes(0, 6.2, 1.2, gap: 1.6, 0.75, Ink(0x14161F), &model)
        model.write("3:00", 0, 3.6, 1.6, color)
    }

    /// A ghost with nothing inside.
    private func nullPointer(_ color: Ink, _ model: inout Model) {
        let sheet = skin(color, 0.4), float = 1.4 + sin(clock * 3) * 0.6
        model.ball(0, 6.4 + float, 0, 4, 4, 3.6, sheet)
        model.cone(0, 3.4 + float, 0, 4.4, top: 0.9, 2.8, sheet)
        for tail in 0..<4 { model.cone(Double(tail) * 2.4 - 3.6, 0.4 + float * 0.6, 0, 1, top: 0.05, -1.6, sheet) }
        eyes(0, 7 + float, 3.4, gap: 1.5, 1, Ink(0x05060A), isAngry: false, &model)
        model.write("0x0", 0, 3.6 + float, 4.6, color)
    }

    /// A heap that keeps growing. Things get added to it while you watch.
    private func scopeCreep(_ color: Ink, _ model: inout Model) {
        let slime = skin(color, 0.45, polish: 0.4), swell = sin(clock * 2) * 0.3
        model.ball(0, 5, 0, 12.4, 6.6 + swell, 10, slime)
        model.ball(-3.6, 11, -1, 8, 6 - swell, 7, slime)
        model.ball(3.2, 16, -1, 5.6, 5.2 + swell, 5, slime)
        let paper = skin(Ink(0xF2F3F7), 0.8)
        for (index, spot) in [(-9.0, 13.0, 3.0), (8.6, 9.6, 4.6), (-1.0, 21.6, 0.0), (8.4, 17.6, 0.6)].enumerated() {
            model.block(spot.0, spot.1 + sin(clock * 3 + Double(index)) * 0.3, spot.2, 2.6, 1.8, 0.4, lean: Double(index) * 0.5 - 0.7, turn: Double(index) - 1.5, paper)
            model.write(["+1", "+2", "v2", "+1"][index], spot.0, spot.1, spot.2 + 1.2, color)
        }
        eyes(3.2, 16.8, 3.8, gap: 2.2, 1.35, Ink(0xFFF3B0), &model)
        // A mouth that is never full.
        model.ball(1, 10.4, 6.4, 4.6, 1.7 + max(0, sin(clock * 4)) * 0.9, 1.4, Material(Ink(0x08090C), 0.2))
        for tooth in 0..<5 { model.cone(Double(tooth) * 1.7 - 2.4, 11.2, 7.6, 0.7, top: 0.05, -0.9, .light(.white, 0.8)) }
    }

    // MARK: Woods

    private func spaghettiCode(_ color: Ink, _ model: inout Model) {
        let noodle = skin(color, 0.6, polish: 0.3)
        for strand in 0..<7 {
            let turn = Double(strand) * 0.9
            model.path((0..<5).map { index in
                let angle = turn + Double(index) * 1.35, away = 4.4 + sin(Double(strand * 3 + index)) * 0.8
                return Vector(Float(cos(angle) * away), Float(1.2 + Double((strand * 2 + index * 3) % 8) + sin(clock * 4 + Double(strand)) * 0.4), Float(sin(angle) * away * 0.8))
            }, 1.3, noodle)
        }
        model.ball(0, 4.6, 0, 3.8, 3.8, 3.4, noodle)
        for side in [-1.0, 1] {
            model.rod(Vector(Float(side * 1.4), 7, 2), Vector(Float(side * 1.9), Float(11 + sin(clock * 5 + side) * 0.5), 3), 0.7, noodle)
            model.ball(side * 1.9, 11.6 + sin(clock * 5 + side) * 0.5, 3, 1.4, .light(.white, 0.95))
            model.ball(side * 1.9, 11.6 + sin(clock * 5 + side) * 0.5, 4.2, 0.55, Material(Ink(0x05060A), 0.1))
        }
    }

    private func zombieProcess(_ color: Ink, _ model: inout Model) {
        let skin = skin(color, 0.35), sway = sin(clock * 4) * 0.12
        feet([(-1.8, 0), (1.8, 0)], height: 3.4, skin, &model)
        model.cone(0, 5, 0, 2.8, top: 1.1, 2.6, lean: sway, Material(Ink(0x5D6476), 0.6, edge: color))
        model.ball(sway * -8, 10, 0.4, 3.2, 3.3, 3, lean: sway * 2, skin)
        for side in [-1.0, 1] {
            model.rod(Vector(Float(side * 2.8), 7, 0.6), Vector(Float(side * 2.4), Float(7 + sin(clock * 5 + side) * 0.7), 6.4), 1.3, skin)
        }
        eyes(sway * -8, 10.4, 3.1, gap: 1.2, 0.8, Ink(0xE9FFB0), isAngry: false, &model)
        model.write("kill -9", 0, 4.6, 3.6, color)
    }

    /// Two halves that don't agree.
    private func mergeConflict(_ color: Ink, _ model: inout Model) {
        let pull = 0.5 + abs(sin(clock * 6)) * 1.1
        for (side, ink) in [(-1.0, color), (1, Ink(0x5FA8F2))] {
            let half = skin(ink, 0.4)
            feet([(side * 2.6, 0.4)], height: 2, half, &model)
            model.block(side * (2 + pull), 5.6, 0, 1.9, 4, 2.8, lean: -side * 0.1, half)
            model.ball(side * (2 + pull), 7, 2.8, 0.9, 0.7, 0.5, lean: side * 0.5, .light(.white, 1.05))
            for tooth in 0..<3 { model.block(side * pull * 0.6, 3 + Double(tooth) * 2.4, 0, 0.8, 0.7, 2.2, half) }
        }
        model.write("<<<<", -3.4, 4, 3.4, color)
        model.write(">>>>", 3.4, 4, 3.4, Ink(0x5FA8F2))
    }

    /// A bag of money that belongs to somebody else.
    private func techDebt(_ color: Ink, _ model: inout Model) {
        let sack = skin(color, 0.5)
        feet([(-2.6, 0.6), (2.6, 0.6)], height: 1.6, sack, &model)
        model.ball(0, 5, 0, 5.4, 4.8, 4.8, sack)
        model.cone(0, 10, 0, 2.6, top: 1.2, 1.4, sack)
        model.cone(0, 9, 0, 2.5, top: 1, 0.5, .light(Ink(0xFFC45C), 0.5))
        eyes(0, 6.6, 4.4, gap: 1.8, 0.9, Ink(0xFFE28A), &model)
        model.write("$$$", 0, 3.6, 5.2, Ink(0xFFC45C))
    }

    /// Old, huge, and nobody dares to touch it.
    private func monolith(_ color: Ink, _ model: inout Model) {
        let stone = Material(Ink(0x969BA8), 0.6, edge: color).rough
        model.block(0, 11, 0, 9, 11, 6, turn: sin(clock * 0.8) * 0.12, stone)
        model.block(0, 1.4, 0, 11.4, 1.6, 7.6, stone)
        model.block(0, 23, 0, 7, 1.6, 4.8, stone)
        eyes(0, 16, 6, gap: 3.4, 1.7, Ink(0xFFB46E), &model)
        model.block(0, 11.4, 6, 4.4, 0.7, 0.6, Material(Ink(0x08090C), 0.2))
        for (row, line) in ["900000 LINES", "DO NOT TOUCH", "// sorry"].enumerated() { model.write(line, 0, 8.4 - Double(row) * 2, 7, Ink(0xB9C2D6)) }
        for side in [-1.0, 1] {
            let swing = sin(clock * 3 + side) * 2
            model.rod(Vector(Float(side * 9), 14, 0), Vector(Float(side * 13), Float(7 + swing), 4), 3, end: 3.6, stone)
            model.ball(side * 13, 6 + swing, 4.4, 2.8, stone)
        }
    }

    // MARK: Swamp

    /// A drop of water with worried eyes that swells the longer it lives.
    private func memoryLeak(_ color: Ink, _ model: inout Model) {
        let water = skin(color, 0.6, polish: 0.9), wobble = sin(clock * 6) * 0.3
        model.ball(0, 4.2, 0, 4.6 + wobble, 4.2 - wobble, 4.4, water)
        model.cone(0, 9.2, 0, 2.6, top: 0.05, 2.6, water)
        eyes(0, 5, 4, gap: 1.6, 0.9, .white, isAngry: false, &model)
        for drop in 0..<3 {
            let fall = (clock * 0.9 + Double(drop) / 3).truncatingRemainder(dividingBy: 1)
            model.ball(Double(drop) * 4 - 4, 6 * (1 - fall * fall), 3.6, 0.6, 0.9, 0.6, water)
        }
        model.ball(0, 0.2, 0, 6.4, 0.3, 5.6, water)
    }

    /// A race car that never brakes.
    private func raceCondition(_ color: Ink, _ model: inout Model) {
        let paint = skin(color, 0.6, polish: 0.8), tire = Material(Ink(0x4A4D58), 0.6)
        model.block(0, 2.6, 0, 2.8, 1.2, 6, paint)
        model.ball(0, 4, -0.8, 2.3, 1.9, 2.8, Material(Ink(0xB4C4DC), 0.8, edge: color, polish: 1))
        model.block(0, 5.6, -5.4, 3.8, 0.4, 0.9, paint)
        for side in [-1.0, 1] {
            for near in [-3.6, 3.6] { model.ball(side * 3.4, 1.6, near, 0.9, 1.7, 1.7, tire) }
            model.ball(side * 1.7, 2.8, 6, 0.8, 0.6, 0.4, .light(Ink(0xFFF3CF), 1.2))
        }
        model.write("01", 0, 3.4, 4.4, .white)
    }

    /// You didn't order this.
    private func mysteryPackage(_ color: Ink, _ model: inout Model) {
        let card = skin(color, 0.6), shiver = sin(clock * 31) * 0.05
        feet([(-2.4, 0.4), (2.4, 0.4)], height: 1.8, card, &model)
        model.block(0, 5, 0, 4.2, 3.4, 4, turn: 0.2 + shiver, card)
        model.block(0, 5, 0, 4.3, 3.5, 0.8, turn: 0.2 + shiver, skin(Ink(0xE8D9B8), 0.7))
        model.write("???", 0, 5, 5.6, .white)
        // The fuse.
        model.rod(Vector(1, 8.2, 0), Vector(2.4, 10.6, 0.4), 0.4, straw)
        model.ball(2.4, 10.9, 0.4, 0.7 + abs(sin(clock * 20)) * 0.4, .light(Ink(0xFFB24A), 1.3))
    }

    private var straw: Material { Material(Ink(0xD8D2C0), 0.7) }

    private func infiniteLoop(_ color: Ink, _ model: inout Model) {
        let snake = skin(color, 0.6, polish: 0.4), count = 22
        for bead in 0..<count {
            let angle = Double(bead) / Double(count) * 2 * .pi + clock * 2.4, size = 1.5 - Double(bead) * 0.028
            model.ball(sin(angle) * 6.6, 5 + sin(angle * 2) * 2.6, cos(angle) * 1.4, size, snake)
        }
        let head = clock * 2.4
        model.ball(sin(head) * 6.6, 5 + sin(head * 2) * 2.6, cos(head) * 1.4 + 0.4, 2.1, snake)
        eyes(sin(head) * 6.6, 5.6 + sin(head * 2) * 2.6, cos(head) * 1.4 + 2.3, gap: 0.9, 0.6, &model)
    }

    /// Everything needs something else.
    private func dependencyHell(_ color: Ink, _ model: inout Model) {
        let scales = skin(color, 0.45, polish: 0.4)
        model.ball(0, 5.6, -2, 11.6, 6.6, 9, scales)
        for (index, across) in [-9.0, 0, 9].enumerated() {
            let sway = sin(clock * 2 + Double(index) * 2) * 2, high = index == 1 ? 21.0 : 16.0, near = index == 1 ? 1.0 : 4.0
            let head = Vector(Float(across * 1.1 + sway), Float(high), Float(near + 4))
            model.path([Vector(Float(across * 0.5), 8, 0), Vector(Float(across * 0.9 - sway * 0.4), Float(high * 0.66), Float(near - 2)), head], 4.2, scales)
            model.ball(Double(head.x), Double(head.y), Double(head.z), 3.8, 3, 4.2, scales)
            // An open mouth.
            let jaw = max(0, sin(clock * 3 + Double(index))) * 1.4
            model.ball(Double(head.x), Double(head.y) - 2 - jaw, Double(head.z) + 1.4, 2.8, 1, 3, scales)
            eyes(Double(head.x), Double(head.y) + 1.1, Double(head.z) + 3.6, gap: 1.5, 0.95, Ink(0xFFE28A), &model)
            model.write(["^1.0", "~2.3", ">=4"][index], Double(head.x), Double(head.y) + 4, Double(head.z) + 1, color, isOnTop: true)
        }
    }

    // MARK: Cave

    /// Green, red, green, red.
    private func flakyTest(_ color: Ink, _ model: inout Model) {
        let glass = skin(color, 0.5, polish: 1)
        feet([(-1.6, 0.4), (1.6, 0.4)], height: 2, skin(color, 0.1), &model)
        model.cone(0, 5.6, 0, 3, top: 0.72, 3.4, glass)
        model.cone(0, 9.8, 0, 1.6, top: 1, 1.2, glass)
        model.cone(0, 11, 0, 2.2, top: 1, 0.4, glass)
        model.ball(0, 4.6, 0, 2.4, 2, 2.4, .light(color, 0.9))
        eyes(0, 7, 2.6, gap: 1.1, 0.75, .white, isAngry: false, &model)
        model.write(isPassing ? "PASS" : "FAIL", 0, 13.4, 1, color, isOnTop: true)
    }

    private func spamBot(_ color: Ink, _ model: inout Model) {
        let metal = skin(color, 0.4, polish: 0.7)
        feet([(-2, 0.4), (2, 0.4)], height: 2.4, metal, &model)
        model.block(0, 4.6, 0, 3.4, 2.6, 2.4, metal)
        model.block(0, 9.2, 0, 2.8, 2, 2.2, metal)
        model.block(0, 9.3, 2, 2.3, 1.3, 0.4, Material(Ink(0x10131D), 0.3))
        eyes(0, 9.4, 2.6, gap: 1.1, 0.65, Ink(0xFF6A5A), isAngry: false, &model)
        model.rod(Vector(0, 11, 0), Vector(0, 13, 0), 0.4, metal)
        model.ball(0, 13.4, 0, 0.8, .light(Ink(0xFF6A5A), 0.5 + Float(abs(sin(clock * 5)))))
        for side in [-1.0, 1] { model.rod(Vector(Float(side * 3.4), 6, 0), Vector(Float(side * 5.4), Float(5 + sin(clock * 6 + side) * 2), 3), 1.1, metal) }
        model.write("FREE", 0, 4.6, 3.2, Ink(0xFFC45C))
    }

    /// Looks like a letter. Mind the hook.
    private func phishingEmail(_ color: Ink, _ model: inout Model) {
        let paper = skin(color, 0.7), float = 1.6 + sin(clock * 3) * 0.5
        model.block(0, 5 + float, 0, 5.2, 3.4, 0.7, paper)
        model.rod(Vector(-5, Float(8.2 + float), 0.9), Vector(0, Float(5 + float), 1.2), 0.5, .light(Ink(0x6A6C76), 0.5))
        model.rod(Vector(5, Float(8.2 + float), 0.9), Vector(0, Float(5 + float), 1.2), 0.5, .light(Ink(0x6A6C76), 0.5))
        eyes(0, 3.6 + float, 1, gap: 1.7, 0.8, Ink(0xC22B2B), &model)
        let steel = Material(Ink(0xD5DAE6), 0.9, polish: 1)
        model.path([Vector(0, Float(18 + float), 0), Vector(0, Float(10 + float), 0), Vector(0, Float(8.6 + float), 0)], 0.5, steel)
        model.path([Vector(0, Float(1.6 + float), 0.4), Vector(0, Float(0 + float), 0.6), Vector(1.6, Float(-0.8 + float), 1), Vector(2.8, Float(0.8 + float), 1.4)], 0.6, steel)
    }

    /// Changes when you look at it.
    private func heisenbug(_ color: Ink, _ model: inout Model) {
        bug(color, &model)
        let ring = clock * 2
        for bit in 0..<8 {
            let angle = ring + Double(bit) / 8 * 2 * .pi
            model.write(bit % 2 == 0 ? "0" : "1", cos(angle) * 7.4, 6 + sin(ring * 1.4 + Double(bit)) * 1.4, sin(angle) * 6, color)
        }
    }

    /// It is closer than you think.
    private func deadline(_ color: Ink, _ model: inout Model) {
        let brass = skin(color, 0.6, polish: 0.8), face = skin(Ink(0xF2EEE0), 0.8), dark = Material(Ink(0x14161F), 0.3)
        feet([(-6, 1), (6, 1)], height: 4, brass, &model)
        model.ball(0, 13, -0.6, 11.4, 11.4, 3.6, brass)
        model.ball(0, 13, 1.6, 9.8, 9.8, 2.2, face)
        for hour in 0..<12 {
            let angle = Double(hour) / 12 * 2 * .pi
            model.ball(sin(angle) * 8, 13 + cos(angle) * 8, 3, hour % 3 == 0 ? 0.8 : 0.45, dark)
        }
        // Five to twelve, and it doesn't stay that way.
        let minute = -0.5 + clock.truncatingRemainder(dividingBy: 6) * 0.08
        model.rod(Vector(0, 13, 4), Vector(Float(sin(minute) * 7.4), Float(13 + cos(minute) * 7.4), 4), 0.9, dark)
        model.rod(Vector(0, 13, 4), Vector(Float(sin(-0.08) * 4.8), Float(13 + cos(-0.08) * 4.8), 4), 1.2, dark)
        eyes(0, 10, 4, gap: 3, 1.4, Ink(0xE0352B), &model)
        for side in [-1.0, 1] {
            let ring = sin(clock * 26 + side) * 0.3
            model.ball(side * 7 + ring, 24.6, -0.6, 3.6, 2.8, 3, lean: -side * 0.5, brass)
        }
    }
}
