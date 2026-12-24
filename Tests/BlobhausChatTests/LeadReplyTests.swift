import BlobhausConnections
import XCTest
@testable import BlobhausChat

final class LeadReplyTests: XCTestCase {
    private func read(_ answer: String, taken: Set<String> = []) -> LeadReply {
        LeadReply(answer, helpers: [.claude, .codex], menu: .usual, taken: taken)
    }

    private func orders(_ json: String) -> String { "On it.\n\n```blobhaus\n\(json)\n```\n" }

    func testAPlainAnswerHasNoOrders() {
        let answer = "Use this:\n```swift\nlet a = 1\n```"
        XCTAssertEqual(read(answer).text, answer)
        XCTAssertTrue(read(answer).pieces.isEmpty)
    }

    func testOrdersNameAToolAndALevelAndGetAModel() {
        let reply = read(orders(#"{"pieces":[{"name":"api","title":"Add it","task":"Do it","tool":"codex","level":"deep"},{"name":"test","task":"Test it","tool":"claude","level":"light","after":["api"]}]}"#))
        XCTAssertEqual(reply.text, "On it.")
        XCTAssertNil(reply.problem)
        XCTAssertEqual(reply.pieces.map(\.provider), [.codex, .claude])
        XCTAssertEqual(reply.pieces.map(\.model), [ModelMenu.usual[.codex, .deep], "haiku"])
        XCTAssertEqual(reply.pieces.last?.after, ["api"])
    }

    func testAToolThatMayNotWorkIsReplaced() {
        let reply = read(orders(#"{"pieces":[{"name":"a","task":"x","tool":"openCode"},{"name":"b","task":"x"}]}"#))
        XCTAssertEqual(reply.pieces.map(\.provider), [.claude, .codex])
        XCTAssertEqual(reply.pieces.map(\.level), [.standard, .standard])
    }

    func testOrdersThatCannotWorkAreExplained() {
        let sevenPieces = (1...7).map { "{\"name\":\"\($0)\",\"task\":\"x\"}" }.joined(separator: ",")
        for (json, reason) in [
            ("{", "valid JSON"),
            (#"{"pieces":[{"name":"a","task":"x","after":["b"]},{"name":"b","task":"x"}]}"#, "isn't listed before"),
            (#"{"pieces":[{"name":"a","task":"x"},{"name":"a","task":"y"}]}"#, "already used"),
            ("{\"pieces\":[\(sevenPieces)]}", "At most"),
        ] {
            let reply = read(orders(json))
            XCTAssertTrue(reply.problem?.contains(reason) == true, "\(json): \(reply.problem ?? "no problem")")
            XCTAssertTrue(reply.pieces.isEmpty)
        }
    }

    func testAPieceMayBuildOnAnEarlierRound() {
        let reply = read(orders(#"{"pieces":[{"name":"fix","task":"x","after":["api"]}]}"#), taken: ["api"])
        XCTAssertNil(reply.problem)
        XCTAssertEqual(reply.pieces.first?.after, [])
    }

    func testQuestionsForTheMemory() {
        XCTAssertEqual(read(orders(#"{"look_up":["releases","", "mail"]}"#)).questions, ["releases", "mail"])
    }
}
