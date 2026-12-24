import XCTest
@testable import BlobhausMemory

/// Checks on one realistic project that requests bring up the right memory, and that others stay quiet.
final class FindingTests: XCTestCase {
    private static let memories = [
        "Service Bus carries the orders between checkout and shipping.",
        "Prices are stored in cents, because rounding broke invoices.",
        "The checkout tests hang unless Redis is running.",
        "Use pnpm, because npm broke the lockfile.",
        "Deploys go out through GitHub Actions when a tag is pushed.",
        "The login page uses Auth0, and staging has its own tenant.",
        "Safari needs a user gesture before audio plays.",
        "The admin dashboard is written in Svelte, the rest in React.",
        "Database migrations run by hand before each release.",
        "Images are resized by a Lambda function, not by the server.",
        "The person wants small commits with one change each.",
        "Postmark sends the emails (mail, newsletter, customers). SendGrid was dropped for poor delivery.",
    ]

    private func store(model: URL? = nil) throws -> MemoryStore {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("finding-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: folder) }
        let store = try MemoryStore(file: folder.appendingPathComponent("memory.sqlite"), model: model)
        let conversation = Conversation(session: "earlier", project: "/work/shop", agent: "Codex")
        for memory in Self.memories { try store.hear(reply: "Remember (fact): \(memory)", in: conversation) }
        try store.learnMeanings()
        return store
    }

    private func assertFinds(_ expected: [String: String], in store: MemoryStore) throws {
        for (request, start) in expected {
            let found = try store.recall(request, project: "/work/shop").memories.map(\.text)
            XCTAssertTrue(found.first?.hasPrefix(start) == true, "\(request): \(found)")
        }
    }

    private static let unrelated = [
        "make the header blue", "rename this variable", "what does this function return?", "add a dark mode switch to settings",
    ]

    func testRequestsBringUpTheRightMemory() throws {
        let store = try store()
        try assertFinds([
            "why do the checkout tests hang on CI": "The checkout tests",
            "invoices show the wrong prices": "Prices are stored",
            "install a package, is it npm? the lockfile changed": "Use pnpm",
            "audio does not play in safari": "Safari needs",
            "how do we send mail to customers": "Postmark sends",
            "set up a login for the staging site": "The login page",
        ], in: store)
        for request in Self.unrelated { XCTAssertEqual(try store.recall(request, project: "/work/shop").memories, [], request) }
    }

    /// None of these share a telling word with the memory they need.
    func testTheChatFindsMemoriesByTheirMeaning() throws {
        let store = try store(model: .meaningModel)
        for (request, start) in [
            "how do customers hear from us": "Postmark sends",
            "the sound is silent on my iPhone": "Safari needs",
            "money amounts are off by a penny": "Prices are stored",
            "which package manager should I use": "Use pnpm",
            "how does a new version reach production": "Deploys go",
            "users can't sign in": "The login page",
            "make thumbnails for the product photos": "Images are resized",
            "add a column to the users table": "Database migrations",
        ] {
            let found = try store.recall(request, project: "/work/shop", scope: .chat).memories.map(\.text)
            XCTAssertTrue(found.prefix(5).contains { $0.hasPrefix(start) }, "\(request): \(found)")
        }
    }

    func testRemindersStayQuietWithTheModelToo() throws {
        let store = try store(model: .meaningModel)
        for request in Self.unrelated { XCTAssertEqual(try store.recall(request, project: "/work/shop").memories, [], request) }
        XCTAssertEqual(try store.recall("money amounts are off by a penny", project: "/work/shop").memories.map(\.id), [2])
    }

    func testALongAnswerIsFoundByAnyOfItsParts() throws {
        let store = try store(model: .meaningModel)
        let talk = Conversation(session: "talk", project: "/work/shop", agent: "Codex")
        let filler = (1...60).map { "Step \($0) of the build went through without anything worth telling." }.joined(separator: "\n")
        try store.hear(request: "Clean up the build", in: talk)
        try store.hear(reply: "\(filler)\nThe refund button charged people twice, so I made it idempotent.\n\(filler)", in: talk)
        XCTAssertFalse(try store.learnMeanings())
        let found = try store.recall("someone paid double", project: "/work/shop", scope: .chat).snippets
        XCTAssertTrue(found.first?.excerpt.contains("refund button") == true, "\(found.map(\.excerpt))")
    }

    func testMeaningsFollowTheirMemories() throws {
        let store = try store(model: .meaningModel)
        func passages() throws -> Int { try store.database.run("SELECT count(*) AS n FROM passage WHERE source = 'memory'").first?["n"]?.integer ?? -1 }
        XCTAssertEqual(try passages(), Self.memories.count)
        let prices = try XCTUnwrap(try store.memories().first { $0.text.hasPrefix("Prices") })
        try store.forget(prices)
        XCTAssertEqual(try passages(), Self.memories.count - 1)
        XCTAssertFalse(try store.recall("money amounts are off by a penny", project: "/work/shop", scope: .chat).memories.contains(prices))
        try store.forgetEverything()
        XCTAssertEqual(try passages(), 0)
    }

    func testLearningCanBeSpreadOut() throws {
        let store = try store()
        let later = try MemoryStore(file: store.file, model: .meaningModel)
        XCTAssertTrue(try later.learnMeanings(most: 5))
        XCTAssertFalse(try later.learnMeanings(most: 100))
    }
}
