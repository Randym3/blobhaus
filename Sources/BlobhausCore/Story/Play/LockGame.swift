import Foundation

/// Opening one locked chest. Nothing can go wrong for good: a mistake only costs a moment, and the bonus.
struct LockGame: Sendable {
    enum Phase: Equatable, Sendable {
        case locked
        /// The lid goes up, and things come out one by one.
        case open
    }

    enum Limit {
        static let pins = 3
        /// Seconds between two things that come out.
        static let betweenThings = 0.55
        /// How long the lid takes.
        static let lid = 0.9
    }

    let vault: Vault
    let stage: Stage
    let page: Int?
    private(set) var phase = Phase.locked
    private(set) var clock = 0.0
    private(set) var phaseBeganAt = 0.0
    private(set) var mistakes = 0
    private(set) var lastMistakeAt = -10.0
    var cues: [Cue] = []

    // The pins.
    private(set) var pinsSet = 0
    private(set) var pinSetAt = -10.0
    /// Where each pin has to be stopped, from 0 to 1.
    private(set) var notches: [Double] = []
    let notchWidth: Double

    // The echo.
    /// True is long.
    private(set) var pattern: [Bool] = []
    private(set) var heard: [Bool] = []
    /// When the chest began to show the pattern.
    private(set) var showingSince = 0.6
    private(set) var pressedAt = -10.0
    private var blinksShown = 0

    // The spark.
    private(set) var sparkSpentAt: Double?

    init(_ vault: Vault, at stage: Stage, difficulty: Difficulty, seed: UInt64) {
        self.vault = vault
        self.stage = stage
        page = Notebook.page(at: stage)
        notchWidth = difficulty == .hard ? 0.13 : 0.2
        var dice = Dice(seed: seed)
        notches = (0..<Limit.pins).map { _ in .random(in: 0.25...0.85, using: &dice) }
        // The first one is the signal from the mountain, for whoever has listened.
        let isFirst = Stage.all.first { $0.vault?.lock == .echo } == stage
        pattern = isFirst ? [true, true, true, false] : (0..<(stage.world == 1 ? 5 : 6)).map { _ in Bool.random(using: &dice) }
    }

    /// No mistake, more gold.
    var gold: Int { mistakes == 0 && vault.lock != .spark ? vault.gold * 3 / 2 : vault.gold }

    // MARK: Time

    mutating func advance(by seconds: Double) {
        clock += seconds
        if phase == .open { return announceThings(before: clock - seconds) }
        if vault.lock == .echo { showPattern() }
        if let sparkSpentAt, clock - sparkSpentAt > 1.1 { open() }
        // The last pin stays in sight for a moment, and so does the last blink.
        if vault.lock == .pins, pinsSet == Limit.pins, clock - pinSetAt > 0.45 { open() }
        if vault.lock == .echo, heard == pattern, clock - pressedAt > 0.5 { open() }
    }

    private mutating func open() {
        phase = .open
        phaseBeganAt = clock
        cues.append(.lid)
    }

    /// What comes out, in order.
    enum Thing: Equatable, Sendable {
        case gold(Int), item(Item), charm(Charm), page(Int)
    }

    var things: [Thing] {
        [.gold(gold)] + vault.items.map { .item($0) } + (vault.charm.map { [.charm($0)] } ?? []) + (page.map { [.page($0)] } ?? [])
    }

    /// How many of them are out already.
    var thingsOut: Int {
        guard phase == .open else { return 0 }
        return min(things.count, max(0, Int((clock - phaseBeganAt - Limit.lid) / Limit.betweenThings) + (clock - phaseBeganAt > Limit.lid ? 1 : 0)))
    }

    var isEmpty: Bool { phase == .open && thingsOut == things.count }

    private mutating func announceThings(before: Double) {
        let index = Int(((clock - phaseBeganAt - Limit.lid) / Limit.betweenThings).rounded(.down))
        let last = Int(((before - phaseBeganAt - Limit.lid) / Limit.betweenThings).rounded(.down))
        guard index != last, things.indices.contains(index) else { return }
        switch things[index] {
        case .gold: cues.append(.buy)
        case .item: cues.append(.item)
        case .charm: cues.append(.levelUp)
        case .page: cues.append(.paper)
        }
    }

    // MARK: The pins

    /// The pin swings up and down, faster with every one that is set.
    var pinHeight: Double {
        let speed = 0.62 + 0.2 * Double(pinsSet)
        let along = (clock * speed).truncatingRemainder(dividingBy: 1) * 2
        return along < 1 ? along : 2 - along
    }

    private mutating func stopPin() {
        guard pinsSet < Limit.pins, clock - pinSetAt > 0.15 else { return }
        if abs(pinHeight - notches[pinsSet]) <= notchWidth / 2 {
            pinsSet += 1
            pinSetAt = clock
            cues.append(.pinHit)
        } else {
            pinsSet = max(0, pinsSet - 1)
            stumble()
        }
    }

    private mutating func stumble() {
        mistakes += 1
        lastMistakeAt = clock
        cues.append(.pinMiss)
    }

    // MARK: The echo

    static func length(ofLong isLong: Bool) -> Double { isLong ? 0.5 : 0.17 }
    private static let gap = 0.26

    private var patternLength: Double { pattern.reduce(0) { $0 + Self.length(ofLong: $1) + Self.gap } }

    /// Which blink is lit right now, while the chest shows how it goes.
    var litBlink: Int? {
        var start = showingSince
        for (index, isLong) in pattern.enumerated() {
            if clock < start { return nil }
            if clock < start + Self.length(ofLong: isLong) { return index }
            start += Self.length(ofLong: isLong) + Self.gap
        }
        return nil
    }

    var isListening: Bool { clock > showingSince + patternLength }

    private mutating func showPattern() {
        guard let litBlink, litBlink == blinksShown else { return }
        blinksShown += 1
        cues.append(pattern[litBlink] ? .blinkLong : .blinkShort)
    }

    private mutating func repeatBlink(isLong: Bool) {
        guard isListening, heard.count < pattern.count else { return }
        pressedAt = clock
        guard pattern[heard.count] == isLong else {
            heard = []
            stumble()
            return showAgain(after: 0.9)
        }
        heard.append(isLong)
        cues.append(isLong ? .blinkLong : .blinkShort)
    }

    private mutating func showAgain(after pause: Double) {
        heard = []
        showingSince = clock + pause
        blinksShown = 0
    }

    // MARK: Keys and mouse

    /// The two plates to click on, for whoever uses the mouse.
    static let shortPlate = Position(x: 57, y: 35), longPlate = Position(x: 93, y: 35)

    /// Returns true when a spark was spent.
    mutating func hear(_ press: Press, sparks: Int) -> Bool {
        guard phase == .locked else { return false }
        switch vault.lock {
        case .pins:
            if press == .confirm || press.isClick { stopPin() }
        case .echo:
            switch press {
            case .left: repeatBlink(isLong: false)
            case .right: repeatBlink(isLong: true)
            case .confirm: if isListening, heard.isEmpty { showAgain(after: 0.3) }
            case .click(let pointer):
                if pointer.distance(to: Self.shortPlate) < 14 { repeatBlink(isLong: false) } else if pointer.distance(to: Self.longPlate) < 14 { repeatBlink(isLong: true) }
            default: break
            }
        case .spark:
            guard press == .confirm || press.isClick, sparkSpentAt == nil else { return false }
            guard sparks > 0 else {
                cues.append(.refuse)
                lastMistakeAt = clock
                return false
            }
            sparkSpentAt = clock
            cues.append(.spark)
            return true
        }
        return false
    }
}
