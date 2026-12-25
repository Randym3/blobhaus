/// A key or a click, once, at the moment it goes down.
enum Press: Equatable, Sendable {
    case up, down, left, right
    case confirm, back, bag, swap, notebook
    /// In cells of the screen.
    case click(Position)

    init?(_ key: Controls.Key, pointer: Position?) {
        switch key {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .shoot, .strike, .confirm: self = .confirm
        case .back: self = .back
        case .bag: self = .bag
        case .swap: self = .swap
        case .notebook: self = .notebook
        case .click:
            guard let pointer else { return nil }
            self = .click(pointer)
        case .reload, .first, .second, .finale, .potion, .dash: return nil
        }
    }

    var isClick: Bool {
        if case .click = self { return true }
        return false
    }

    var movesCursor: Bool { self == .up || self == .down || self == .left || self == .right }

    /// Goes on, however the player says it.
    var isYes: Bool { self == .confirm || isClick }
}
