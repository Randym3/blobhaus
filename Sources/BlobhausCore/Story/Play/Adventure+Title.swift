/// The title, the shelf with the saved stories, the settings, and the notebook.
extension Adventure {
    enum TitleChoice: Equatable, Sendable { case goOn, stories, notebook, settings }

    enum Setting: CaseIterable, Equatable, Sendable {
        case music, sounds, pace, movesOn, scenes, shaking, done
    }

    enum NotebookEntry: Equatable, Sendable { case scene(Moment), page(Int) }

    // MARK: The title

    mutating func openTitle() {
        shelf = stories
        let story = shelf.journey
        var rows: [Menu<TitleChoice>.Row] = [
            .init(name: story == nil ? "Begin" : "Go on", detail: story?.summary ?? "", choice: .goOn),
            .init(name: "Stories", choice: .stories),
        ]
        if story != nil { rows.append(.init(name: "Notebook", choice: .notebook)) }
        rows.append(.init(name: "Settings", choice: .settings))
        titleMenu = Menu(rows: rows, left: 16, top: 29, columnWidth: 52)
        show(.title)
    }

    mutating func hearOnTitle(_ press: Press) {
        guard wipe == nil else { return }
        guard let choice = titleMenu?.hear(press) else { return }
        cues.append(.pick)
        switch choice {
        case .goOn: begin()
        case .stories: openStories()
        case .notebook: openNotebook()
        case .settings: openSettings()
        }
    }

    /// Goes on where the open story is.
    private mutating func begin() {
        // Whoever played before there was a story sees how it began, too.
        go(to: journey.heroClass == nil ? .choosingClass : .map, by: .blankSlip)
    }

    // MARK: Saved stories

    mutating func openStories(at cursor: Int? = nil) {
        shelf = stories
        let rows = shelf.stories.enumerated().map { index, story in
            Menu<Int>.Row(name: "Story \(index + 1)", detail: "", hint: story?.summary ?? "Nothing written yet. Begin here.", choice: index)
        }
        var menu = Menu(rows: rows, left: 28, top: 14, columnWidth: 94, rowHeight: 8)
        menu.put(cursor: cursor ?? shelf.openStory)
        storyMenu = menu
        storyToErase = nil
        show(.stories)
    }

    mutating func chooseStory(_ press: Press) {
        guard wipe == nil else { return }
        if press == .back { return openTitle() }
        if press == .swap, let cursor = storyMenu?.cursor { return erase(cursor) }
        storyToErase = nil
        guard let chosen = storyMenu?.hear(press) else { return }
        cues.append(.page)
        shelf = stories
        shelf.open(chosen)
        journey = shelf.journey ?? Journey()
        classMenu = Self.classMenu(for: journey)
        vitals = .full(for: journey.stats)
        visits = [:]
        standAtStop()
        needsSaving = true
        begin()
    }

    /// Takes two presses, because it can't be undone.
    private mutating func erase(_ index: Int) {
        guard shelf.stories[index] != nil else { return }
        guard storyToErase == index else {
            storyToErase = index
            cues.append(.refuse)
            return
        }
        cues.append(.blowOut)
        if index == shelf.openStory { journey = Journey() }
        shelf.erase(index)
        needsSaving = true
        openStories(at: index)
    }

    // MARK: Settings

    mutating func openSettings() {
        let on = "on", off = "off"
        func bar(_ value: Int) -> String { String(repeating: "|", count: value) + String(repeating: ".", count: GameSettings.loudest - value) }
        let rows = Setting.allCases.map { setting -> Menu<Setting>.Row in
            switch setting {
            case .music: return .init(name: "Music", detail: bar(settings.music), hint: "Left is quieter, right is louder.", choice: setting)
            case .sounds: return .init(name: "Sounds", detail: bar(settings.sounds), hint: "Steps, swords, chests, and voices.", choice: setting)
            case .pace: return .init(name: "Words appear", detail: settings.pace.name, hint: "How fast people talk.", choice: setting)
            case .movesOn: return .init(name: "Scenes go on", detail: settings.movesOnByItself ? "By themselves" : "When you press", hint: "By themselves means after enough time to read.", choice: setting)
            case .scenes: return .init(name: "Story scenes", detail: settings.showsScenes ? on : off, hint: "Off goes straight to the game. The notebook still has every scene you saw.", choice: setting)
            case .shaking: return .init(name: "Shaking", detail: settings.shakes ? on : off, hint: "Whether the screen shakes when something heavy lands.", choice: setting)
            case .done: return .init(name: "Done", hint: "Everything is saved already.", choice: setting)
            }
        }
        var menu = Menu(rows: rows, left: 46, top: 14.5, columnWidth: 62, rowHeight: 2.8)
        menu.put(cursor: settingsMenu?.cursor ?? 0)
        settingsMenu = menu
        show(.settings)
    }

    mutating func changeSettings(_ press: Press) {
        guard press != .back else { return closeSettings() }
        if press == .left || press == .right, let setting = settingsMenu?.current?.choice {
            return change(setting, by: press == .left ? -1 : 1)
        }
        guard let setting = settingsMenu?.hear(press) else { return }
        change(setting, by: 1)
    }

    private mutating func change(_ setting: Setting, by step: Int) {
        func turned(_ value: Int) -> Int { max(0, min(GameSettings.loudest, value + step)) }
        switch setting {
        case .music: settings.music = turned(settings.music)
        case .sounds: settings.sounds = turned(settings.sounds)
        case .pace:
            let all = GameSettings.Pace.allCases, index = all.firstIndex(of: settings.pace)!
            settings.pace = all[(index + step + all.count) % all.count]
        case .movesOn: settings.movesOnByItself.toggle()
        case .scenes: settings.showsScenes.toggle()
        case .shaking: settings.shakes.toggle()
        case .done: return closeSettings()
        }
        needsSaving = true
        cues.append(.pick)
        openSettings()
    }

    private mutating func closeSettings() {
        settingsMenu = nil
        cues.append(.back)
        openTitle()
    }

    // MARK: The notebook

    /// On the left the scenes you saw, to watch again. On the right the pages you found.
    mutating func openNotebook() {
        let scenes = Moment.allCases.filter(journey.seen.contains).map { Menu<NotebookEntry>.Row(name: $0.title, choice: .scene($0)) }
        let pages = Notebook.pages.indices.map { index in
            let isFound = journey.pages.contains(index)
            return Menu<NotebookEntry>.Row(name: isFound ? "Page \(index + 1)" : "- - -", isReady: isFound, choice: .page(index))
        }
        var menu = Menu(rows: pages + scenes, left: 8, top: 9.5, columnWidth: 27, columns: 2, rowHeight: 1.95)
        menu.put(cursor: notebookMenu?.cursor ?? 0)
        notebookMenu = menu
        cues.append(.page)
        show(.notebook)
    }

    mutating func leaf(_ press: Press) {
        guard wipe == nil else { return }
        if press == .back || press == .notebook {
            cues.append(.back)
            return journey.heroClass == nil ? openTitle() : go(to: .map)
        }
        guard case .scene(let moment)? = notebookMenu?.hear(press) else { return }
        go(to: .scene(moment, then: .notebook))
    }
}

extension Journey {
    /// One line about a saved story.
    var summary: String {
        guard let heroClass else { return "Just begun" }
        return "\(heroClass.name), level \(level), \(ending == nil ? "at \(stop)" : "came home")"
    }
}
