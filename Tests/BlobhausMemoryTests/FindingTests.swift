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

    private func store() throws -> MemoryStore {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("finding-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: folder) }
        let store = try MemoryStore(file: folder.appendingPathComponent("memory.sqlite"))
        let conversation = Conversation(session: "earlier", project: "/work/shop", agent: "Codex")
        for memory in Self.memories { try store.hear(reply: "Remember (fact): \(memory)", in: conversation) }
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
}
