import Foundation

/// The title: the name stands in the lake, somebody looks at a light, and the lake shows it all again.
struct TitleScreen {
    let menu: Menu<Adventure.TitleChoice>
    let heroClass: HeroClass?
    let ending: Ending?
    let clock: Double

    func painted() -> Pen {
        let eye = Eye(at: Vector(75, 15, 118), lookingDown: 0.05, spread: 0.72)
        var world = PlaceArt.of(.backlogFields).diorama(eye: eye, clock: clock)
        // To the right of the name.
        world.skyShift = -0.36
        world.solids.removeAll { $0.middle.z < 24 && (-24...150).contains($0.middle.x) }
        world.add(BlockLetters.model("BLOBHAUS", size: 2.7, Material(Ink(0xD8DCE8), 0.72, edge: Ink(0xFFC45C), polish: 0.5)), at: Vector(62, 4, -14))
        world.lamp(at: Vector(20, 24, 12), Ink(0xFFB870), reach: 36, 0.9)
        HeroFigure(heroClass: heroClass, clock: clock).add(to: &world, at: Vector(108, 0, 62), facing: Heading(0.3, -0.95), size: 0.85)
        LanternFigure(clock: clock, flame: ending == nil ? 0.6 : 1).add(to: &world, at: Vector(95, 0, 68))
        var pen = Pen(on: world.printed())
        pen.writeClearly("THE CROOKED LIGHT", left: 16, y: 26.3, size: 1.9, pen.tone.fire)
        pen.shade(left: 11, top: menu.top - 1.6, right: 72, bottom: menu.top + Double(menu.rows.count) * 2 - 0.2, to: 0.15)
        PanelArt(clock: clock).paint(menu, size: 1.6, with: &pen)
        PanelArt(clock: clock).keys([("ARROWS", "pick"), ("SPACE", "go"), ("H", "go home")], with: &pen)
        return pen
    }
}

/// Three books on a shelf. Each is a story of its own.
struct StoriesScreen {
    let shelf: Bookshelf
    let menu: Menu<Int>
    let toErase: Int?
    let clock: Double

    func painted() -> Pen {
        var pen = Backstage.pen(clock: clock)
        let tone = pen.tone, panel = PanelArt(clock: clock)
        pen.writeClearly("STORIES", x: 75, y: 5, size: 2.6, tone.gray(1))
        pen.writeClearly("Each one saves by itself, after every fight, find, and purchase.", x: 75, y: 7.6, tone.gray(0.6))
        for (index, story) in shelf.stories.enumerated() {
            let y = menu.spot(of: index).y, isHere = index == menu.cursor, color = story?.heroClass?.color ?? HeroFigure.plain
            pen.box(left: 22, top: y - 3.4, right: 128, bottom: y + 3.4, isHere ? tone.fire : nil)
            pen.write("\(index + 1)", left: 27, y: y, size: 3, tone.gray(isHere ? 1 : 0.5))
            guard let story else {
                pen.write("Nothing written yet", left: 42, y: y - 0.8, size: 1.5, tone.gray(isHere ? 0.8 : 0.45))
                pen.write("Begin here.", left: 42, y: y + 1.2, tone.gray(0.5))
                continue
            }
            pen.write(story.summary, left: 42, y: y - 1.1, size: 1.5, isHere ? color : tone.gray(0.7))
            pen.write("\(story.seen.count) of \(Moment.allCases.count) scenes    \(story.pages.count) of \(Notebook.pages.count) pages    \(story.charms.count) of \(Charm.allCases.count) charms", left: 42, y: y + 1.2, tone.gray(0.6))
            if toErase == index { panel.notice("Press \(Buttons.current.erase) again to erase it. There is no way back.", y: y + 3.4, tone.danger, with: &pen) }
        }
        panel.keys([("ARROWS", "pick"), ("SPACE", "open"), ("C", "erase"), ("ESC", "back")], with: &pen)
        return pen
    }
}

struct SettingsScreen {
    let menu: Menu<Adventure.Setting>
    let clock: Double

    func painted() -> Pen {
        var pen = Backstage.pen(clock: clock)
        let tone = pen.tone, panel = PanelArt(clock: clock)
        pen.box(left: 36, top: 7, right: 114, bottom: 39)
        pen.write("SETTINGS", x: 75, y: 10, size: 2.2, tone.gray(1))
        panel.paint(menu, size: 1.4, with: &pen)
        pen.write(menu.current?.hint ?? "", x: 75, y: 36.8, tone.gray(0.7))
        panel.keys([("UP/DOWN", "pick"), ("LEFT/RIGHT", "change"), ("ESC", "done")], with: &pen)
        return pen
    }
}

/// On the left what there is, on the right what it says.
struct NotebookScreen {
    let menu: Menu<Adventure.NotebookEntry>
    let journey: Journey
    let clock: Double

    func painted() -> Pen {
        var pen = Backstage.pen(clock: clock)
        let tone = pen.tone, panel = PanelArt(clock: clock)
        pen.box(left: 3, top: 2, right: 64, bottom: 43.4)
        pen.write("NOTEBOOK", left: 7, y: 4.4, size: 1.8, tone.fire)
        pen.write("Pages come from locked chests. Below them, what you saw.", left: 7, y: 6.8, size: 0.95, tone.gray(0.55))
        panel.paint(menu, size: 1, with: &pen)
        paintPage(with: &pen)
        panel.keys([("ARROWS", "leaf"), ("SPACE", "watch a scene again"), ("ESC", "close")], with: &pen)
        return pen
    }

    private func paintPage(with pen: inout Pen) {
        pen.page(left: 70, top: 2, right: 146, bottom: 43.4)
        switch menu.current?.choice {
        case .page(let number)? where journey.pages.contains(number): write("Page \(number + 1)", Notebook.pages[number], with: &pen)
        case .page?: write("", "Torn out. Somebody hid it well.", with: &pen)
        case .scene(let moment)?: write(moment.title, "Press \(Buttons.current.go) to watch it again.", with: &pen)
        case nil: break
        }
        // Where the charms hang.
        for (index, charm) in Charm.allCases.filter(journey.charms.contains).enumerated() {
            let y = 34 + Double(index) * 1.9
            pen.write(charm.name, left: 76, y: y, size: 1.05, Pen.paper)
            pen.write(charm.summary, left: 91, y: y, size: 0.95, Pen.paper, opacity: 0.6)
        }
    }

    private func write(_ title: String, _ text: String, with pen: inout Pen) {
        pen.write(title, left: 76, y: 6.6, size: 1.8, Pen.paper)
        for (row, line) in text.wrapped(to: 42).enumerated() { pen.write(line, left: 76, y: 11.3 + Double(row) * 1.9, size: 1.45, Pen.paper) }
    }
}

/// What came from the workroom. These are about real work.
struct LettersScreen {
    let letters: [Letter]
    let sparks: Int
    let clock: Double

    func painted() -> Pen {
        var pen = Backstage.pen(clock: clock)
        let tone = pen.tone
        pen.writeClearly("LETTERS FROM HOME", x: 75, y: 4.6, size: 2.2, tone.gray(1))
        pen.writeClearly("One for every job that an agent finished in the workroom. Each brought a spark. You have \(sparks).", x: 75, y: 7, tone.gray(0.6))
        for (index, letter) in letters.enumerated() {
            let y = 11.4 + Double(index) * 4.1
            pen.page(left: 19, top: y - 1.6, right: 131, bottom: y + 1.6)
            pen.write(letter.text, left: 23, y: y, size: 1.15, Pen.paper)
        }
        PanelArt(clock: clock).keys([("SPACE", "fold them up again")], with: &pen)
        return pen
    }
}

extension Pen {
    /// What is written by hand, in the color of old paper.
    static let paper = Ink(0xF2E6C8)

    /// A sheet of paper with a torn edge at the bottom.
    mutating func page(left: Double, top: Double, right: Double, bottom: Double) {
        let edge = Ink(0xA8997A)
        shade(left: left, top: top, right: right, bottom: bottom, to: 0.05)
        for x in stride(from: left, through: right, by: 1) {
            put(UInt8(ascii: "_"), x: x, y: top - 0.4, edge)
            put(Int(x) % 2 == 0 ? UInt8(ascii: "v") : UInt8(ascii: "V"), x: x, y: bottom + 0.1, edge)
        }
        for y in stride(from: top + 0.6, to: bottom, by: 1) { for x in [left, right] { put(UInt8(ascii: "|"), x: x, y: y, edge) } }
    }
}
