/// A key or a click, once, at the moment it goes down.
enum Press: Equatable, Sendable {
    case up, down, left, right
    case confirm, back, bag, swap
    /// In cells of the screen.
    case click(Position)

    init?(_ key: Controls.Key, pointer: Position?) {
        switch key {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .shoot, .sword, .confirm: self = .confirm
        case .back: self = .back
        case .bag: self = .bag
        case .swap: self = .swap
        case .click:
            guard let pointer else { return nil }
            self = .click(pointer)
        case .reload, .fireball, .lightning, .dash: return nil
        }
    }
}
