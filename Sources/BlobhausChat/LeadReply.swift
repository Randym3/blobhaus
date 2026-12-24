import BlobhausConnections
import BlobhausCore
import Foundation

/// What the lead wants, read from the end of its answer. Orders are JSON in a code block marked "blobhaus",
/// which every tool and model can write.
struct LeadReply: Equatable {
    /// Everything besides the orders, for the person.
    var text: String
    var questions: [String] = []
    var pieces: [Piece] = []
    /// Why the orders can't be followed, for the lead to fix.
    var problem: String?

    static let mostPieces = 6
    static let mostQuestions = 5

    private struct Orders: Decodable {
        struct Piece: Decodable {
            let name: String
            let title: String?
            let task: String
            let tool: String?
            let level: String?
            let after: [String]?
        }

        let look_up: [String]?
        let pieces: [Piece]?
    }

    /// `helpers` are the tools that may work. `taken` are names from earlier rounds.
    init(_ answer: String, helpers: [Provider], menu: ModelMenu, taken: Set<String> = []) {
        guard let block = Self.lastBlock(in: answer) else {
            text = answer.trimmingCharacters(in: .whitespacesAndNewlines)
            return
        }
        text = answer.replacingCharacters(in: block.whole, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            let orders = try JSONDecoder().decode(Orders.self, from: Data(answer[block.inside].utf8))
            questions = Array((orders.look_up ?? []).filter { !$0.isEmpty }.prefix(Self.mostQuestions))
            pieces = try Self.pieces(orders.pieces ?? [], helpers: helpers, menu: menu, taken: taken)
        } catch let error as Unclear {
            problem = error.reason
        } catch {
            problem = "The blobhaus block isn't valid JSON of the described shape."
        }
    }

    private struct Unclear: Error { let reason: String }

    private static func pieces(_ orders: [Orders.Piece], helpers: [Provider], menu: ModelMenu, taken: Set<String>) throws -> [Piece] {
        guard !orders.isEmpty else { return [] }
        guard !helpers.isEmpty else { throw Unclear(reason: "No tool is available for work, so nothing can be handed out.") }
        guard orders.count <= mostPieces else { throw Unclear(reason: "At most \(mostPieces) pieces at a time.") }
        var known = taken
        return try orders.enumerated().map { place, order in
            guard !known.contains(order.name), !order.name.isEmpty else { throw Unclear(reason: "The name \"\(order.name)\" is empty or already used.") }
            let after = order.after ?? []
            // Only looking back also rules out pieces that wait for each other.
            if let stranger = after.first(where: { !known.contains($0) }) {
                throw Unclear(reason: "\"\(order.name)\" comes after \"\(stranger)\", which isn't listed before it.")
            }
            known.insert(order.name)
            let wanted = order.tool.flatMap { name in helpers.first { $0.rawValue.lowercased() == name.lowercased() } }
            let provider = wanted ?? helpers[place % helpers.count]
            let level = order.level.flatMap { Level(rawValue: $0.lowercased()) } ?? .standard
            return Piece(
                name: order.name, title: order.title ?? order.name, words: order.task, level: level,
                after: after.filter { !taken.contains($0) }, provider: provider, model: menu[provider, level]
            )
        }
    }

    private static let block = try! NSRegularExpression(pattern: #"^[ \t]*```[ \t]*blobhaus[ \t]*\r?\n([\s\S]*?)^[ \t]*```[ \t]*$"#, options: [.anchorsMatchLines])

    private static func lastBlock(in answer: String) -> (whole: Range<String.Index>, inside: Range<String.Index>)? {
        guard let match = block.matches(in: answer, range: NSRange(answer.startIndex..., in: answer)).last,
              let whole = Range(match.range, in: answer), let inside = Range(match.range(at: 1), in: answer)
        else { return nil }
        return (whole, inside)
    }
}
