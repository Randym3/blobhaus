import XCTest
@testable import BlobhausMemory

final class SentenceModelTests: XCTestCase {
    private func model() throws -> SentenceModel { try XCTUnwrap(SentenceModel(file: .meaningModel)) }

    /// The numbers come from the original model, run with ONNX Runtime. Rounding ours to 8 bits moves them a little.
    func testAgreesWithTheOriginalModel() throws {
        let model = try model()
        let expected: [String: [Float]] = [
            "Prices are stored in cents, because rounding broke invoices.": [-0.0382, -0.0634, -0.0092, 0.0119, -0.0194, -0.0923],
            "Café naïve—résumé! 東京 is `code_like()` #42 supercalifragilistic": [-0.058, -0.0703, -0.0285, -0.0164, 0.0072, -0.0094],
            "how do we send mail to customers": [-0.0146, -0.0166, 0.0104, -0.0388, -0.0122, -0.0135],
        ]
        for (text, numbers) in expected {
            for (ours, original) in zip(model.meaning(of: text), numbers) { XCTAssertEqual(ours, original, accuracy: 0.003, text) }
        }
    }

    func testOddTextsAreFine() throws {
        let model = try model()
        for text in ["", " \n", "\u{0}", "👩‍👩‍👧 emoji", String(repeating: "x", count: 5_000), String(repeating: "word ", count: 2_000)] {
            let meaning = model.meaning(of: text)
            XCTAssertEqual(meaning.count, SentenceModel.size)
            XCTAssertEqual(meaning.reduce(0) { $0 + $1 * $1 }, 1, accuracy: 0.001)
        }
    }

    func testAFileThatIsNoModelIsRefused() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("model-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertNil(SentenceModel(file: file))
        try Data(contentsOf: .meaningModel).prefix(1_000_000).write(to: file)
        XCTAssertNil(SentenceModel(file: file))
    }
}

extension URL {
    /// The one that goes into the app.
    static let meaningModel = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Resources/Meaning.model")
}
