import BlobhausCore
#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// The game in a web page. It does what Arcade does in the Mac app.
struct WebGame {
    /// The page names keys by their place in this list. Keep it the same as in Web/controls.js.
    private static let keys: [Controls.Key] = [
        .up, .down, .left, .right, .confirm, .click, .back, .bag, .swap, .notebook,
        .shoot, .reload, .dash, .strike, .first, .second, .finale, .potion,
    ]

    var controls = Controls()
    private var wallet = Wallet()
    private var adventure = Adventure()
    private var writer = PictureWriter()
    /// Plays by itself, to test the page.
    private var pilot: AdventurePilot?

    /// What the page reads next. Kept here so that it stays in place until the next call.
    private(set) var numbers: ContiguousArray<UInt32> = []
    private(set) var text: ContiguousArray<UInt8> = []

    mutating func start(saved: [UInt8], seed: UInt64) -> Bool {
        let old = saved.isEmpty ? Wallet() : try? JSONDecoder().decode(Wallet.self, from: Data(saved))
        wallet = old ?? Wallet()
        controls = Controls()
        adventure = Adventure(stories: wallet.stories, settings: wallet.settings, gold: wallet.gold, difficulty: .hard, seed: seed)
        return old != nil
    }

    mutating func press(_ key: Int) { if Self.keys.indices.contains(key) { controls.press(Self.keys[key]) } }
    mutating func release(_ key: Int) { if Self.keys.indices.contains(key) { controls.release(Self.keys[key]) } }

    mutating func advance(by seconds: Double) {
        adventure.advance(by: seconds, controls: pilot?.controls(for: adventure) ?? controls)
        controls.forgetFreshPresses()
    }

    mutating func letPilotPlay(as heroClass: Int) { pilot = AdventurePilot(heroClass: HeroClass.allCases[heroClass], reaction: 0.2) }

    mutating func paint() -> UnsafePointer<UInt32>? {
        writer.write(adventure.painted())
        swap(&numbers, &writer.numbers)
        return numbers.withUnsafeBufferPointer { $0.baseAddress }
    }

    private struct News: Encodable {
        struct Button: Encodable { let key: Int, name: String }
        let cues: [String]
        let track: String
        let music: Int, sounds: Int
        let needsSaving: Bool
        let walks: Bool, fights: Bool
        let go: String?, back: String?
        let more: [Button]
        let hasList: Bool, takesTwoTaps: Bool
        let cursor: Int
    }

    mutating func tellNews() -> UnsafePointer<UInt8>? {
        let choices = adventure.choices
        let news = News(
            cues: adventure.takeCues().map(\.rawValue), track: adventure.track.rawValue, music: adventure.settings.music, sounds: adventure.settings.sounds,
            needsSaving: adventure.needsSaving, walks: choices.walks, fights: choices.fights, go: choices.go, back: choices.back,
            more: choices.more.compactMap { button in Self.keys.firstIndex(of: button.key).map { News.Button(key: $0, name: button.name) } },
            hasList: choices.hasList, takesTwoTaps: choices.takesTwoTaps, cursor: choices.cursor
        )
        return tell(news)
    }

    mutating func save() -> UnsafePointer<UInt8>? {
        wallet.keep(adventure.stories, gold: adventure.gold, defeated: adventure.defeated)
        wallet.settings = adventure.settings
        adventure.markSaved()
        return tell(wallet)
    }

    private mutating func tell(_ something: some Encodable) -> UnsafePointer<UInt8>? {
        text = ContiguousArray((try? JSONEncoder().encode(something)) ?? Data())
        return text.withUnsafeBufferPointer { $0.baseAddress }
    }
}
