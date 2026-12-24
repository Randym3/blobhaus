import Foundation

/// Plays one scene of the story: types the words, changes the pictures, and asks the question at the end.
struct Projector: Sendable {
    /// How long a picture takes to come out of the dark, and to go back into it.
    static let fade = 0.45

    let cinematic: Cinematic
    private(set) var clock = 0.0
    private(set) var shotIndex = 0
    private(set) var shotBeganAt = 0.0
    /// Set while the picture goes dark.
    private(set) var leavingAt: Double?
    /// Nil before the first line of a shot.
    private(set) var lineIndex: Int?
    private(set) var lineBeganAt = 0.0
    /// How many letters of the line are there.
    private(set) var typed = 0.0
    private(set) var question: Menu<Ending>?
    private(set) var answer: Ending?
    private(set) var isOver = false
    /// The people in the workroom, for scenes that go there.
    private(set) var room: World?
    /// Since the last look.
    var cues: [Cue] = []

    init(_ moment: Moment) {
        cinematic = moment.cinematic
        if cinematic.shots.contains(where: { $0.set == .workroom }) { room = StoryRoom.world(isMochiThere: moment == .blankSlip) }
    }

    var shot: Cinematic.Shot { cinematic.shots[shotIndex] }
    var shotAge: Double { clock - shotBeganAt }

    private var isLastShot: Bool { shotIndex == cinematic.shots.count - 1 }
    /// After the question come the thoughts about the answer.
    private var lines: [Cinematic.Line] { answer.flatMap { cinematic.question?.replies[$0] } ?? shot.lines }

    var line: Cinematic.Line? { question == nil ? lineIndex.map { lines[$0] } : nil }
    var isTyped: Bool { line.map { typed >= Double($0.text.utf8.count) } ?? false }

    /// How bright the light is that gives the signal, from 0 to 1. It keeps its rhythm, but starts over when a line is about it.
    var signal: Double {
        if let line, line.signals { return Signal.repeating(at: clock - lineBeganAt) }
        return Signal.repeating(at: shotAge)
    }

    /// 1 is fully dark.
    var darkness: Double {
        if let leavingAt { return min(1, (clock - leavingAt) / Self.fade) }
        return max(0, 1 - shotAge / Self.fade)
    }

    // MARK: Time

    mutating func advance(by seconds: Double, settings: GameSettings) {
        guard !isOver else { return }
        clock += seconds
        room?.advance(by: seconds)
        if let leavingAt {
            if clock - leavingAt >= Self.fade { showNextShot() }
            return
        }
        guard question == nil else { return }
        guard let line else {
            if shotAge > shot.quiet { begin(line: 0) }
            return
        }
        type(line, for: seconds, at: settings.pace.lettersPerSecond)
        let readingTime = 1.6 + 0.048 * Double(line.text.utf8.count)
        if settings.movesOnByItself, isTyped, clock - lineBeganAt > readingTime { goOn() }
    }

    private mutating func type(_ line: Cinematic.Line, for seconds: Double, at speed: Double) {
        let all = Double(line.text.utf8.count), before = typed
        guard before < all else { return }
        typed = min(all, before + speed * seconds)
        // A soft sound for every fifth letter is enough to hear somebody talk.
        if let murmur = line.speaker.murmur, Int(before / 5) != Int(typed / 5) || before == 0 { cues.append(murmur) }
    }

    private mutating func begin(line index: Int) {
        lineIndex = index
        lineBeganAt = clock
        typed = 0
        if let cue = lines[index].cue { cues.append(cue) }
    }

    private mutating func goOn() {
        if let lineIndex, lineIndex + 1 < lines.count { return begin(line: lineIndex + 1) }
        if isLastShot, let asked = cinematic.question, answer == nil { return ask(asked) }
        leavingAt = clock
    }

    private mutating func showNextShot() {
        guard !isLastShot else {
            isOver = true
            return
        }
        shotIndex += 1
        shotBeganAt = clock
        leavingAt = nil
        lineIndex = nil
    }

    private mutating func ask(_ asked: Cinematic.Question) {
        question = Menu(rows: asked.answers.map { .init(name: $0.text, choice: $0.ending) }, left: 50, top: 40.6, columnWidth: 64)
    }

    // MARK: Keys and mouse

    mutating func point(at pointer: Position) { question?.point(at: pointer) }

    mutating func hear(_ press: Press) {
        guard leavingAt == nil, !isOver else { return }
        if question != nil {
            guard let chosen = question?.hear(press) else {
                if [.up, .down].contains(press) { cues.append(.move) }
                return
            }
            cues.append(.pick)
            question = nil
            answer = chosen
            return begin(line: 0)
        }
        switch press {
        case .confirm, .click:
            guard let line else { return begin(line: 0) }
            if isTyped { goOn() } else { typed = Double(line.text.utf8.count) }
        case .back: skip()
        default: break
        }
    }

    /// Goes to the end, but never past a question.
    private mutating func skip() {
        guard let asked = cinematic.question, answer == nil else {
            shotIndex = cinematic.shots.count - 1
            leavingAt = clock
            return
        }
        shotIndex = cinematic.shots.count - 1
        shotBeganAt = clock
        lineIndex = 0
        ask(asked)
    }
}

private extension Cinematic.Speaker {
    /// Nil for thoughts, which leave the room to the music.
    var murmur: Cue? {
        switch self {
        case .thought: return nil
        case .mochi: return .murmurMochi
        case .wick: return .murmurWick
        case .sorrel: return .murmurSorrel
        case .clock: return .murmurClock
        }
    }
}

/// The workroom as the story shows it. It is the real one, only that the agents are actors.
enum StoryRoom {
    static func world(isMochiThere: Bool) -> World {
        var world = World(seed: 9)
        let failing = ToolUse(kind: .running, subject: "tests")
        func tell(_ name: String, _ happening: Happening) { world.hear(AgentEvent(agent: AgentID(provider: .claude, session: "story-" + name), project: "home", happening: happening)) }
        // Names are given in the order people come in, and Mochi is always the first.
        tell("mochi", .arrived)
        tell("pickle", .gotNewTask)
        tell("bloop", .gotNewTask)
        tell("nacho", .gotNewTask)
        tell("grimble", .gotNewTask)
        if !isMochiThere { tell("mochi", .left) }
        tell("pickle", .startedTool(ToolUse(kind: .coding, subject: "a")))
        tell("bloop", .startedTool(ToolUse(kind: .researching, subject: "b")))
        tell("nacho", .startedTool(ToolUse(kind: .coding, subject: "c")))
        tell("grimble", .failedTool(failing))
        for _ in 0..<500 { world.advance(by: 0.05) }
        // Comes in through the door as the scene begins.
        if !isMochiThere { tell("mochi", .arrived) }
        return world
    }
}
