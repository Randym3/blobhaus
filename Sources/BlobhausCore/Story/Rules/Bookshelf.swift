/// Three stories, each saved on its own. One of them is open.
public struct Bookshelf: Codable, Equatable, Sendable {
    static let size = 3

    /// Nil where nothing has begun.
    private(set) var stories: [Journey?]
    private(set) var openStory: Int

    /// `journey` is from before there was a shelf.
    public init(journey: Journey? = nil) {
        stories = [journey] + Array(repeating: nil, count: Self.size - 1)
        openStory = 0
    }

    public var journey: Journey? { stories[openStory] }
    var hasStories: Bool { stories.contains { $0 != nil } }

    mutating func open(_ index: Int) { openStory = index }
    mutating func keep(_ journey: Journey) { stories[openStory] = journey.hasBegun ? journey : nil }
    mutating func erase(_ index: Int) { stories[index] = nil }

    /// The open story hears it, or the news would be lost.
    public mutating func receive(_ letter: Letter) { stories[openStory]?.receive(letter) }
}
