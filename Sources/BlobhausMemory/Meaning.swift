import Foundation
#if canImport(NaturalLanguage)
import NaturalLanguage
#endif

/// Turns a sentence into numbers that are close together for sentences that mean similar things.
public struct Meaning {
    let vector: (String) -> [Float]?

    public init(vector: @escaping (String) -> [Float]?) {
        self.vector = vector
    }

    /// Apple's own model, which runs on this Mac and sends nothing anywhere. Nil where there is none.
    public static let onThisMac: Meaning? = {
        #if canImport(NaturalLanguage)
        guard let model = NLEmbedding.sentenceEmbedding(for: .english) else { return nil }
        return Meaning { sentence in model.vector(for: sentence.lowercased())?.map(Float.init) }
        #else
        return nil
        #endif
    }()

    /// 1 for the same direction, 0 for nothing in common.
    static func likeness(_ one: [Float], _ other: [Float]) -> Float {
        guard one.count == other.count else { return 0 }
        var product: Float = 0, oneLength: Float = 0, otherLength: Float = 0
        for (a, b) in zip(one, other) {
            product += a * b
            oneLength += a * a
            otherLength += b * b
        }
        return oneLength > 0 && otherLength > 0 ? product / (oneLength * otherLength).squareRoot() : 0
    }
}
