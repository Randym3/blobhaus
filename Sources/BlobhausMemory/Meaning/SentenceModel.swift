import Foundation

/// Turns a text into a direction in space, so that texts about the same thing point the same way,
/// even when they share no words. Runs on this Mac and sends nothing anywhere.
///
/// The model is BGE small, a BERT with 12 layers. Tools/make_meaning_model.py makes its file.
final class SentenceModel {
    static let size = 384
    private static let mostPieces = 512
    private static let layerCount = 12
    private static let headCount = 12
    private static let innerSize = 1536
    /// The model was trained with these words in front of a question, but not in front of an answer.
    private static let questionMark = "Represent this sentence for searching relevant passages: "

    private let pieces: WordPieces
    private let pieceMeanings: PackedMatrix
    private let places: Matrix
    private let segment: [Float]
    private let firstNorm: Norm
    private let layers: [Layer]

    /// Nil if the file is missing or isn't a model.
    init?(file: URL) {
        guard let data = try? Data(contentsOf: file, options: .alwaysMapped), var reader = ModelReader(data) else { return nil }
        guard let pieces = WordPieces(vocabulary: reader.vocabulary) else { return nil }
        self.pieces = pieces
        let vocabularySize = reader.vocabulary.utf8.reduce(1) { $0 + ($1 == UInt8(ascii: "\n") ? 1 : 0) }
        let size = Self.size
        let expected = Self.fileSize(afterHead: reader.position, vocabularySize: vocabularySize)
        guard data.count == expected else { return nil }

        pieceMeanings = reader.packedMatrix(rows: vocabularySize, columns: size)
        places = reader.packedMatrix(rows: Self.mostPieces, columns: size).unpacked
        segment = reader.list(size)
        firstNorm = Norm(&reader)
        layers = (0..<Self.layerCount).map { _ in Layer(&reader) }
    }

    /// Always `size` numbers, and as a direction it has length 1.
    func meaning(of text: String, isQuestion: Bool = false) -> [Float] {
        let numbers = pieces.numbers(of: isQuestion ? Self.questionMark + text : text, most: Self.mostPieces)
        var state = Matrix(rows: numbers.count, columns: Self.size, numbers: numbers.flatMap(pieceMeanings.row))
        for index in state.numbers.indices { state.numbers[index] += places.numbers[index] + segment[index % Self.size] }
        firstNorm.apply(to: &state)
        for layer in layers { state = layer.read(state) }
        // The first piece stands for the whole text.
        let first = state.numbers.prefix(Self.size)
        let length = first.reduce(0) { $0 + $1 * $1 }.squareRoot()
        return first.map { $0 / max(length, .leastNormalMagnitude) }
    }

    private static func fileSize(afterHead head: Int, vocabularySize: Int) -> Int {
        func packed(_ rows: Int, _ columns: Int) -> Int { rows * 4 + rows * columns }
        let list = size * 4
        let layer = 4 * (packed(size, size) + list) + 2 * list
            + packed(size, innerSize) + innerSize * 4 + packed(innerSize, size) + list + 2 * list
        return head + packed(vocabularySize, size) + packed(mostPieces, size) + 3 * list + layerCount * layer
    }

    // MARK: Parts of the network

    private struct Dense {
        let weights: Matrix
        let bias: [Float]

        init(_ reader: inout ModelReader, from: Int, to: Int) {
            weights = reader.packedMatrix(rows: from, columns: to).unpacked
            bias = reader.list(to)
        }

        func apply(to input: Matrix) -> Matrix {
            var output = input * weights
            output.updateRows { row in for index in row.indices { row[index] += bias[index] } }
            return output
        }
    }

    private struct Norm {
        let scale: [Float]
        let shift: [Float]

        init(_ reader: inout ModelReader) {
            scale = reader.list(size)
            shift = reader.list(size)
        }

        func apply(to state: inout Matrix) {
            state.updateRows { row in
                let count = Float(row.count)
                let mean = row.reduce(0, +) / count
                let spread = (row.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / count + 1e-12).squareRoot()
                for index in row.indices { row[index] = (row[index] - mean) / spread * scale[index] + shift[index] }
            }
        }
    }

    private struct Layer {
        let query, key, value, together: Dense
        let attentionNorm: Norm
        let widen, narrow: Dense
        let outputNorm: Norm

        init(_ reader: inout ModelReader) {
            query = Dense(&reader, from: size, to: size)
            key = Dense(&reader, from: size, to: size)
            value = Dense(&reader, from: size, to: size)
            together = Dense(&reader, from: size, to: size)
            attentionNorm = Norm(&reader)
            widen = Dense(&reader, from: size, to: innerSize)
            narrow = Dense(&reader, from: innerSize, to: size)
            outputNorm = Norm(&reader)
        }

        func read(_ state: Matrix) -> Matrix {
            var attended = state + together.apply(to: attention(on: state))
            attentionNorm.apply(to: &attended)
            var inner = widen.apply(to: attended)
            inner.updateRows { row in
                for index in row.indices { row[index] *= 0.5 * (1 + erff(row[index] / Float(2).squareRoot())) }
            }
            var output = attended + narrow.apply(to: inner)
            outputNorm.apply(to: &output)
            return output
        }

        /// Each head lets every piece look at all others, and collects what it finds relevant.
        private func attention(on state: Matrix) -> Matrix {
            let questions = query.apply(to: state), labels = key.apply(to: state), contents = value.apply(to: state)
            let width = size / headCount
            var result = Matrix(rows: state.rows, columns: size, numbers: [Float](repeating: 0, count: state.numbers.count))
            for head in 0..<headCount {
                let columns = (head * width)..<((head + 1) * width)
                var relevance = questions.slice(columns) * labels.slice(columns).turned
                relevance.updateRows { row in
                    let scale = Float(width).squareRoot(), top = row.max() ?? 0
                    for index in row.indices { row[index] = expf((row[index] - top) / scale) }
                    let sum = row.reduce(0, +)
                    for index in row.indices { row[index] /= sum }
                }
                let found = relevance * contents.slice(columns)
                for row in 0..<state.rows {
                    for column in 0..<width { result.numbers[row * size + columns.lowerBound + column] = found.numbers[row * width + column] }
                }
            }
            return result
        }
    }
}

/// A matrix with 8 bits per number and one scale per row. The vocabulary stays like this, because a text needs only a few rows.
private struct PackedMatrix {
    let data: Data
    let position: Int
    let rows: Int
    let columns: Int

    func row(_ row: Int) -> [Float] {
        data.withUnsafeBytes { bytes in
            let scale = bytes.loadUnaligned(fromByteOffset: position + row * 4, as: Float.self)
            let start = position + rows * 4 + row * columns
            return bytes[start..<(start + columns)].map { Float(Int8(bitPattern: $0)) * scale }
        }
    }

    var unpacked: Matrix { Matrix(rows: rows, columns: columns, numbers: (0..<rows).flatMap(row)) }
}

/// Reads the parts of the model file in order. See Tools/make_meaning_model.py for the layout.
private struct ModelReader {
    private static let mark = Data("BLOBMEAN".utf8)

    let data: Data
    let vocabulary: String
    private(set) var position: Int

    init?(_ data: Data) {
        let start = Self.mark.count + 4
        guard data.count > start, data.prefix(Self.mark.count) == Self.mark else { return nil }
        let length = Int(data.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: Self.mark.count, as: UInt32.self) })
        guard data.count > start + length else { return nil }
        self.data = data
        vocabulary = String(decoding: data[start..<(start + length)], as: UTF8.self)
        position = (start + length + 3) / 4 * 4
    }

    mutating func packedMatrix(rows: Int, columns: Int) -> PackedMatrix {
        defer { position += rows * 4 + rows * columns }
        return PackedMatrix(data: data, position: position, rows: rows, columns: columns)
    }

    mutating func list(_ count: Int) -> [Float] {
        defer { position += count * 4 }
        return data.withUnsafeBytes { bytes in
            (0..<count).map { bytes.loadUnaligned(fromByteOffset: position + $0 * 4, as: Float.self) }
        }
    }
}
