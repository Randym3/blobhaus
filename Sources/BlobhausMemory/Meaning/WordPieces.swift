import Foundation

/// Cuts text into the pieces that the language model knows, such as "play" and "##ing". Follows BERT's rules.
struct WordPieces {
    private let numbers: [Substring: Int]
    private let unknown: Int
    private let start: Int
    private let end: Int

    private static let mostCharactersPerWord = 100

    /// One piece per line. Its line is its number.
    init?(vocabulary: String) {
        var numbers: [Substring: Int] = [:]
        for (number, piece) in vocabulary.split(separator: "\n", omittingEmptySubsequences: false).enumerated() { numbers[piece] = number }
        guard let unknown = numbers["[UNK]"], let start = numbers["[CLS]"], let end = numbers["[SEP]"] else { return nil }
        (self.numbers, self.unknown, self.start, self.end) = (numbers, unknown, start, end)
    }

    /// Leaves out what comes after `most` pieces.
    func numbers(of text: String, most: Int) -> [Int] {
        var found = [start]
        for word in Self.words(of: text) {
            found += pieces(of: word)
            if found.count >= most { break }
        }
        return found.prefix(most - 1) + [end]
    }

    /// The longest known piece first, then the longest that continues it.
    private func pieces(of word: String) -> [Int] {
        guard word.unicodeScalars.count <= Self.mostCharactersPerWord else { return [unknown] }
        var found: [Int] = []
        var rest = word.unicodeScalars[...]
        while !rest.isEmpty {
            var piece = rest
            var number: Int?
            while !piece.isEmpty {
                number = numbers[Substring(found.isEmpty ? String(piece) : "##" + String(piece))]
                if number != nil { break }
                piece.removeLast()
            }
            guard let number else { return [unknown] }
            found.append(number)
            rest = rest[piece.endIndex...]
        }
        return found
    }

    /// Lowercase and without accents. Every punctuation mark and every Chinese character is a word of its own.
    private static func words(of text: String) -> [String] {
        var words: [String] = []
        var word = String.UnicodeScalarView()
        func finishWord() {
            if !word.isEmpty { words.append(String(word)) }
            word = String.UnicodeScalarView()
        }
        for scalar in text.lowercased().decomposedStringWithCanonicalMapping.unicodeScalars {
            if scalar.properties.isWhitespace {
                finishWord()
            } else if isPunctuation(scalar) || isChinese(scalar) {
                finishWord()
                words.append(String(scalar))
            } else {
                switch scalar.properties.generalCategory {
                case .nonspacingMark, .control, .format, .privateUse, .unassigned, .surrogate: continue
                default: word.append(scalar)
                }
            }
        }
        finishWord()
        return words
    }

    private static func isPunctuation(_ scalar: Unicode.Scalar) -> Bool {
        if scalar.isASCII { return (33...47).contains(scalar.value) || (58...64).contains(scalar.value) || (91...96).contains(scalar.value) || (123...126).contains(scalar.value) }
        switch scalar.properties.generalCategory {
        case .connectorPunctuation, .dashPunctuation, .openPunctuation, .closePunctuation, .initialPunctuation, .finalPunctuation, .otherPunctuation:
            return true
        default: return false
        }
    }

    private static func isChinese(_ scalar: Unicode.Scalar) -> Bool {
        [0x4E00...0x9FFF, 0x3400...0x4DBF, 0x20000...0x2CEAF, 0xF900...0xFAFF, 0x2F800...0x2FA1F].contains { $0.contains(Int(scalar.value)) }
    }
}
