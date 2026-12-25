import Foundation

/// One moment on screen: a page of characters that shows the world, and letters of any size on top of it. Nothing else is ever drawn.
public struct PictureFrame: Sendable {
    /// Measured in cells: `x` in columns, `y` in rows, and a row is twice as tall as a column is wide.
    public struct Letter: Sendable {
        /// An ASCII code.
        public let code: UInt8
        /// The middle of the letter.
        public let x: Double
        public let y: Double
        /// 1 fills a cell.
        public let size: Double
        public let color: Ink
        /// From 0, invisible, to 1, solid.
        public let opacity: Double
    }

    public static let columns = Eye.columns, rows = Eye.rows

    public let sheet: Sheet
    public let letters: [Letter]
    public let background: Ink

    /// Everything that is written on top, without spaces.
    var words: String { String(decoding: letters.map(\.code), as: UTF8.self) }
}

/// Writes on top of the world.
struct Pen {
    static let space = UInt8(ascii: " ")

    var sheet: Sheet
    let tone: Tone
    private(set) var letters: [PictureFrame.Letter] = []

    init(on sheet: Sheet = Sheet(), tone: Tone = .night) {
        self.sheet = sheet
        self.tone = tone
    }

    var frame: PictureFrame { PictureFrame(sheet: sheet, letters: letters, background: tone.background) }

    mutating func put(_ code: UInt8, x: Double, y: Double, size: Double = 1, _ color: Ink, opacity: Double = 1) {
        guard code != Self.space, opacity > 0.01, x > -4, x < Eye.columns + 4 else { return }
        letters.append(.init(code: code, x: x, y: y, size: size, color: color, opacity: min(1, opacity)))
    }

    /// Starts at `left`.
    mutating func write(_ text: String, left: Double, y: Double, size: Double = 1, _ color: Ink, opacity: Double = 1) {
        for (index, code) in text.utf8.enumerated() { put(code, x: left + (Double(index) + 0.5) * size, y: y, size: size, color, opacity: opacity) }
    }

    /// Around `x`.
    mutating func write(_ text: String, x: Double, y: Double, size: Double = 1, _ color: Ink, opacity: Double = 1) {
        write(text, left: x - Double(text.utf8.count) * size / 2, y: y, size: size, color, opacity: opacity)
    }

    /// Dims what is behind, so it can be read on top of anything.
    mutating func writeClearly(_ text: String, x: Double, y: Double, size: Double = 1, _ color: Ink, opacity: Double = 1) {
        let half = Double(text.utf8.count) * size / 2 + 0.6
        sheet.dim(left: x - half, top: y - 0.62 * size, right: x + half, bottom: y + 0.62 * size, to: 1 - 0.88 * opacity)
        write(text, x: x, y: y, size: size, color, opacity: opacity)
    }

    mutating func writeClearly(_ text: String, left: Double, y: Double, size: Double = 1, _ color: Ink, opacity: Double = 1) {
        writeClearly(text, x: left + Double(text.utf8.count) * size / 2, y: y, size: size, color, opacity: opacity)
    }

    /// Everything in there gets darker. 0 is black.
    mutating func shade(left: Double, top: Double, right: Double, bottom: Double, to share: Double = 0.12) {
        sheet.dim(left: left, top: top, right: right, bottom: bottom, to: share)
    }

    /// Letters that are covered by something later.
    mutating func erase(left: Double, top: Double, right: Double, bottom: Double) {
        letters.removeAll { $0.x >= left && $0.x < right && $0.y >= top && $0.y < bottom }
    }

    mutating func eraseAll() { letters = [] }

    /// A frame of plus signs and dashes around a dark part of the page.
    mutating func box(left: Double, top: Double, right: Double, bottom: Double, _ color: Ink? = nil, share: Double = 0.1) {
        let color = color ?? tone.panelEdge
        erase(left: left, top: top, right: right, bottom: bottom)
        shade(left: left, top: top, right: right, bottom: bottom, to: share)
        for x in stride(from: left + 1, through: right - 1, by: 1) {
            put(UInt8(ascii: "-"), x: x, y: top, color)
            put(UInt8(ascii: "-"), x: x, y: bottom, color)
        }
        for y in stride(from: top + 1, to: bottom - 0.4, by: 1) {
            put(UInt8(ascii: "|"), x: left, y: y, color)
            put(UInt8(ascii: "|"), x: right, y: y, color)
        }
        for (x, y) in [(left, top), (right, top), (left, bottom), (right, bottom)] { put(UInt8(ascii: "+"), x: x, y: y, size: 1.2, color) }
    }

    /// Several rows of characters that make one picture. Spaces let the world through.
    mutating func draw(_ rows: [String], x: Double, y: Double, size: Double = 1, _ color: Ink, opacity: Double = 1) {
        let width = Double(rows.map(\.utf8.count).max() ?? 0)
        for (index, row) in rows.enumerated() {
            write(row, left: x - width * size / 2, y: y + (Double(index) - Double(rows.count - 1) / 2) * size, size: size, color, opacity: opacity)
        }
    }
}
