import Foundation

extension Adventure {
    /// `notice` is a line from home, such as "Mochi needs you".
    public func painted(notice: String? = nil) -> PictureFrame {
        var pen = paintedScreen
        if let notice { PanelArt(clock: clock).notice(notice, y: 7.4, pen.tone.fire, with: &pen) }
        if clock - savedAt < 1.4, screen != .scene { pen.write("saved", left: 143, y: 6.4, pen.tone.gray(0.7), opacity: min(1, 1.4 - (clock - savedAt))) }
        if let wipe { paint(wipe, with: &pen) }
        return pen.frame
    }

    private var paintedScreen: Pen {
        switch screen {
        case .title: if let titleMenu { return TitleScreen(menu: titleMenu, heroClass: journey.heroClass, ending: journey.ending, clock: clock).painted() }
        case .stories: if let storyMenu { return StoriesScreen(shelf: shelf, menu: storyMenu, toErase: storyToErase, clock: clock).painted() }
        case .settings: if let settingsMenu { return SettingsScreen(menu: settingsMenu, clock: clock).painted() }
        case .notebook: if let notebookMenu { return NotebookScreen(menu: notebookMenu, journey: journey, clock: clock).painted() }
        case .letters: return LettersScreen(letters: journey.letters, sparks: journey.sparks, clock: clock).painted()
        case .scene: if let projector { return StoryPainter(projector: projector, heroClass: journey.heroClass).painted() }
        case .vault: if let lockGame { return VaultScreen(game: lockGame, sparks: journey.sparks).painted() }
        case .choosingClass: return ClassScreen(menu: classMenu, clock: clock).painted()
        case .map: return paintedMap
        case .camp: return paintedCamp
        case .bag: return BagScreen(journey: journey, menu: bagMenu, gold: gold, clock: clock).painted()
        case .field: if let quest { return paintedField(quest) }
        case .finale: return paintedFinale
        }
        return Pen()
    }

    // MARK: The map and the camp

    private var paintedMap: Pen {
        var pen = MapArt(journey: journey, walk: walk, clock: clock).painted()
        paintHeader(with: &pen)
        let panel = PanelArt(clock: clock), stage = Stage.all[walk.goal], about: String
        switch stage.kind {
        case .camp: about = "Camp: rest and shop"
        case .fights: about = "\(stage.id)   Level \(stage.level)" + (stage.hasBoss ? "   BOSS" : "") + (journey.hasCleared(stage) ? "   done" : "")
        }
        panel.notice(about, y: 42.2, stage.hasBoss ? pen.tone.danger : pen.tone.gray(1), with: &pen)
        panel.keys([("ARROWS", "walk"), ("SPACE", "enter"), ("I", "bag and powers"), ("N", "notebook"), ("C", "change class"), ("ESC", "title"), ("H", "go home")], with: &pen)
        if let news, clock - news.at < 3 { panel.notice(news.text, y: 6, pen.tone.fire, with: &pen) }
        return pen
    }

    private func paintHeader(with pen: inout Pen) {
        let tone = pen.tone, heroClass = journey.heroClass ?? .knight
        pen.shade(left: 0, top: 0, right: Eye.columns, bottom: 3.2, to: 0.1)
        pen.write("Mochi the \(heroClass.name)", left: 3, y: 1.6, size: 1.4, heroClass.color)
        GaugeArt(name: "Lv \(journey.level)", value: journey.progress, full: 1, color: GaugeArt.growth, width: 34, isBig: false, clock: clock, showsNumbers: false).paint(with: &pen, left: 36, y: 1.6)
        pen.write("$ \(gold)", left: 84, y: 1.6, size: 1.4, tone.fire)
        pen.write("* \(journey.sparks)", left: 104, y: 1.6, size: 1.4, tone.ember)
        pen.write(difficulty.name.uppercased(), left: 138, y: 1.6, size: 1.2, difficulty == .hard ? tone.danger : tone.gray(0.6))
    }

    private var paintedCamp: Pen {
        let eye = Eye(at: Vector(66, 17, 116), lookingDown: 0.16, spread: 0.7)
        var world = PlaceArt.of(Stage.all[walk.to].place).diorama(eye: eye, clock: clock)
        world.add(Campfire.tent(), at: Vector(28, 0, 44), facing: Heading(0.45, 0.9))
        world.shade(at: Vector(28, 0, 44), halfWidth: 20)
        Campfire.add(to: &world, at: Vector(53, 0, 66), clock: clock)
        HeroFigure(heroClass: journey.heroClass ?? .knight, clock: clock, pose: .sitting).add(to: &world, at: Vector(35, 0, 70), facing: Heading(0.8, 0.45), size: 1.1)
        var pen = Pen(on: world.printed())
        paintHeader(with: &pen)
        let tone = pen.tone, panel = PanelArt(clock: clock)
        pen.box(left: 73, top: 7, right: 138, bottom: 38.5)
        pen.write("SHOP", left: 80, y: 9.6, size: 2, tone.fire)
        pen.write("$ \(gold)", left: 120, y: 9.6, size: 1.5, tone.fire)
        if let shopMenu {
            panel.paint(shopMenu, with: &pen)
            for (row, line) in (shopMenu.current?.hint ?? "").wrapped(to: 58).enumerated() { pen.write(line, left: 77, y: 35.6 + Double(row) * 1.3, tone.gray(0.75)) }
        }
        panel.keys([("ARROWS", "pick"), ("SPACE", "buy"), ("ESC", "back to the map")], with: &pen)
        return pen
    }

    // MARK: Out there

    private func paintedField(_ quest: Quest) -> Pen {
        let trip = QuestDisplay.Trip(title: stage.id, level: journey.level, progress: journey.progress, gold: gold, potions: journey.count(of: .potion))
        var pen = quest.pen(trip: trip)
        let panel = PanelArt(clock: clock), tone = pen.tone
        if let growth, clock - growth.at < 2.6 {
            let line = growth.learned.map { "New: \($0.name). \($0.summary)" } ?? "Stronger, and in one piece again."
            panel.title("Level \(growth.level)", line, y: 15, GaugeArt.growth, age: clock - growth.at, with: &pen)
        } else if let news, clock - news.at < 2.4 {
            panel.notice(news.text, y: 7.4, tone.fire, with: &pen)
        }
        if let musing, quest.clock > 2.2, quest.clock < 7.5 {
            pen.writeClearly(musing, x: 75, y: 40, size: 1.15, tone.gray(0.9), opacity: min(1, min(quest.clock - 2.2, 7.5 - quest.clock) * 2))
        }
        return pen
    }

    // MARK: The end

    private var paintedFinale: Pen {
        let age = clock - screenBeganAt, eye = Eye(at: Vector(75, 11, 106), lookingDown: 0.06, spread: 0.74)
        var world = PlaceArt.of(.backlogFields).diorama(eye: eye, clock: clock)
        world.beacon = 1
        for (index, heroClass) in HeroClass.allCases.enumerated() {
            HeroFigure(heroClass: heroClass, clock: clock + Double(index) * 0.2, pose: .cheering).add(to: &world, at: Vector(Float(54 + index * 21), 0, 58), size: 1.3)
        }
        Campfire.add(to: &world, at: Vector(30, 0, 50), clock: clock)
        var pen = Pen(on: world.printed()), dice = Dice(seed: 5)
        let tone = pen.tone
        for _ in 0..<150 {
            let x = Double.random(in: 0...150, using: &dice), speed = Double.random(in: 3...8, using: &dice), start = Double.random(in: 0...46, using: &dice)
            let color = [tone.fire, tone.shield, tone.good, tone.gray(0.9)].randomElement(using: &dice)!, code = Array("*+.'".utf8).randomElement(using: &dice)!
            pen.put(code, x: x + sin(clock + start) * 2, y: (start + clock * speed).truncatingRemainder(dividingBy: 46), size: 1.1, color, opacity: 0.8)
        }
        let panel = PanelArt(clock: clock)
        panel.title("Keep a light on", "The road stays open, and there are two more coats by the door.", y: 9, tone.fire, age: age, with: &pen)
        if age > 1.5 { panel.keys([("SPACE", "back to the map")], with: &pen) }
        return pen
    }

    // MARK: From one screen to the next

    /// Characters go out in a spiral, and come back the same way.
    private func paint(_ wipe: Wipe, with pen: inout Pen) {
        let age = clock - wipe.startedAt, share = age < Wipe.closing ? age / Wipe.closing : 1 - (age - Wipe.closing) / Wipe.opening
        let columns = 50, rows = 23, width = Eye.columns / Double(columns), height = Eye.rows / Double(rows)
        for row in 0..<rows {
            for column in 0..<columns {
                let x = (Double(column) + 0.5) * width, y = (Double(row) + 0.5) * height
                let away = Position(x: x, y: y).distance(to: Position(x: 75, y: 23)) / 90, angle = (atan2(y - 23, x - 75) + .pi) / (2 * .pi)
                // From the edge to the middle, one turn around.
                let gone = (share * 1.35 - (1 - away) * 0.65 - angle * 0.35) * 4
                guard gone > 0 else { continue }
                pen.shade(left: x - width / 2, top: y - height / 2, right: x + width / 2, bottom: y + height / 2, to: 0)
                pen.erase(left: x - width / 2, top: y - height / 2, right: x + width / 2, bottom: y + height / 2)
                if gone < 1 { pen.write("#", x: x, y: y, size: 2.6, pen.tone.fire, opacity: 1 - gone) }
            }
        }
    }
}
