/// The words of a request that are worth searching for.
struct SearchWords {
    let words: [String]

    private static let most = 24

    private static let common = Set("""
        a about add all also am an and any are as ask at be been but by can change code could did do does don each file files find fix for \
        from get give go good had has have he help hey hi how i if in into is it its just let like ll look lot make me more my need new no \
        not now of ok okay on one or our out over please re run s see she should show so some start still t take tell than thanks that the \
        their them then there these they thing this to too try up us use ve want was way we well were what when where which while who why \
        will with work would yeah yes you your
        """.split(whereSeparator: \.isWhitespace).map(String.init))

    init(_ text: String) {
        var words: [String] = []
        for word in text.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        where word.count > 1 && !Self.common.contains(word) && !words.contains(word) {
            words.append(word)
            if words.count == Self.most { break }
        }
        self.words = words
    }

    /// Quoted, because the words may be part of SQLite's own search language.
    var anyOfThem: String { words.map(Self.quoted).joined(separator: " OR ") }

    static func quoted(_ word: String) -> String { "\"\(word)\"" }
}
