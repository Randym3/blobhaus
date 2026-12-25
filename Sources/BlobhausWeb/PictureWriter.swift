import BlobhausCore

/// Turns a picture into a row of numbers that Web/painter.js reads in the same order:
/// how many columns, rows, and letters there are, then a number for each character of the page, and then six for each letter on top.
struct PictureWriter {
    var numbers: ContiguousArray<UInt32> = []

    mutating func write(_ frame: PictureFrame) {
        numbers.removeAll(keepingCapacity: true)
        numbers.append(contentsOf: [UInt32(frame.sheet.columns), UInt32(frame.sheet.rows), UInt32(frame.letters.count)])
        numbers.append(contentsOf: frame.sheet.cells)
        for letter in frame.letters {
            numbers.append(UInt32(letter.code))
            for value in [letter.x, letter.y, letter.size, letter.opacity] { numbers.append(Float(value).bitPattern) }
            numbers.append(UInt32(letter.color.red) << 16 | UInt32(letter.color.green) << 8 | UInt32(letter.color.blue))
        }
    }
}
