/// What the player presses, which depends on where the game runs. The words on screen follow it.
public enum Buttons: Sendable {
    case macKeyboard
    /// A browser on a computer. There is no office to go home to.
    case browserKeyboard
    /// A phone or a tablet, with buttons that the page draws around the picture.
    case touch

    /// Set once, before the first picture. The Mac app never touches it.
    public nonisolated(unsafe) static var current = Buttons.macKeyboard

    var areOnKeyboard: Bool { self != .touch }

    var go: String { areOnKeyboard ? "SPACE" : "TAP" }
    var erase: String { areOnKeyboard ? "C" : "Erase" }
    var howToPick: String { areOnKeyboard ? "Arrows pick, SPACE goes, ESC goes back" : "Tap what you want" }
}

/// What the player can do right now, so a page can put the right buttons on a touch screen.
public struct Choices: Equatable, Sendable {
    public struct Button: Equatable, Sendable {
        public let key: Controls.Key
        public let name: String
    }

    /// The hero walks around, so the player needs something to steer with.
    public var walks = false
    /// There is a trigger to pull.
    public var fights = false
    /// The big button. Often the same as a tap on the picture.
    public var go: String?
    public var back: String?
    public var more: [Button] = []
    /// There is a list, and a finger that slides over it moves the cursor.
    public var hasList = false
    /// The first tap only explains a row, and the second one takes it. For things that cost something.
    public var takesTwoTaps = false
    /// The row under the cursor.
    public var cursor = 0
}

extension Adventure {
    public var choices: Choices {
        guard wipe == nil else { return Choices() }
        switch screen {
        case .title: return Choices(go: "Pick", hasList: true, cursor: titleMenu?.cursor ?? 0)
        case .stories: return Choices(go: "Open", back: "Back", more: [.init(key: .swap, name: "Erase")], hasList: true, takesTwoTaps: true, cursor: storyMenu?.cursor ?? 0)
        case .settings:
            return Choices(go: "Change", back: "Done", more: [.init(key: .left, name: "Less"), .init(key: .right, name: "More")], hasList: true, takesTwoTaps: true, cursor: settingsMenu?.cursor ?? 0)
        case .notebook: return Choices(go: "Open", back: "Close", hasList: true, takesTwoTaps: true, cursor: notebookMenu?.cursor ?? 0)
        case .letters: return Choices(go: "Close")
        case .scene: return projector?.question == nil ? Choices(go: "Next", back: "Skip") : Choices(go: "Pick", hasList: true, takesTwoTaps: true, cursor: projector?.question?.cursor ?? 0)
        case .choosingClass: return Choices(go: "Start", back: journey.heroClass == nil ? nil : "Back", hasList: true, takesTwoTaps: true, cursor: classMenu.cursor)
        case .map:
            return Choices(go: "Enter", back: "Title", more: [.init(key: .bag, name: "Bag"), .init(key: .notebook, name: "Notebook"), .init(key: .swap, name: "Class"), .init(key: .left, name: "<"), .init(key: .right, name: ">")])
        case .camp: return Choices(go: "Take", back: "Map", hasList: true, takesTwoTaps: true, cursor: shopMenu?.cursor ?? 0)
        case .bag: return Choices(go: "Use", back: "Close", hasList: true, takesTwoTaps: true, cursor: bagMenu?.cursor ?? 0)
        case .field: return fieldChoices
        case .vault: return vaultChoices
        case .finale: return Choices(go: "Map")
        }
    }

    private var vaultChoices: Choices {
        guard let lockGame, lockGame.phase == .locked else { return Choices(go: "Take") }
        switch lockGame.vault.lock {
        case .pins: return Choices(go: "Stop", back: "Leave")
        case .echo: return Choices(back: "Leave", more: [.init(key: .left, name: "Short"), .init(key: .right, name: "Long"), .init(key: .confirm, name: "Again")])
        case .spark: return Choices(go: "Spark", back: "Leave")
        }
    }

    /// The powers that are there, and what else fits under two thumbs.
    private var fieldChoices: Choices {
        guard let gear = quest?.hero.gear else { return Choices() }
        let keys: [(Power.Slot, Controls.Key)] = [(.strike, .strike), (.first, .first), (.second, .second), (.finale, .finale)]
        let powers = keys.filter { gear.has($0.0) }.map { Choices.Button(key: $0.1, name: gear.heroClass.power(in: $0.0).name) }
        let potions = journey.count(of: .potion)
        let rest: [Choices.Button] = [.init(key: .dash, name: "Dash"), .init(key: .reload, name: "Reload"), .init(key: .potion, name: "Potion \(potions)"), .init(key: .bag, name: "Bag"), .init(key: .back, name: "Map")]
        return Choices(walks: true, fights: true, more: powers + rest)
    }
}
