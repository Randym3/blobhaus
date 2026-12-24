/// Scenes, locked chests, and letters.
extension Adventure {
    // MARK: Scenes

    /// Goes somewhere, and plays the scene on the way if the player hasn't seen it.
    mutating func go(to destination: Destination, by moment: Moment?) {
        guard settings.showsScenes, let moment, !journey.seen.contains(moment) else { return go(to: destination.withoutScenes(unless: settings.showsScenes)) }
        go(to: .scene(moment, then: destination))
    }

    mutating func play(_ moment: Moment, then next: Destination) {
        projector = Projector(moment)
        afterScene = next
        show(.scene)
    }

    /// Starts with one scene or one screen, for videos and for looking at a new one. Nil when nothing has that name.
    public init?(watching name: String, as heroClass: HeroClass) {
        var journey = Journey(heroClass: heroClass, level: 10, stops: 7)
        // Has been everywhere on the first half of the way.
        for stage in Stage.all.prefix(7) { if let vault = stage.vault { journey.empty(vault, in: stage) } }
        for moment in Moment.allCases.prefix(11) { journey.remember(moment) }
        for (sender, project) in [("Pickle", "poju"), ("Nacho", "website"), ("Bloop", "")] { journey.receive(Letter(sender: sender, project: project)) }
        self.init(journey: journey, gold: 300)
        if let moment = Moment(rawValue: name) {
            play(moment, then: .map)
            return
        }
        switch name {
        case "title": openTitle()
        case "stories": openStories()
        case "settings": openSettings()
        case "notebook": openNotebook()
        case "letters": openLetters()
        case "camp":
            openShop()
            show(.camp)
        default:
            guard let stage = Stage.all.first(where: { $0.id == name }), let vault = stage.vault else { return nil }
            lockGame = LockGame(vault, at: stage, difficulty: .hard, seed: 5)
            show(.vault)
        }
    }

    mutating func watch(by seconds: Double) {
        projector?.advance(by: seconds, settings: settings)
        cues += projector?.cues ?? []
        projector?.cues = []
        guard let projector, projector.isOver, wipe == nil else { return }
        journey.remember(projector.cinematic.moment)
        if let answer = projector.answer { journey.ending = answer }
        needsSaving = true
        // The picture is dark already, so the next scene starts without a curtain.
        if case .scene(let moment, let next) = afterScene { play(moment, then: next) } else { go(to: afterScene) }
    }

    // MARK: Locked chests

    mutating func openVault() {
        guard let field, let vault = field.stage.vault, wipe == nil else { return }
        lockGame = LockGame(vault, at: field.stage, difficulty: difficulty, seed: dice.next())
        cues.append(.glass)
        show(.vault)
    }

    mutating func pickLock(by seconds: Double) {
        lockGame?.advance(by: seconds)
        cues += lockGame?.cues ?? []
        lockGame?.cues = []
        // Saved the moment it opens, so nothing is lost if the player leaves during the show.
        guard let lockGame, lockGame.phase == .open, !journey.hasOpenedVault(in: lockGame.stage) else { return }
        journey.empty(lockGame.vault, in: lockGame.stage)
        gold += lockGame.gold
        goldInThisStage += lockGame.gold
        field?.openLock()
        needsSaving = true
    }

    mutating func hearAtVault(_ press: Press) {
        guard let lockGame else { return show(.field) }
        if press == .back || (lockGame.isEmpty && press.isYes) {
            self.lockGame = nil
            // A new charm may have made the hero stronger.
            vitals.health = min(vitals.health, journey.stats.health)
            return show(.field)
        }
        if self.lockGame?.hear(press, sparks: journey.sparks) == true {
            journey.spendSpark()
            needsSaving = true
        }
    }

    // MARK: News from home

    /// An agent in the workroom finished something.
    public mutating func receive(_ letter: Letter) {
        journey.receive(letter)
        news = ("A spark from home. \(letter.sender) finished something.", clock)
        cues.append(.spark)
        needsSaving = true
        if screen == .camp { openShop() }
    }

    mutating func openLetters() {
        journey.readLetters()
        needsSaving = true
        cues.append(.paper)
        show(.letters)
    }

    // MARK: Music

    /// What should be playing right now.
    public var track: Track {
        switch screen {
        case .title, .stories, .settings, .map, .choosingClass: return .title
        case .notebook, .letters: return .home
        case .scene: return projector?.cinematic.track ?? .home
        case .camp: return .camp
        case .bag, .field, .vault: return field.map { .of($0.stage.place) } ?? .title
        case .battle: return battle?.isBossFight == true ? .boss : .battle
        case .finale: return .light
        }
    }
}

private extension Adventure.Destination {
    /// Where it leads in the end, for players who don't want scenes.
    func withoutScenes(unless showsScenes: Bool) -> Self {
        guard !showsScenes, case .scene(_, let next) = self else { return self }
        return next.withoutScenes(unless: false)
    }
}
