import Foundation

extension Adventure {
    /// `notice` is a line from home, such as "Mochi needs you".
    public func painted(_ lighting: Lighting = .night, notice: String? = nil) -> PictureFrame {
        // The story happens at night, even when the workroom is bright.
        let lighting = screen == .scene || screen == .title ? .night : lighting
        let tone = Tone.of(lighting)
        var scene = Scene(tone: tone)
        switch screen {
        case .title: if let titleMenu { TitleScreen(menu: titleMenu, heroClass: journey.heroClass, ending: journey.ending, clock: clock).paint(on: &scene) }
        case .stories: if let storyMenu { StoriesScreen(shelf: shelf, menu: storyMenu, toErase: storyToErase, clock: clock).paint(on: &scene) }
        case .settings: if let settingsMenu { SettingsScreen(menu: settingsMenu, clock: clock).paint(on: &scene) }
        case .notebook: if let notebookMenu { NotebookScreen(menu: notebookMenu, journey: journey, clock: clock).paint(on: &scene) }
        case .letters: LettersScreen(letters: journey.letters, sparks: journey.sparks, clock: clock).paint(on: &scene)
        case .scene: if let projector { StoryPainter(projector: projector, heroClass: journey.heroClass).paint(on: &scene) }
        case .vault: if let lockGame { VaultScreen(game: lockGame, sparks: journey.sparks).paint(on: &scene) }
        case .choosingClass: ClassScreen(menu: classMenu, clock: clock).paint(on: &scene)
        case .map: paintMap(on: &scene, lighting)
        case .camp: paintCamp(on: &scene, lighting)
        case .bag: BagScreen(journey: journey, vitals: vitals, menu: bagMenu, gold: gold, clock: clock).paint(on: &scene)
        case .field: paintField(on: &scene, lighting)
        case .battle: paintBattle(on: &scene, lighting)
        case .finale: paintFinale(on: &scene)
        }
        var front = scene.world.picture
        var display = scene.display
        if let notice { PanelArt(clock: clock).notice(notice, y: 5, tone.fire, with: &display) }
        if clock - savedAt < 1.4, screen != .scene { display.write("saved", left: 143, y: 4.2, tone.gray(0.7), opacity: min(1, 1.4 - (clock - savedAt))) }
        if let wipe { paintWipe(wipe, with: &display) }
        display.picture.marks.forEach { front.add($0) }
        return PictureFrame(backdrop: scene.backdrop, backdropName: scene.backdropName, offset: scene.offset, zoom: scene.zoom, front: front)
    }

    /// What one picture is put together from.
    struct Scene {
        let tone: Tone
        var backdrop: Picture
        var backdropName = "empty"
        private(set) var offset = Position(x: 0, y: 0)
        private(set) var zoom = 1.0
        /// Moves with the camera.
        var world: Brush
        /// Stays where it is.
        var display: Brush

        init(tone: Tone) {
            self.tone = tone
            backdrop = Picture(columns: 1, rows: 1, background: tone.background)
            world = Brush(columns: Camera.columns, rows: Camera.rows, tone: tone)
            display = world
        }

        mutating func look(at backdrop: Picture, named name: String, offset: Position = Position(x: 0, y: 0), zoom: Double = 1) {
            self.backdrop = backdrop
            backdropName = name
            self.offset = offset
            self.zoom = zoom
            world = Brush(columns: Camera.columns, rows: Camera.rows, tone: tone, offset: offset, zoom: zoom)
        }
    }

    // MARK: The map and the camp

    private func paintMap(on scene: inout Scene, _ lighting: Lighting) {
        scene.look(at: MapArt.backdrop(lighting), named: "map" + lighting.rawValue)
        MapArt(journey: journey, walk: walk, clock: clock).paint(with: &scene.world)
        let panel = PanelArt(clock: clock), stage = Stage.all[walk.to], tone = scene.tone
        paintHeader(on: &scene)
        let about: String
        switch stage.kind {
        case .camp: about = "Camp: rest and shop"
        case .fights: about = "\(stage.id)   Level \(stage.level)" + (stage.hasBoss ? "   BOSS" : "") + (journey.hasCleared(stage) ? "   done" : "")
        }
        panel.notice(about, y: 42.8, stage.hasBoss ? tone.danger : tone.gray(1), with: &scene.display)
        panel.keys([("ARROWS", "walk"), ("SPACE", "enter"), ("I", "bag and skills"), ("N", "notebook"), ("C", "change class"), ("ESC", "title"), ("H", "go home")], with: &scene.display)
        if let news, clock - news.at < 3 { panel.notice(news.text, y: 6, tone.fire, with: &scene.display) }
    }

    private func paintHeader(on scene: inout Scene) {
        let tone = scene.tone, heroClass = journey.heroClass ?? .knight
        PanelArt.strip(from: 0, to: 3.2, with: &scene.display)
        scene.display.write("Mochi the \(heroClass.name)", left: 3, y: 1.6, size: 1.4, tone.tint(HeroArt.color(of: heroClass)))
        GaugeArt(name: "Lv \(journey.level)", value: journey.progress, full: 1, color: Ink(0x7CF09A), width: 34, isBig: false, clock: clock, showsNumbers: false).paint(with: &scene.display, left: 36, y: 1.6)
        scene.display.write("$ \(gold)", left: 84, y: 1.6, size: 1.4, tone.fire)
        scene.display.write("* \(journey.sparks)", left: 104, y: 1.6, size: 1.4, tone.ember)
        scene.display.write(difficulty.name.uppercased(), left: 138, y: 1.6, size: 1.2, difficulty == .hard ? tone.danger : tone.gray(0.6))
    }

    private func paintCamp(on scene: inout Scene, _ lighting: Lighting) {
        let place = Stage.all[walk.to].place, scenery = Scenery.of(place, lighting), tone = scene.tone
        scene.look(at: scenery.backdrop, named: scenery.name, offset: Position(x: 0, y: -4), zoom: Camera.zoom)
        scene.world.with(colorfulness: Calm.places) { scenery.paintMovingParts(with: &$0, clock: clock, passers: []) }
        paintTent(with: &scene.world)
        paintFire(at: Position(x: 38, y: 32), with: &scene.world)
        HeroArt(heroClass: journey.heroClass ?? .knight, position: Position(x: 21, y: 33), clock: clock).paint(with: &scene.world)
        paintHeader(on: &scene)
        let panel = PanelArt(clock: clock)
        panel.box(left: 73, top: 7, right: 138, bottom: 38.5, with: &scene.display)
        scene.display.write("SHOP", left: 80, y: 9.6, size: 2, tone.fire)
        scene.display.write("$ \(gold)", left: 120, y: 9.6, size: 1.5, tone.fire)
        if let shopMenu {
            panel.paint(shopMenu, with: &scene.display)
            scene.display.write(shopMenu.current?.hint ?? "", left: 76, y: 36.6, size: 0.72, tone.gray(0.75))
        }
        panel.keys([("ARROWS", "pick"), ("SPACE", "buy"), ("ESC", "back to the map")], with: &scene.display)
    }

    private func paintTent(with brush: inout Brush) {
        let cloth = Ink(0xD98A4A)
        brush.shadow(x: 35, y: 26.4, halfWidth: 20)
        brush.figure(at: Position(x: 34, y: 26)) { figure in
            figure.shape([(3, 21), (17, 0), (21, 2.4), (7, 20)], .down(cloth.shaded(0.45), cloth.shaded(0.7)))
            figure.shape([(-17, 0), (0, 21.4), (3, 21), (17, 0)], .solid(cloth))
            // Stripes, and a way in.
            for (left, right) in [(-12.4, -8.6), (8.6, 12.4)] { figure.shape([(left, 0), (left * 0.12, 21 * 0.9), (right * 0.12, 21 * 0.9), (right, 0)], .down(Ink(0xF2E3C4), Ink(0xA89478)), weight: 0) }
            figure.shape([(-5, 0), (0, 14), (5, 0)], .down(Ink(0x3A1E18), Ink(0x140A0C)), weight: 0.3)
            figure.shape([(-5, 0), (0, 14), (-1.4, 6), (-7.4, 0)], .down(cloth.lit(0.3), cloth.shaded(0.1)), weight: 0.25)
            figure.lines([[(-17, 0), (-20.5, -0.6)], [(21, 2.4), (24, 1.6)]], width: 0.3, Ink(0xD8D2C0))
        }
    }

    private func paintFire(at spot: Position, with brush: inout Brush) {
        brush.glow(x: spot.x, y: spot.y, up: 3, radius: 28, brush.tone.ember, 0.6 + sin(clock * 9) * 0.06)
        brush.shadow(x: spot.x, y: spot.y + 0.4, halfWidth: 5)
        brush.figure(at: spot) { figure in
            for (left, right) in [((-4.4, 0.2), (3.2, 1.8)), ((-3.2, 1.8), (4.4, 0.2))] { figure.bar([left, right], width: 1.5, Ink(0x7A4E34)) }
        }
        FlameArt(clock: clock, size: 1.25).paint(with: &brush, x: spot.x, y: spot.y - 0.3)
    }

    // MARK: Walking around

    private func paintField(on scene: inout Scene, _ lighting: Lighting) {
        guard let field else { return }
        let scenery = Scenery.of(field.stage.place, lighting), tone = scene.tone
        scene.look(at: scenery.backdrop, named: scenery.name, offset: field.camera.offset(at: clock), zoom: Camera.zoom)
        FieldPainter(field: field, heroClass: journey.heroClass ?? .knight).paint(with: &scene.world, scenery: scenery)

        let panel = PanelArt(clock: clock)
        PanelArt.strip(from: 0, to: 3.2, with: &scene.display)
        let stats = journey.stats
        GaugeArt(name: "HP", value: vitals.health, full: stats.health, color: GaugeArt.health, width: 42, isBig: true, clock: clock).paint(with: &scene.display, left: 2, y: 1.6)
        GaugeArt(name: "MP", value: vitals.mana, full: stats.mana, color: GaugeArt.mana, width: 20, isBig: false, clock: clock).paint(with: &scene.display, left: 51, y: 1.6)
        GaugeArt(name: "EN", value: vitals.energy, full: Stats.energy, color: GaugeArt.energy, width: 20, isBig: false, clock: clock).paint(with: &scene.display, left: 77, y: 1.6)
        scene.display.write("Lv \(journey.level)", left: 105, y: 1.6, size: 1.3, tone.gray(0.9))
        scene.display.write("$ \(gold)", left: 114, y: 1.6, size: 1.3, tone.fire)
        scene.display.write(field.stage.id, left: 128, y: 1.6, size: 1.6, tone.gray(1))
        scene.display.write(difficulty.name.uppercased(), left: 138, y: 1.6, difficulty == .hard ? tone.danger : tone.gray(0.6))

        if field.clock < 2 {
            panel.title(field.stage.id, "Touch them to fight. Beat them all to raise the flag.", y: 9, tone.gray(1), age: field.clock, with: &scene.display)
        } else if let cleared = field.clearedAt, field.clock - cleared < 2.6 {
            panel.title("All clear", "Walk to the flag.", y: 9, tone.fire, age: field.clock - cleared, with: &scene.display)
        } else if let news, clock - news.at < 2.4 {
            panel.notice(news.text, y: 6, tone.fire, with: &scene.display)
        }
        if let musing, field.clock > 2.2, field.clock < 7.5 {
            scene.display.writeBold(musing, x: 75, y: 41.4, size: 1.15, tone.gray(0.9), opacity: min(1, min(field.clock - 2.2, 7.5 - field.clock) * 2))
        }
        panel.keys([("ARROWS", "walk"), ("I", "bag and skills"), ("ESC", "back to the map"), ("H", "go home")], with: &scene.display)
    }

    private func paintBattle(on scene: inout Scene, _ lighting: Lighting) {
        guard let battle else { return }
        let scenery = Scenery.of(battle.place, lighting)
        // Its own name, because it is painted at another size than in the field.
        scene.look(at: scenery.backdrop, named: scenery.name, offset: battle.offset, zoom: Battle.zoom)
        BattlePainter(battle: battle).paint(with: &scene.world, scenery: scenery)
        BattleDisplay(battle: battle, spoils: spoils).paint(with: &scene.display)
    }

    // MARK: The end

    private func paintFinale(on scene: inout Scene) {
        let tone = scene.tone, age = clock - screenBeganAt
        var dice = Dice(seed: 5)
        scene.display.box(left: 0, top: 0, right: 150, bottom: 46, .flat(tone.panel.shaded(0.4)))
        scene.display.glow(x: 75, y: 30, radius: 45, tone.fire, 0.45)
        scene.display.letters { strokes in
            for _ in 0..<160 {
                let x = Double.random(in: 0...150, using: &dice), speed = Double.random(in: 5...12, using: &dice), start = Double.random(in: 0...46, using: &dice)
                let color = [tone.fire, tone.shield, tone.danger, tone.hacker, tone.gray(0.9)].randomElement(using: &dice)!
                strokes.put(UInt8(ascii: "*"), x: x + sin(clock + start) * 2, y: (start + clock * speed).truncatingRemainder(dividingBy: 46), size: 1.1, color)
            }
        }
        for (index, heroClass) in HeroClass.allCases.enumerated() {
            var art = HeroArt(heroClass: heroClass, position: Position(x: 45 + Double(index) * 30, y: 34), clock: clock + Double(index) * 0.2)
            art.pose = .cheering
            art.size = 1.4
            art.paint(with: &scene.display)
        }
        let panel = PanelArt(clock: clock)
        panel.title("Keep a light on", "The road stays open, and there are two more coats by the door.", y: 9, tone.fire, age: age, with: &scene.display)
        if age > 1.5 { panel.keys([("SPACE", "back to the map")], with: &scene.display) }
    }

    // MARK: From one screen to the next

    /// Blocks that fill the screen in a spiral, and then let go of it again.
    private func paintWipe(_ wipe: Wipe, with brush: inout Brush) {
        let age = clock - wipe.startedAt
        let share = age < Wipe.closing ? age / Wipe.closing : 1 - (age - Wipe.closing) / Wipe.opening
        let columns = 20, rows = 12, width = Camera.columns / Double(columns), height = Camera.rows / Double(rows)
        let isFight = { if case .battle = wipe.destination { return true } else { return false } }()
        for row in 0..<rows {
            for column in 0..<columns {
                let x = (Double(column) + 0.5) * width, y = (Double(row) + 0.5) * height
                let away = Position(x: x, y: y).distance(to: Position(x: 75, y: 23)) / 90
                let angle = (atan2(y - 23, x - 75) + .pi) / (2 * .pi)
                // From the edge to the middle, one turn around.
                let order = (1 - away) * 0.65 + angle * 0.35
                let size = min(1, max(0, (share * 1.35 - order) * 4))
                guard size > 0 else { continue }
                let halfWidth = width / 2 * size + 0.05, halfHeight = height / 2 * size + 0.05, color = isFight ? Ink(0x4A1420) : Ink(0x1C2338)
                brush.box(left: x - halfWidth, top: y - halfHeight, right: x + halfWidth, bottom: y + halfHeight, .flat(color.shaded(0.35 + 0.3 * share)))
                if size < 1 || share < 1 { brush.write("#", x: x, y: y, size: 3.4 * size, isFight ? brush.tone.danger : brush.tone.gray(0.5)) }
            }
        }
    }
}
