import Foundation

extension Enemy {
    /// The color that makes this one itself.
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
        case .scriptKiddie, .blackHat, .ransomer, .zeroDay: return Ink(0x4DF08A)
        }
    }

    /// In columns, for its shadow.
    var drawingWidth: Double {
        switch id {
        case .scopeCreep, .monolith: return 27
        case .dependencyHell: return 30
        case .deadline: return 24
        case .infiniteLoop: return 15
        default: return 12
        }
    }
}

/// Every enemy, put together from shaded shapes, lines, and a few words. Points are columns from its feet: right, then up.
struct EnemyDrawings {
    let clock: Double
    let isPassing: Bool

    func paint(_ id: Enemy.ID, _ color: Ink, on figure: inout Figure) {
        switch id {
        case .bug: bug(color, &figure)
        case .typo: typo(color, &figure)
        case .meetingInvite: meetingInvite(color, &figure)
        case .nullPointer: nullPointer(color, &figure)
        case .scopeCreep: scopeCreep(color, &figure)
        case .spaghettiCode: spaghettiCode(color, &figure)
        case .zombieProcess: zombieProcess(color, &figure)
        case .mergeConflict: mergeConflict(color, &figure)
        case .techDebt: techDebt(color, &figure)
        case .monolith: monolith(color, &figure)
        case .memoryLeak: memoryLeak(color, &figure)
        case .raceCondition: raceCondition(color, &figure)
        case .mysteryPackage: mysteryPackage(color, &figure)
        case .infiniteLoop: infiniteLoop(color, &figure)
        case .dependencyHell: dependencyHell(color, &figure)
        case .flakyTest: flakyTest(color, &figure)
        case .spamBot: spamBot(color, &figure)
        case .phishingEmail: phishingEmail(color, &figure)
        case .heisenbug: heisenbug(color, &figure)
        case .deadline: deadline(color, &figure)
        case .scriptKiddie, .blackHat, .ransomer, .zeroDay: break // Evil blobs. See GunslingerArt.
        }
    }

    private static let paper = Ink(0xEDEBE2), night = Ink(0x1A1D28), glow = Ink(0xFFD23F), bone = Ink(0xF3EEDC)

    /// Moves back and forth, for legs. Neighbors are out of step.
    private func step(_ number: Int) -> Double { sin(clock * 12 + Double(number) * 2.1) * 0.7 }

    private func legs(_ spots: [Double], from top: Double, _ color: Ink, width: Double = 0.9, _ figure: inout Figure) {
        for (index, x) in spots.enumerated() {
            figure.bar([(x, top), (x + step(index) * 0.6, top / 2), (x + step(index), 0.4)], width: width, color)
            figure.oval(x + step(index) + 0.3, 0.45, 1.1, 0.6, .solid(color.shaded(0.3)), weight: 0.3)
        }
    }

    // MARK: Fields

    private func bug(_ color: Ink, _ figure: inout Figure) {
        for side in [-1.0, 1] {
            for leg in 0..<3 {
                let reach = 5.6 + Double(leg % 2) * 1.2, high = 2.4 + Double(leg) * 1.3
                figure.bar([(side * 3, high), (side * reach, high + 1.6), (side * (reach + 1.2) + step(leg), Double(leg) * 0.9 + 0.2)], isSmooth: false, width: 0.55, color.shaded(0.55), weight: 0.28)
            }
            figure.bar([(side * 1.4, 7.6), (side * 2.6, 10), (side * 4, 10.6 + step(4) * 0.4)], width: 0.35, color.shaded(0.4), weight: 0.25)
            figure.oval(side * 4, 10.6 + step(4) * 0.4, 0.6, 0.6, .round(color), weight: 0.25)
        }
        figure.oval(0, 4.6, 5.4, 3.9, .round(color))
        // The wings meet in the middle.
        figure.line([(0, 8.3), (0.15, 5), (0, 0.9)], isSmooth: true, width: 0.4, color.shaded(0.75))
        for (x, up, size) in [(-3.2, 6.2, 0.8), (3.1, 6.3, 0.85), (-3.7, 3.5, 0.6), (3.8, 3.4, 0.6)] {
            figure.oval(x, up, size, size, .flat(color.shaded(0.7)), weight: 0)
        }
        figure.oval(0, 3.4, 3.6, 2.3, .round(Self.night.lit(0.12)), weight: 0.35)
        for side in [-1.0, 1] { figure.eye(side * 1.7, 3.6, size: 0.95, Self.glow, isAngry: true) }
    }

    /// A key that fell off a keyboard.
    private func typo(_ color: Ink, _ figure: inout Figure) {
        legs([-2.2, 2.2], from: 2.2, Ink(0x7C8196), width: 0.7, &figure)
        figure.box(-5.4, 1.7, 5.4, 8.6, corner: 1.1, .solid(color.shaded(0.35)))
        figure.box(-4.5, 3, 4.5, 8.3, corner: 0.8, .down(color.lit(0.5), color.shaded(0.08)), weight: 0.2)
        figure.write("teh", 0, 6, size: 2.3, Self.night)
        // Somebody noticed.
        let squiggle = (0...8).map { index -> (Double, Double) in
            let up = index % 2 == 0 ? 4.28 : 3.72
            return (-3.6 + Double(index) * 0.9, up)
        }
        figure.line(squiggle, isSmooth: true, width: 0.42, Ink(0xF03A3A))
    }

    /// A page from a calendar.
    private func meetingInvite(_ color: Ink, _ figure: inout Figure) {
        figure.box(-5.9, 0.3, 5.9, 9, corner: 0.7, .down(Self.paper, Self.paper.shaded(0.3)))
        figure.shape([(-5.9, 6.4), (5.9, 6.4), (5.9, 8.3), (5.2, 9), (-5.2, 9), (-5.9, 8.3)], .down(color.lit(0.2), color.shaded(0.2)), weight: 0.2)
        figure.write("SYNC?", 0, 7.7, size: 1.25, .white)
        let columns = [-3.0, 0, 3].map { x -> [(Double, Double)] in [(x, 1), (x, 6)] }, rows = [2.4, 4.3].map { up -> [(Double, Double)] in [(-5.3, up), (5.3, up)] }
        figure.lines(columns + rows, width: 0.14, color, opacity: 0.35)
        for side in [-1.0, 1] {
            figure.bar([(side * 4.6, 8.2), (side * 4.6, 10.2)], width: 0.7, Ink(0xB9C1D4), weight: 0.3)
            figure.eye(side * 2.4, 4.4, size: 0.85, color.lit(0.35), slant: side * 0.15)
        }
        figure.line([(-1.6, 1.9), (0, 1.5), (1.6, 1.9)], isSmooth: true, width: 0.5, Self.night)
    }

    /// A ghost with nothing inside.
    private func nullPointer(_ color: Ink, _ figure: inout Figure) {
        figure.glow(0, 5, radius: 11, color, 0.3)
        let hem = (0...8).map { index -> (Double, Double) in
            let fold = index % 2 == 0 ? 0.2 : 2.1, flutter = sin(clock * 6 + Double(index)) * 0.4
            return (4.7 - Double(index) * 1.175, fold + flutter)
        }
        let head: [(Double, Double)] = [(-4.7, 5), (-4, 8.6), (0, 10.8), (4, 8.6), (4.7, 5)]
        let veil: [Picture.Stop] = [.init(color.lit(0.55), 0.95), .init(color, 0.92, at: 0.5), .init(color.shaded(0.35), 0.6, at: 1)]
        figure.shape(head + hem, isSmooth: true, .down(veil))
        for side in [-1.0, 1] {
            figure.oval(side * 1.7, 7, 1, 1.5, .flat(Self.night), weight: 0)
            figure.oval(side * 1.7, 6.7, 0.35, 0.45, .flat(color.lit(0.7)), weight: 0)
            figure.bar([(side * 4.2, 5.2), (side * 6, 5.9 + step(1) * 0.7)], width: 1, color, weight: 0.35)
        }
        figure.oval(0, 4.7, 0.7, 0.9, .flat(Self.night), weight: 0)
        figure.write("nil", 0, 2.9, size: 1.25, .white, opacity: 0.8)
    }

    /// A heap that keeps growing. Things get added to it while you watch.
    private func scopeCreep(_ color: Ink, _ figure: inout Figure) {
        for (index, x) in [-10.5, -6.2, -2, 2.2, 6.4, 10.6].enumerated() {
            figure.bar([(x * 0.9, 3), (x + step(index) * 0.5, 1.6), (x * 1.12 + step(index), 0)], width: 1.6, color.shaded(0.35))
        }
        let breath = sin(clock * 2) * 0.3
        for (x, up, wide, high) in [(-8.2, 6.2, 6, 5), (8.4, 6, 6, 4.8), (-3.5, 10.5, 6, 5), (4.6, 10, 6, 5)] as [(Double, Double, Double, Double)] {
            figure.oval(x, up + breath, wide, high, .round(color.shaded(0.12)))
        }
        figure.oval(0, 6.6, 11.6, 5.8 + breath, .round(color))
        for (x, up, size) in [(-9.6, 4, 0.9), (-6.4, 10.8, 0.8), (9.8, 5.2, 1), (6.9, 10.9, 0.7), (0.6, 12.4, 0.8), (10.4, 8, 0.6)] as [(Double, Double, Double)] {
            figure.oval(x, up, size, size, .round(color.shaded(0.35)), weight: 0)
        }
        for (x, up, tilt) in [(-1.6, 15.2, 0.3), (-10.8, 9.6, 1.2), (11.2, 10.8, 2.4)] as [(Double, Double, Double)] {
            let sway = sin(clock * 3 + tilt) * 0.4
            figure.box(x - 2.6, up - 1.2 + sway, x + 2.6, up + 1.2 + sway, corner: 0.4, .solid(Self.glow))
            figure.write("+1", x, up + sway, size: 1.6, Self.night)
        }
        for side in [-1.0, 1] { figure.eye(side * 4, 9.2, size: 1.9, Self.glow, isAngry: true) }
        figure.teeth(-7, 7, top: 5.9, depth: 3.6 + breath, count: 9, Self.bone)
    }

    // MARK: Woods

    private func spaghettiCode(_ color: Ink, _ figure: inout Figure) {
        legs([-2.6, 2.6], from: 2, color.shaded(0.2), &figure)
        figure.oval(0, 4.4, 5.8, 3.6, .round(color.shaded(0.35)))
        for noodle in 0..<7 {
            let height = 2.2 + Double(noodle) * 0.8, wide = 5.6 - abs(Double(noodle) - 2.6) * 0.65
            let path = (0...6).map { part -> (Double, Double) in
                let share = Double(part) / 6 * 2 - 1
                return (share * wide, height + sin(share * 5 + Double(noodle) * 1.8 + clock * 2.2) * 1.05)
            }
            figure.bar(path, width: 0.75, color, weight: 0.25)
        }
        // Meatballs that look at you.
        for side in [-1.0, 1] {
            let up = 9.3 + sin(clock * 3 + side) * 0.4
            figure.bar([(side * 1.5, 6), (side * 2.8, 7.4), (side * 2.4, up)], width: 0.6, color, weight: 0.25)
            figure.oval(side * 2.4, up, 1.8, 1.7, .round(Ink(0x9A5638)), weight: 0.35)
            figure.eye(side * 2.4, up, size: 0.8, .white, isAngry: true)
        }
        figure.oval(0, 4, 1.5, 1.1, .round(Ink(0xD64A3A)), weight: 0.35)
    }

    private func zombieProcess(_ color: Ink, _ figure: inout Figure) {
        let cloth = Ink(0x4E5A78)
        legs([-2, 1.8], from: 2.4, cloth.shaded(0.3), width: 1.2, &figure)
        figure.shape([(-3.6, 1.6), (-2.6, 2.3), (-1.5, 1.4), (0, 2.2), (1.3, 1.4), (2.3, 2.2), (3.6, 1.6), (3.3, 5.4), (-3.3, 5.4)], .solid(cloth))
        figure.write("-9", -0.4, 3.5, size: 1.3, .white, opacity: 0.85)
        for (index, up) in [4.6, 3.7].enumerated() {
            let reach = 7 + sin(clock * 3 + Double(index)) * 0.4
            figure.bar([(2.4, up), (4.8, up + 0.4), (reach, up + 0.1)], width: 1.15, color)
            figure.oval(reach, up + 0.1, 0.9, 0.8, .round(color), weight: 0.3)
        }
        figure.box(-3.8, 5, 3.5, 11, corner: 1.4, .solid(color))
        // A lid that was put back on, more or less.
        figure.shape([(-3.6, 9.6), (3.4, 9.9), (2.6, 11.6), (-2.4, 11.6)], .solid(color.shaded(0.25)), weight: 0.3)
        figure.lines([-2.2, -0.7, 0.8, 2.2].map { x in [(x, 9.2), (x + 0.2, 10.3)] }, width: 0.3, Self.night)
        figure.eye(1.7, 7.9, size: 1.05, Self.glow)
        figure.lines([[(-2.4, 7.3), (-1.2, 8.5)], [(-2.4, 8.5), (-1.2, 7.3)]], width: 0.45, Self.night)
        figure.line([(-2.4, 6), (2.6, 6.2)], width: 0.6, Self.night)
        figure.lines([-1.6, -0.4, 0.8, 1.9].map { x in [(x, 5.6), (x, 6.6)] }, width: 0.22, Self.bone)
    }

    /// Two halves that don't agree.
    private func mergeConflict(_ color: Ink, _ figure: inout Figure) {
        let blue = Ink(0x4C93F2), pull = 0.35 + abs(sin(clock * 4)) * 0.5
        let tear: [(Double, Double)] = [(0, 0.4), (0.9, 1.9), (-0.6, 3.4), (0.9, 5), (-0.6, 6.6), (0.6, 8.2), (0, 9.4)]
        figure.shape([(-3.6, 9.4), (-6.4, 4.9), (-3.6, 0.4)] + tear.map { ($0.0 - pull, $0.1) }, .solid(blue))
        figure.shape([(3.6, 9.4), (6.4, 4.9), (3.6, 0.4)] + tear.map { ($0.0 + pull, $0.1) }, .solid(color))
        figure.line(tear, width: 0.45, Self.glow)
        figure.write("<<<", -3, 7.6, size: 1.2, .white, opacity: 0.85)
        figure.write(">>>", 3, 7.6, size: 1.2, .white, opacity: 0.85)
        figure.eye(-2.8, 5.2, size: 1.05, .white, slant: 0.45)
        figure.eye(2.9, 5.2, size: 1.05, .white, slant: -0.45)
        figure.line([(-3.9, 2.4), (-2.6, 1.9), (-1.5, 2.5)], isSmooth: true, width: 0.5, Self.night)
        figure.line([(1.6, 1.8), (2.8, 2.7), (4, 2)], isSmooth: true, width: 0.5, Self.night)
    }

    /// A bag of money that belongs to somebody else.
    private func techDebt(_ color: Ink, _ figure: inout Figure) {
        figure.shape([(-1.8, 8.6), (-3.2, 11.4), (-1, 10.6), (0, 11.8), (1, 10.6), (3.2, 11.4), (1.8, 8.6)], .solid(color.lit(0.1)))
        figure.shape([(-2.2, 8.6), (-6, 5.4), (-6.8, 2.2), (-5, 0.3), (0, 0), (5, 0.3), (6.8, 2.2), (6, 5.4), (2.2, 8.6), (0, 9)], isSmooth: true, .round(color))
        figure.bar([(-2.3, 8.7), (0, 8.2), (2.3, 8.7)], width: 0.9, Ink(0xD94A4A), weight: 0.3)
        for side in [-1.0, 1] { figure.eye(side * 2.2, 5.5, size: 1.05, Self.glow, isAngry: true) }
        figure.write("-20%", 0, 2.6, size: 1.7, .white)
    }

    /// Old, huge, and nobody dares to touch it.
    private func monolith(_ color: Ink, _ figure: inout Figure) {
        figure.shape([(12.6, 0), (14.8, 1.6), (14.8, 19.6), (12.6, 18.4)], .down(color.shaded(0.45), color.shaded(0.75)))
        figure.shape([(-12.6, 18.4), (12.6, 18.4), (14.8, 19.6), (-10, 19.6)], .flat(color.lit(0.3)))
        figure.shape([(-13, 0), (12.6, 0), (12.6, 18.4), (-12.6, 18.4)], .solid(color))
        figure.lines([
            [(-12.6, 13.6), (-8, 13.4), (-7.4, 16), (-7.6, 18.2)], [(12.4, 12), (8.6, 12.4), (7.6, 15.6), (8, 18.2)], [(-12.8, 5.2), (-9, 5.6), (-8.2, 2.4), (-9, 0.2)],
            [(12.4, 6), (9.2, 5.4), (8.6, 0.2)], [(-1.2, 18.2), (-0.4, 15.6), (1.4, 14.2)],
        ], width: 0.5, color.shaded(0.75))
        figure.lines([[(-12.3, 13.1), (-8.2, 12.9)], [(8.9, 11.9), (12.2, 11.5)], [(-12.4, 4.7), (-9.2, 5.1)]], width: 0.22, color.lit(0.45))
        for (x, wide) in [(-9.4, 3.4), (3, 2.6), (9.8, 3)] {
            figure.shape([(x - wide, 18.8), (x - wide * 0.7, 17), (x - wide * 0.2, 17.8), (x + wide * 0.3, 16.4), (x + wide, 18.8)], isSmooth: true, .solid(Ink(0x4E9A5B)), weight: 0.25)
        }
        let heat = 0.75 + 0.25 * sin(clock * 3)
        for side in [-1.0, 1] {
            figure.box(side * 5 - 2.6, 10, side * 5 + 2.6, 14, .flat(Self.night), weight: 0.3)
            figure.box(side * 5 - 1.7, 10.8, side * 5 + 1.7, 13.2, .down(Self.glow, Ink(0xF2701D)), weight: 0)
            figure.oval(side * 5 - side * 0.5, 12, 0.7, 0.9, .flat(Self.night), weight: 0)
            figure.glow(side * 5, 12, radius: 7, Ink(0xF2701D), 0.3 * heat)
        }
        figure.teeth(-7.4, 7.4, top: 8, depth: 4, count: 9, Self.bone)
        figure.write("EST. 1998", -0.4, 1.9, size: 1.35, color.shaded(0.75))
        figure.write("EST. 1998", -0.5, 2.1, size: 1.35, color.lit(0.45))
    }

    // MARK: Swamp

    /// A drop of water with worried eyes that swells the longer it lives.
    private func memoryLeak(_ color: Ink, _ figure: inout Figure) {
        for drip in 0..<5 {
            let age = (clock * 0.9 + Double(drip) / 5).truncatingRemainder(dividingBy: 1), side = drip % 2 == 0 ? -1.0 : 1
            figure.oval(side * (4.6 + age * 3), 2.4 * (1 - age * age), 0.55, 0.7, .flat(color.lit(0.3), 1 - age), weight: 0)
        }
        figure.oval(0, 0.5, 7, 1.1, .flat(color.shaded(0.3), 0.6), weight: 0)
        let wobble = sin(clock * 5) * 0.35
        figure.shape([(0, 11.4), (-1.6, 8.8), (-4.8 - wobble, 5.6), (-5 - wobble, 2.6), (-3, 0.5), (0, 0.1), (3, 0.5), (5 + wobble, 2.6), (4.8 + wobble, 5.6), (1.6, 8.8)], isSmooth: true, .round(color))
        figure.line([(-3.7, 5.8), (-4.1, 3.8), (-3.4, 2)], isSmooth: true, width: 0.6, .white, opacity: 0.6)
        for side in [-1.0, 1] {
            figure.oval(side * 1.8, 5.2, 1.25, 1.6, .down(.white, Ink(0xD6EAF6)), weight: 0.25)
            figure.oval(side * 1.8, 4.9, 0.6, 0.8, .flat(Self.night), weight: 0)
            figure.line([(side * 1, 7.7), (side * 2.8, 7)], width: 0.4, Self.night)
        }
        figure.oval(0, 2.6, 0.9, 0.7, .flat(Self.night), weight: 0)
        figure.write("0x7f", 0, 1.1, size: 0.9, .white, opacity: 0.6)
    }

    /// A race car that never brakes.
    private func raceCondition(_ color: Ink, _ figure: inout Figure) {
        for line in 0..<3 {
            let reach = 2 + sin(clock * 20 + Double(line) * 2) * 1.2
            figure.line([(-6.4, 3 + Double(line) * 1.8), (-6.8 - reach, 3 + Double(line) * 1.8)], width: 0.35, color.lit(0.4), opacity: 0.6)
        }
        figure.shape([(-6.4, 8), (-6.6, 5), (-5.2, 4.8), (-4.8, 8)], .solid(color.shaded(0.3)))
        figure.shape([(-6, 2), (-5.6, 5), (-2.8, 6), (-1.4, 9), (2, 9), (4, 6), (6.8, 4.4), (7.2, 2)], .solid(color))
        figure.shape([(-2, 6), (-0.9, 8.3), (1.7, 8.3), (3.2, 6)], .down(Ink(0xBDE6FF), Ink(0x34506E)), weight: 0.25)
        // Checkered along the side.
        figure.shapes((0..<12).map { index in
            let x = -5.4 + Double(index / 2) * 1.6 + (index % 2 == 0 ? 0 : 0.8), up = index % 2 == 0 ? 3.2 : 2.5
            return [(x, up), (x + 0.8, up), (x + 0.8, up + 0.7), (x, up + 0.7)]
        }, .flat(.white, 0.9))
        for x in [0.1, 2] { figure.eye(x, 6.9, size: 0.62, Self.glow, isAngry: true, slant: x < 1 ? -0.4 : 0.4) }
        for x in [-3.6, 4.2] {
            figure.oval(x, 1.5, 1.8, 1.7, .round(Ink(0x2C2F3A)), weight: 0.35)
            let spin = clock * 14
            figure.lines((0..<3).map { spoke in
                let angle = spin + Double(spoke) * .pi / 3
                return [(x - cos(angle), 1.5 - sin(angle)), (x + cos(angle), 1.5 + sin(angle))]
            }, width: 0.25, Ink(0xB9C1D4))
        }
    }

    /// You didn't order this.
    private func mysteryPackage(_ color: Ink, _ figure: inout Figure) {
        let lid = abs(sin(clock * 5)) * 0.8
        figure.shape([(5.2, 0.3), (7, 1.5), (7, 8.6), (5.2, 7.6)], .down(color.shaded(0.4), color.shaded(0.7)))
        figure.box(-5.8, 0.3, 5.2, 7.6, .solid(color))
        figure.box(-1.4, 0.3, 0.8, 7.6, .down(Ink(0xF0DDAE), Ink(0xB39A66)), weight: 0)
        figure.shape([(-5.8, 6.2), (5.2, 6.2), (7, 7.2), (-4, 7.2)], .flat(Self.night), weight: 0.2)
        figure.shape([(-6.1, 7.4 + lid), (5.5, 7.4 + lid), (7.3, 8.9 + lid * 1.4), (-4.2, 8.9 + lid * 1.4)], .solid(color.lit(0.18)))
        for side in [-1.0, 1] { figure.eye(-0.3 + side * 2.9, 4.8, size: 1.05, Self.glow, slant: side * 0.45) }
        figure.write("TNT?", -0.3, 2.1, size: 1.5, Ink(0xB02020))
        figure.bar([(0.6, 8.8 + lid * 1.2), (1.4, 10.4), (2.6, 10.8)], width: 0.35, Ink(0xD8D2C0), weight: 0.2)
        figure.glow(2.7, 10.9, radius: 4, Ink(0xF2701D), 0.6 + 0.3 * sin(clock * 25))
        figure.oval(2.7, 10.9, 0.55, 0.55, .flat(Self.glow), weight: 0)
    }

    private func infiniteLoop(_ color: Ink, _ figure: inout Figure) {
        /// Along the lying eight, from 0 to 1.
        func spot(_ share: Double) -> (Double, Double) {
            let angle = share * 2 * .pi, narrow = 1 + 0.35 * sin(angle) * sin(angle)
            return (cos(angle) * 6.6 / narrow, 4.6 + sin(angle) * cos(angle) * 6.6 / narrow)
        }
        let path = (0..<24).map { spot(Double($0) / 24) }
        figure.line(path, isSmooth: true, isClosed: true, width: 3.5, figure.edge)
        figure.line(path, isSmooth: true, isClosed: true, width: 2.7, color.shaded(0.25))
        figure.line(path.map { ($0.0 - 0.15, $0.1 + 0.4) }, isSmooth: true, isClosed: true, width: 1.3, color.lit(0.12))
        figure.line(path.map { ($0.0 - 0.2, $0.1 + 0.8) }, isSmooth: true, isClosed: true, width: 0.35, color.lit(0.6))
        // Something that runs around and around.
        for runner in 0..<3 {
            let share = clock * 0.55 + Double(runner) / 3, at = spot(share), next = spot(share + 0.015)
            let angle = atan2(next.1 - at.1, next.0 - at.0)
            let arrow = [0, 2.4, -2.4].map { corner -> (Double, Double) in (at.0 + cos(angle + corner), at.1 + sin(angle + corner)) }
            figure.shape(arrow, .flat(.white, 0.9), weight: 0)
        }
        for x in [-4.9, -2.5] { figure.eye(x, 6.9, size: 0.95, Self.glow, isAngry: true, slant: x < -4 ? -0.4 : 0.4) }
    }

    /// Everything needs something else.
    private func dependencyHell(_ color: Ink, _ figure: inout Figure) {
        let heads: [(x: Double, up: Double, size: Double)] = [(-11, 15 + sin(clock * 2) * 0.6, 1), (11, 15 + sin(clock * 2 + 2) * 0.6, 1), (0, 17.4 + sin(clock * 2 + 4) * 0.6, 1.2)]
        for (index, x) in [-9.0, 0, 9].enumerated() {
            figure.shape([(x - 3, 3), (x + 3, 3), (x + 3.6 + step(index) * 0.4, 0), (x - 3.6 + step(index) * 0.4, 0)], .solid(color.shaded(0.4)))
            figure.lines([-2.0, 0, 2].map { claw in [(x + claw + step(index) * 0.4, 0.2), (x + claw * 1.2 + step(index) * 0.4, 1.2)] }, width: 0.5, Self.bone)
        }
        for head in heads { figure.bar([(head.x * 0.35, 6), (head.x * 0.95, 9.5), (head.x, head.up - 1)], width: 3, color.shaded(0.12)) }
        figure.shape([(-13, 3), (-12, 7), (-6, 9.6), (0, 10), (6, 9.6), (12, 7), (13, 3), (9, 1), (0, 0.6), (-9, 1)], isSmooth: true, .round(color))
        figure.box(-9.6, 2.7, 9.6, 7.4, corner: 0.7, .down(Ink(0x12141D), Ink(0x232738)), weight: 0.3)
        figure.write("npm install", 0, 6.2, size: 1.35, Ink(0x7CF09A))
        figure.write("1,482", 0, 3.95, size: 1.35, .white, opacity: 0.8)
        for head in heads {
            let size = head.size
            func at(_ points: [(Double, Double)], mirrored side: Double = 1) -> [(Double, Double)] {
                points.map { point in (head.x + side * point.0 * size, head.up + point.1 * size) }
            }
            for side in [-1.0, 1] { figure.shape(at([(1.6, 2), (3.6, 5), (3.2, 1.2)], mirrored: side), .solid(Self.bone.shaded(0.15)), weight: 0.3) }
            let skull: [(Double, Double)] = [(-3.9, 1.2), (-2, 3.2), (2, 3.2), (3.9, 1.2), (3, -2.6), (0, -3.4), (-3, -2.6)]
            figure.shape(at(skull), isSmooth: true, .round(color.lit(0.06)))
            for side in [-1.0, 1] { figure.eye(head.x + side * 1.5 * size, head.up + 0.9 * size, size: 0.95 * size, Self.glow, isAngry: true, slant: side * 0.5) }
            figure.teeth(head.x - 2.3 * size, head.x + 2.3 * size, top: head.up - 0.7 * size, depth: 1.6 * size, count: 5, Self.bone)
        }
    }

    // MARK: Cave

    /// Green, red, green, red.
    private func flakyTest(_ red: Ink, _ figure: inout Figure) {
        let color = isPassing ? Ink(0x3FCB74) : red
        legs([-2.2, 2.2], from: 2, Ink(0x59607A), &figure)
        for side in [-1.0, 1] { figure.bar([(side * 4.6, 5.2), (side * 6.6, 5.6 + step(3) * 0.6)], width: 0.8, Ink(0x59607A)) }
        figure.box(-5, 1.6, 5, 11, corner: 1.2, .solid(Ink(0x59607A)))
        figure.box(-4.1, 2.5, 4.1, 10.2, corner: 0.8, .down(color.shaded(0.72), color.shaded(0.5)), weight: 0.25)
        figure.glow(0, 6, radius: 10, color, 0.35)
        for side in [-1.0, 1] { figure.eye(side * 1.9, 8.2, size: 0.85, color.lit(0.35), isAngry: !isPassing) }
        if isPassing {
            figure.line([(-2, 5), (-0.6, 3.5), (2.2, 6.4)], width: 1, color.lit(0.25))
        } else {
            figure.lines([[(-1.6, 3.4), (1.6, 6.4)], [(-1.6, 6.4), (1.6, 3.4)]], width: 1, color.lit(0.25))
        }
    }

    private func spamBot(_ color: Ink, _ figure: inout Figure) {
        figure.bar([(0, 9.6), (0, 11.6)], width: 0.4, color, weight: 0.25)
        figure.glow(0, 12, radius: 5, Ink(0xFF4B4B), 0.4 + 0.3 * sin(clock * 8))
        figure.oval(0, 12, 0.9, 0.9, .round(Ink(0xFF4B4B)), weight: 0.3)
        for side in [-1.0, 1] {
            figure.bar([(side * 5.2, 5.4), (side * 7, 4.6), (side * 7.2, 6.4 + step(side > 0 ? 1 : 2) * 0.8)], isSmooth: false, width: 0.8, color.shaded(0.2))
        }
        for x in [-3.6, 0, 3.6] { figure.oval(x, 1, 1.3, 1, .round(Ink(0x2C2F3A)), weight: 0.35) }
        figure.box(-5.6, 1.6, 5.6, 10, corner: 0.9, .solid(color))
        figure.shapes([(-4.8, 9.2), (4.8, 9.2), (-4.8, 2.4), (4.8, 2.4)].map { ovalPoints(x: $0.0, y: $0.1, halfWidth: 0.3, halfHeight: 0.3) }, isSmooth: true, .flat(color.shaded(0.6)))
        for side in [-1.0, 1] {
            figure.box(side * 2.3 - 1.6, 6.2, side * 2.3 + 1.6, 8.8, .flat(Self.night), weight: 0.2)
            let look = sin(clock * 1.7) * 0.6
            figure.box(side * 2.3 - 0.7 + look, 6.8, side * 2.3 + 0.7 + look, 8.2, .flat(Ink(0xFF7A3D)), weight: 0)
        }
        figure.box(-4, 4.4, 4, 5.4, .flat(Self.night), weight: 0.15)
        figure.lines(stride(from: -3.0, through: 3, by: 1).map { x -> [(Double, Double)] in [(x, 4.4), (x, 5.4)] }, width: 0.25, color.lit(0.2))
        figure.write("$ $ $", 0, 3, size: 1.3, Self.glow)
    }

    /// Looks like a letter. Mind the hook.
    private func phishingEmail(_ color: Ink, _ figure: inout Figure) {
        figure.line([(6.6, 14), (6.8, 6.4), (5.4, 5.2), (4.2, 6.4), (4.7, 7.2)], isSmooth: true, width: 0.9, figure.edge)
        figure.box(-6, 0.3, 5.4, 8.6, corner: 0.4, .solid(color.shaded(0.06)))
        figure.lines([[(-5.7, 0.8), (-1.6, 4.6)], [(5.1, 0.8), (1, 4.6)]], width: 0.3, color.shaded(0.45))
        figure.shape([(-6, 8.4), (5.4, 8.4), (1, 4.7), (-0.3, 4), (-1.6, 4.7)], .down(color.lit(0.6), color.shaded(0.22)), weight: 0.3)
        for side in [-1.0, 1] { figure.eye(-0.3 + side * 1.9, 6.7, size: 0.95, Ink(0xE8432F), isAngry: true, slant: side * 0.45) }
        figure.teeth(-3.3, 2.7, top: 3.4, depth: 2, count: 6, .white)
        figure.line([(6.6, 14), (6.8, 6.4), (5.4, 5.2), (4.2, 6.4), (4.7, 7.2)], isSmooth: true, width: 0.45, Ink(0xC9D2E6))
    }

    /// Changes when you look at it.
    private func heisenbug(_ color: Ink, _ figure: inout Figure) {
        let shift = sin(clock * 9) * 0.5
        // It is in more than one place.
        for side in [-1.0, 1] { figure.oval(side * (1.5 + shift), 4.6, 5, 3.8, .flat(color, 0.22), weight: 0) }
        for side in [-1.0, 1] {
            for leg in 0..<2 {
                figure.bar([(side * 3, 2.8), (side * (4.6 + Double(leg)), 2.4), (side * (4.4 + Double(leg) * 1.8) + step(leg), 0)], isSmooth: false, width: 0.55, color.shaded(0.5), weight: 0.28)
            }
            figure.bar([(side * 1.6, 7.8), (side * 2.8, 9.8)], width: 0.35, color.shaded(0.3), weight: 0.25)
            figure.write("?", side * 3.1, 11.2 + shift * side, size: 1.8, color.lit(0.4))
        }
        figure.oval(0, 4.7, 5, 3.9, .round(color), weight: 0.4)
        figure.line([(0, 8.4), (-0.2, 6.8)], width: 0.35, color.shaded(0.7))
        figure.write("?", 0, 2.6, size: 1.9, .white, opacity: 0.75)
        for side in [-1.0, 1] { figure.eye(side * 2, 5.3, size: 1.1, .white) }
    }

    /// It is closer than you think.
    private func deadline(_ color: Ink, _ figure: inout Figure) {
        let ring = sin(clock * 38) * 0.35
        for side in [-1.0, 1] {
            figure.bar([(side * 7, 3.6), (side * 9.4, 0.5)], width: 1.5, color.shaded(0.3))
            figure.bar([(side * 5.6, 17), (side * 6.6, 19)], width: 0.8, color.shaded(0.3))
            figure.shape([(side * 3.4 + ring, 18.6), (side * 4.6 + ring, 21.6), (side * 8 + ring, 21.8), (side * 10.4 + ring, 19), (side * 10 + ring, 17)], isSmooth: true, .round(color))
        }
        figure.bar([(0, 18), (ring * 2, 21)], width: 0.7, color)
        figure.oval(ring * 2, 21.4, 1.3, 1, .round(Ink(0xD94A4A)), weight: 0.35)
        figure.oval(0, 10, 11, 9.6, .round(color), weight: 0.6)
        figure.oval(0, 10, 9.3, 8.1, .rings([.init(Self.paper.lit(0.4)), .init(Self.paper, at: 0.6), .init(Self.paper.shaded(0.35), at: 1)]), weight: 0.35)
        figure.lines((0..<12).map { hour in
            let angle = Double(hour) * .pi / 6
            return [(cos(angle) * 8.4, 10 + sin(angle) * 7.3), (cos(angle) * 7.7, 10 + sin(angle) * 6.7)]
        }, width: 0.4, Self.night)
        for (text, x, up) in [("XII", 0.0, 16), ("III", 6.5, 10), ("VI", 0, 3.6), ("IX", -6.6, 10)] { figure.write(text, x, up, size: 1.1, Self.night) }
        // The hands are its eyebrows. They are not happy.
        let red = Ink(0xD8372B)
        for side in [-1.0, 1] {
            figure.eye(side * 3.2, 11.3, size: 1.55, red, isAngry: true)
            figure.line([(0, 12), (side * 5.4, 14.6 + sin(clock * 6) * 0.3)], width: 0.8, Self.night)
        }
        figure.oval(0, 12, 0.7, 0.7, .flat(red), weight: 0.2)
        figure.teeth(-5, 5, top: 8.6, depth: 3.2, count: 7, .white)
    }
}
