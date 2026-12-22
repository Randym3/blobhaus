import BlobhausCore
import XCTest

final class ProviderNamesTests: XCTestCase {
    func testPeopleCanTypeTheNamesTheyKnow() {
        XCTAssertEqual(Provider.matching("ChatGPT"), [.codex])
        XCTAssertEqual(Provider.matching("codex cli"), [.codex])
        XCTAssertEqual(Provider.matching("Claude Code"), [.claude])
        XCTAssertEqual(Provider.matching("Open Code CLIs"), [.openCode])
        XCTAssertEqual(Provider.matching("ChatGPT and Claude"), [.claude, .codex])
    }

    func testTheStartOfANameIsEnough() {
        XCTAssertEqual(Provider.matching("cla"), [.claude])
        XCTAssertEqual(Provider.matching("chat"), [.codex])
        XCTAssertEqual(Provider.matching("openc"), [.openCode])
    }

    func testNothingTypedOffersEverythingAndUnknownNamesOfferNothing() {
        XCTAssertEqual(Provider.matching(" "), Provider.allCases)
        XCTAssertEqual(Provider.matching("toaster"), [])
    }
}
