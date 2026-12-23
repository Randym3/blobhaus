import Foundation

public struct FileChange: Codable, Equatable, Identifiable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case added, deleted, edited

        init(letter: String) {
            switch letter {
            case "A": self = .added
            case "D": self = .deleted
            default: self = .edited
            }
        }
    }

    public let path: String
    public let kind: Kind
    /// Lines. Nil for files that aren't text.
    public let added: Int?
    public let removed: Int?

    public var id: String { path }
}

/// The changed lines of one file, ready to show.
public struct Patch: Equatable, Sendable {
    public struct Line: Equatable, Identifiable, Sendable {
        public enum Kind: Sendable { case added, removed, same, gap }

        public let id: Int
        public let kind: Kind
        /// In the new file, or in the old file for a removed line. Nil for a gap.
        public let number: Int?
        public let text: String
    }

    public private(set) var lines: [Line] = []
    /// How many lines are left out, because nobody reads that many.
    public private(set) var hiddenLines = 0

    static let mostLines = 2000

    /// Reads what "git diff" prints for one file.
    init(_ diff: String) {
        var old = 0, new = 0
        // Only "\n" ends a line here. Swift would treat "\r\n" as one character and miss it.
        for slice in diff.utf8.split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: false) {
            let line = String(decoding: slice, as: UTF8.self)
            if line.hasPrefix("@@ "), let starts = Self.starts(ofHunk: line) {
                if !lines.isEmpty { add(.gap, nil, "") }
                (old, new) = starts
                continue
            }
            // Everything before the first "@@" is about the file, not in it.
            guard new > 0 || old > 0 else { continue }
            let text = String(line.dropFirst())
            switch line.unicodeScalars.first {
            case "+": add(.added, new, text); new += 1
            case "-": add(.removed, old, text); old += 1
            case " ": add(.same, new, text); old += 1; new += 1
            default: break
            }
        }
    }

    private mutating func add(_ kind: Line.Kind, _ number: Int?, _ text: String) {
        guard lines.count < Self.mostLines else { hiddenLines += 1; return }
        lines.append(Line(id: lines.count, kind: kind, number: number, text: text))
    }

    /// "@@ -10,6 +12,7 @@" starts at line 10 of the old file and line 12 of the new one.
    private static func starts(ofHunk line: String) -> (Int, Int)? {
        let numbers = line.split(separator: " ").prefix(3).dropFirst().compactMap { range in
            Int(range.dropFirst().prefix { $0 != "," })
        }
        return numbers.count == 2 ? (numbers[0], numbers[1]) : nil
    }
}
