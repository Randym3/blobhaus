/// A scene that plays by itself: a few pictures, one after the other, with words under them.
struct Cinematic: Sendable {
    let moment: Moment
    let track: Track
    let shots: [Shot]
    /// Asked after the last line.
    var question: Question?

    /// One picture. Everything in it moves on its own, and `lines` are said while it is on screen.
    struct Shot: Sendable {
        let set: StageSet
        var cast: [Actor] = []
        /// Seconds of silence before the first line, to look around.
        var quiet = 0.9
        let lines: [Line]
    }

    /// Where a shot is. See `SetArt`.
    enum StageSet: Equatable, Sendable {
        /// The real workroom, with everybody at work.
        case workroom
        /// Mochi's desk from close up. The slip can have something written on it.
        case desk(slip: String)
        /// Mochi at the window, and a light on the mountain.
        case window
        /// One of the places the hero walks through.
        case place(Place)
        /// A lit window in a dark wall, and somebody doing sums behind it.
        case litWindow
        /// Black water. The bridge is only there where light falls on it.
        case water(bridge: Bridge)
        /// Nothing. `flame` is what is left in the lantern, from 0 to 1.
        case dark
        /// The round room on top of the mountain.
        case mirror
        /// Everything from above, at night. `othersShow` lights the windows that look this way.
        case below(othersShow: Bool)
        /// The lantern on the sill at home.
        case sill

        enum Bridge: Equatable, Sendable { case hidden, appearing, gone }
    }

    struct Actor: Equatable, Sendable {
        enum Role: Equatable, Sendable {
            case mochi
            /// Shorter every time. 1 is a new candle.
            case wick(height: Double)
            case sorrel
            /// Something big that waits, seen from a distance.
            case foe(Enemy.ID)
            case lantern(isLit: Bool)
        }

        let role: Role
        /// Where it is at the start of the shot, and where it goes.
        let from: Position
        var to: Position?
        /// How long that takes, in seconds.
        var seconds = 3.0
        var facesLeft = false
    }

    enum Speaker: Sendable {
        /// Mochi, but only we can hear it.
        case thought
        case mochi, wick, sorrel, clock

        var name: String {
            switch self {
            case .thought: return ""
            case .mochi: return "MOCHI"
            case .wick: return "WICK"
            case .sorrel: return "SORREL"
            case .clock: return "???"
            }
        }
    }

    struct Line: Sendable {
        let speaker: Speaker
        let text: String
        /// Heard as the line begins.
        var cue: Cue?
        /// The light on the mountain, or the lamp, gives its signal with this line.
        var signals = false
    }

    struct Question: Sendable {
        let text: String
        let answers: [(ending: Ending, text: String)]
        /// What Mochi thinks about each answer.
        let replies: [Ending: [Line]]
    }
}

/// Short ways to write lines, so that the script reads like one.
extension Cinematic.Line {
    static func thought(_ text: String, _ cue: Cue? = nil) -> Self { .init(speaker: .thought, text: text, cue: cue) }
    static func mochi(_ text: String, _ cue: Cue? = nil) -> Self { .init(speaker: .mochi, text: text, cue: cue) }
    static func wick(_ text: String, _ cue: Cue? = nil) -> Self { .init(speaker: .wick, text: text, cue: cue) }
    static func sorrel(_ text: String, _ cue: Cue? = nil) -> Self { .init(speaker: .sorrel, text: text, cue: cue) }
    static func clock(_ text: String, _ cue: Cue? = nil) -> Self { .init(speaker: .clock, text: text, cue: cue) }
    /// The four blinks that everything is about.
    static func signal(_ text: String) -> Self { .init(speaker: .thought, text: text, cue: .signal, signals: true) }
}

/// Long, long, long, short.
enum Signal {
    static let blinks: [Double] = [0.62, 0.62, 0.62, 0.2]
    static let gap = 0.24
    /// The rest between two signals.
    static let rest = 2.6

    static let length = blinks.reduce(0, +) + gap * Double(blinks.count - 1)

    /// How bright it is, from 0 to 1, some seconds after a signal began. It fades like a real bulb.
    static func brightness(at time: Double) -> Double {
        var start = 0.0
        for blink in blinks {
            if time < start { break }
            if time < start + blink { return min(1, (time - start) / 0.05) }
            let after = time - start - blink
            if after < gap { return max(0, 1 - after / 0.12) }
            start += blink + gap
        }
        return 0
    }

    /// The same, over and over.
    static func repeating(at clock: Double) -> Double { brightness(at: clock.truncatingRemainder(dividingBy: length + rest)) }
}
