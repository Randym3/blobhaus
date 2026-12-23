/// What a hacker is up to: run to cover, duck, lean out and aim, shoot, and duck again.
struct Gunfight: Sendable {
    enum Phase: Equatable, Sendable {
        case running(since: Double)
        case hiding(until: Double)
        case aiming(since: Double)
        case shooting(left: Int, nextAt: Double)
    }

    /// Long enough to see it coming and duck.
    static let aimTime = 0.95
    /// The aim holds still this long before the shot, so a step aside works.
    static let lockTime = 0.32

    /// Whoever can't get to cover in this time shoots from where it is.
    static let longestRun = 4.0

    var phase: Phase
    var cover: Cover.ID?
    var aim = Heading.right

    var isPeeking: Bool {
        switch phase {
        case .aiming, .shooting: return true
        case .running, .hiding: return false
        }
    }
}
