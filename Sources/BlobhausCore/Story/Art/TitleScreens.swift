import Foundation

/// The title: night, a hill, and somebody who looks at a light.
struct TitleScreen {
    let menu: Menu<Adventure.TitleChoice>
    let heroClass: HeroClass?
    let ending: Ending?
    let clock: Double

    func paint(on scene: inout Adventure.Scene) {
        let still = SetArt.titleBackdrop(scene.tone), white = Ink(0xF2EFE6)
        scene.look(at: still.picture, named: still.name)
        scene.display.with(colorfulness: Calm.lamplight) { brush in
            StoryPainter.paintStar(at: SetArt.farLight, Signal.repeating(at: clock), with: &brush)
            // The hill in front.
            brush.shape([(70, 46), (84, 41), (104, 38.4), (126, 37.6), (150, 38.8), (150, 46)], isSmooth: false, .down(Ink(0x1A1D28), SetArt.black))
            brush.line([(84, 41), (104, 38.4), (126, 37.6), (150, 38.8)], width: 0.3, Ink(0x9AA4C0), opacity: 0.4)
            var mochi = HeroArt(heroClass: heroClass, position: Position(x: 118, y: 39), clock: clock)
            mochi.turn = Heading(-0.35, -0.9)
            mochi.size = 1.15
            mochi.paint(with: &brush)
            LanternArt(position: Position(x: 133, y: 39), clock: clock, flame: ending == nil ? 0.5 : 1).paint(with: &brush)
        }
        for (across, down, color) in [(0.35, 0.22, SetArt.black), (0, 0, white)] { scene.display.write("BLOBHAUS", left: 13 + across, y: 10 + down, size: 7, color) }
        scene.display.write("THE CROOKED LIGHT", left: 13.5, y: 15.6, size: 2.2, scene.tone.fire)
        scene.display.line([(13, 18), (52, 18)], width: 0.25, white, opacity: 0.35)
        PanelArt(clock: clock).paint(menu, size: 1.7, with: &scene.display)
        PanelArt(clock: clock).keys([("ARROWS", "pick"), ("SPACE", "go"), ("H", "go home")], with: &scene.display)
    }
}

/// Three books on a shelf. Each is a story of its own.
struct StoriesScreen {
    let shelf: Bookshelf
    let menu: Menu<Int>
    let toErase: Int?
    let clock: Double

    func paint(on scene: inout Adventure.Scene) {
        let tone = scene.tone, panel = PanelArt(clock: clock)
        scene.look(at: PanelArt.wall(tone), named: "wall \(tone.name)")
        scene.display.write("STORIES", x: 75, y: 5, size: 2.6, tone.gray(1))
        scene.display.write("Each one saves by itself, after every fight, find, and purchase.", x: 75, y: 7.6, tone.gray(0.6))
        for (index, story) in shelf.stories.enumerated() {
            let y = menu.spot(of: index).y, isHere = index == menu.cursor, color = tone.tint(HeroArt.color(of: story?.heroClass))
            panel.box(left: 22, top: y - 3.4, right: 128, bottom: y + 3.4, isHere ? tone.fire : nil, with: &scene.display)
            scene.display.write("\(index + 1)", left: 27, y: y, size: 3, tone.gray(isHere ? 1 : 0.5))
            guard let story else {
                scene.display.write("Nothing written yet", left: 50, y: y - 0.8, size: 1.5, tone.gray(isHere ? 0.8 : 0.45))
                scene.display.write("Begin here.", left: 50, y: y + 1.2, tone.gray(0.5))
                continue
            }
            var art = HeroArt(heroClass: story.heroClass, position: Position(x: 39, y: y + 2.2), clock: clock + Double(index))
            art.size = 0.8
            art.paint(with: &scene.display)
            scene.display.write(story.summary, left: 50, y: y - 1.1, size: 1.5, isHere ? color : tone.gray(0.7))
            scene.display.write("\(story.seen.count) of \(Moment.allCases.count) scenes    \(story.pages.count) of \(Notebook.pages.count) pages    \(story.charms.count) of \(Charm.allCases.count) charms", left: 50, y: y + 1.2, tone.gray(0.6))
            if toErase == index { panel.notice("Press \(Buttons.current.erase) again to erase it. There is no way back.", y: y + 3.4, tone.danger, with: &scene.display) }
        }
        panel.keys([("ARROWS", "pick"), ("SPACE", "open"), ("C", "erase"), ("ESC", "back")], with: &scene.display)
    }
}

struct SettingsScreen {
    let menu: Menu<Adventure.Setting>
    let clock: Double

    func paint(on scene: inout Adventure.Scene) {
        let tone = scene.tone, panel = PanelArt(clock: clock)
        scene.look(at: PanelArt.wall(tone), named: "wall \(tone.name)")
        panel.box(left: 36, top: 7, right: 114, bottom: 39, with: &scene.display)
        scene.display.write("SETTINGS", x: 75, y: 10, size: 2.2, tone.gray(1))
        panel.paint(menu, size: 1.4, with: &scene.display)
        scene.display.write(menu.current?.hint ?? "", x: 75, y: 36.8, tone.gray(0.7))
        panel.keys([("UP/DOWN", "pick"), ("LEFT/RIGHT", "change"), ("ESC", "done")], with: &scene.display)
    }
}

/// On the left what there is, on the right what it says.
struct NotebookScreen {
    let menu: Menu<Adventure.NotebookEntry>
    let journey: Journey
    let clock: Double

    func paint(on scene: inout Adventure.Scene) {
        let tone = scene.tone, panel = PanelArt(clock: clock)
        scene.look(at: PanelArt.wall(tone), named: "wall \(tone.name)")
        panel.box(left: 3, top: 2, right: 64, bottom: 43.4, with: &scene.display)
        scene.display.write("NOTEBOOK", left: 7, y: 4.4, size: 1.8, tone.fire)
        scene.display.write("Pages come from locked chests. Below them, what you saw.", left: 7, y: 6.8, size: 0.95, tone.gray(0.55))
        panel.paint(menu, size: 1, with: &scene.display)
        paintPaper(on: &scene)
        panel.keys([("ARROWS", "leaf"), ("SPACE", "watch a scene again"), ("ESC", "close")], with: &scene.display)
    }

    private func paintPaper(on scene: inout Adventure.Scene) {
        let paper = Ink(0xD9D2C0), ink = Ink(0x26242C)
        scene.display.shape([(71, 4), (145, 3.2), (146, 41.6), (70, 42.6)], .flat(scene.tone.shadow, 0.5))
        scene.display.shape([(70, 3.2), (144, 2.6), (145, 41), (69, 42)], .down(paper, paper.shaded(0.12)))
        scene.display.lines((0..<16).map { row in [Position(x: 75, y: 10.4 + Double(row) * 1.9), Position(x: 139, y: 10.2 + Double(row) * 1.9)] }, width: 0.12, ink, opacity: 0.18)
        switch menu.current?.choice {
        case .page(let number)? where journey.pages.contains(number):
            write("Page \(number + 1)", Notebook.pages[number], ink, on: &scene)
        case .page?: write("", "Torn out. Somebody hid it well.", ink.mixed(with: paper, 0.4), on: &scene)
        case .scene(let moment)?: write(moment.title, "Press \(Buttons.current.go) to watch it again.", ink, on: &scene)
        case nil: break
        }
        // Where the charms hang.
        for (index, charm) in Charm.allCases.filter(journey.charms.contains).enumerated() {
            let y = 34 + Double(index) * 1.9
            scene.display.write(charm.name, left: 76, y: y, size: 1.05, ink)
            scene.display.write(charm.summary, left: 91, y: y, size: 0.95, ink, opacity: 0.7)
        }
    }

    private func write(_ title: String, _ text: String, _ ink: Ink, on scene: inout Adventure.Scene) {
        scene.display.write(title, left: 76, y: 6.6, size: 1.8, ink)
        for (row, line) in text.wrapped(to: 42).enumerated() { scene.display.write(line, left: 76, y: 11.5 + Double(row) * 1.9 - 0.2, size: 1.45, ink) }
    }
}

/// What came from the workroom. These are about real work.
struct LettersScreen {
    let letters: [Letter]
    let sparks: Int
    let clock: Double

    func paint(on scene: inout Adventure.Scene) {
        let tone = scene.tone, panel = PanelArt(clock: clock)
        scene.look(at: PanelArt.wall(tone), named: "wall \(tone.name)")
        scene.display.write("LETTERS FROM HOME", x: 75, y: 4.6, size: 2.2, tone.gray(1))
        scene.display.write("One for every job that an agent finished in the workroom. Each brought a spark. You have \(sparks).", x: 75, y: 7, tone.gray(0.6))
        let paper = Ink(0xD9D2C0), ink = Ink(0x26242C)
        for (index, letter) in letters.enumerated() {
            let y = 11.4 + Double(index) * 4.1, lean = index % 2 == 0 ? 0.35 : -0.3
            scene.display.shape([(20, y - 1.5 + lean), (131, y - 1.5 - lean), (131, y + 2), (20, y + 2)], .flat(tone.shadow, 0.5))
            scene.display.shape([(19, y - 1.8 + lean), (130, y - 1.8 - lean), (130.4, y + 1.6 - lean), (18.6, y + 1.6 + lean)], .down(paper, paper.shaded(0.12)))
            scene.display.write(letter.text, left: 23, y: y - 0.1, size: 1.15, ink)
        }
        panel.keys([("SPACE", "fold them up again")], with: &scene.display)
    }
}
