import Foundation

/// Turns light into characters. Edges get a character with the same shape, and surfaces get one with as much ink as there is light.
struct Typesetter {
    let exposure: Exposure
    let diorama: Diorama
    /// Ground that shouldn't look woven.
    private let isSoil: Bool

    init(exposure: Exposure, diorama: Diorama) {
        self.exposure = exposure
        self.diorama = diorama
        isSoil = diorama.ground?.kind == .soil
    }

    func set() -> Sheet {
        let columns = exposure.columns, rows = exposure.rows
        var cells = [UInt32](repeating: 0, count: columns * rows)
        cells.withUnsafeMutableBufferPointer { cells in
            LetterShapes.closest.withUnsafeBufferPointer { closest in
                LetterShapes.ramp.withUnsafeBufferPointer { ramp in
                    for row in 0..<rows {
                        for column in 0..<columns { cells[row * columns + column] = character(column, row, closest, ramp) }
                    }
                }
            }
            putWords(on: &cells)
            putStars(on: &cells)
            for writing in diorama.writings { put(writing, on: &cells) }
        }
        return Sheet(columns: columns, rows: rows, cells: cells)
    }

    @inline(__always)
    private func character(_ column: Int, _ row: Int, _ closest: UnsafeBufferPointer<UInt8>, _ ramp: UnsafeBufferPointer<UInt8>) -> UInt32 {
        let width = exposure.columns * Exposure.across, first = row * Exposure.down * width + column * Exposure.across, light = exposure.light
        let looks = (light[first], light[first + 1], light[first + width], light[first + width + 1], light[first + 2 * width], light[first + 2 * width + 1])
        // How bright each of the six is.
        let one = max(looks.0.x, looks.0.y, looks.0.z), two = max(looks.1.x, looks.1.y, looks.1.z), three = max(looks.2.x, looks.2.y, looks.2.z)
        let four = max(looks.3.x, looks.3.y, looks.3.z), five = max(looks.4.x, looks.4.y, looks.4.z), six = max(looks.5.x, looks.5.y, looks.5.z)
        let most = max(one, two, three, four, five, six)
        guard most > (exposure.isSky(first) ? 0.055 : 0.036) else { return 0 }
        let least = min(one, two, three, four, five, six), sum = one + two + three + four + five + six
        let code: UInt8
        if most - least < 0.09 + 0.22 * most {
            let share = min(1, sum / 6)
            let level = min(ramp.count - 1, Int(share.squareRoot() * Float(ramp.count) * 0.98))
            code = isSoil && exposure.isGround(first) ? LetterShapes.soil[((row &* 7919) ^ (column &* 104_729) &+ row &* column &* 31) >> 4 % 3][level] : ramp[level]
        } else {
            // The brightest part counts as full, and dark parts drop out, so edges stay sharp.
            let full = min(1, most.squareRoot() * 1.15) * 3 / (most * most)
            func step(_ value: Float) -> Int { min(3, Int(value * value * full + 0.45)) }
            code = closest[step(one) | step(two) << 2 | step(three) << 4 | step(four) << 6 | step(five) << 8 | step(six) << 10]
        }
        guard code != 32 else { return 0 }
        let color = (looks.0 + looks.1 + looks.2 + looks.3 + looks.4 + looks.5) / sum
        return Sheet.cell(code, color * min(1, 0.16 + 0.95 * most.squareRoot()))
    }

    // MARK: Words on bodies

    private func putWords(on cells: inout UnsafeMutableBufferPointer<UInt32>) {
        for (number, solid) in diorama.solids.enumerated() {
            guard let word = solid.material.word, let middle = diorama.eye.onScreen(solid.middle) else { continue }
            let letters = Word.letters[word.rawValue], reach = Double((solid.right.length + solid.up.length) / 2) * diorama.eye.scale(at: middle.distance)
            let across = Double(exposure.columns) / Eye.columns, down = Double(exposure.rows) / Eye.rows
            let column = Int(middle.place.x * across), row = Int(middle.place.y * down), wide = Int(reach * across) + 1, high = Int(reach / 2 * down) + 1
            for y in max(0, row - high)...max(0, min(exposure.rows - 1, row + high)) where y < exposure.rows {
                guard column + wide >= 0, column - wide < exposure.columns else { continue }
                for x in max(0, column - wide)...min(exposure.columns - 1, column + wide) where covers(number, x, y) {
                    let index = y * exposure.columns + x, old = cells[index]
                    guard old != 0 else { continue }
                    let place = x - column + (y - row) * 2 + letters.count * 40
                    cells[index] = UInt32(letters[place % letters.count]) << 24 | old & 0xFF_FFFF
                }
            }
        }
    }

    /// Whether a character shows nothing but one solid.
    private func covers(_ number: Int, _ column: Int, _ row: Int) -> Bool {
        for y in 0..<Exposure.down {
            for x in 0..<Exposure.across where exposure.owner(column: column * Exposure.across + x, row: row * Exposure.down + y) != number { return false }
        }
        return true
    }

    // MARK: Stars and writing

    private func putStars(on cells: inout UnsafeMutableBufferPointer<UInt32>) {
        guard let sky = diorama.sky else { return }
        for star in sky.stars {
            let way = Vector(star.across - Float(diorama.skyShift), star.up, -1)
            guard let (column, row) = cell(of: diorama.eye.place + way * 1000)?.place, exposure.owner(column: column * Exposure.across, row: row * Exposure.down) == -1 else { continue }
            let twinkle = 0.42 + 0.3 * sin(Float(diorama.clock) * 1.3 + star.phase)
            cells[row * exposure.columns + column] = Sheet.cell(star.code, Glow(0.86, 0.9, 1) * twinkle)
        }
    }

    private func put(_ writing: Diorama.Writing, on cells: inout UnsafeMutableBufferPointer<UInt32>) {
        guard let (place, distance) = cell(of: writing.place) else { return }
        let left = place.column - writing.letters.count / 2
        for (index, letter) in writing.letters.enumerated() where letter != 32 {
            let column = left + index
            guard column >= 0, column < exposure.columns else { continue }
            guard writing.isOnTop || exposure.distance(column: column * Exposure.across, row: place.row * Exposure.down + 1) > Float(distance) - 1.5 else { continue }
            cells[place.row * exposure.columns + column] = Sheet.cell(letter, writing.color)
        }
    }

    private func cell(of spot: Vector) -> (place: (column: Int, row: Int), distance: Double)? {
        guard let (place, distance) = diorama.eye.onScreen(spot) else { return nil }
        let column = Int((place.x / Eye.columns * Double(exposure.columns)).rounded(.down)), row = Int((place.y / Eye.rows * Double(exposure.rows)).rounded(.down))
        guard column >= 0, column < exposure.columns, row >= 0, row < exposure.rows else { return nil }
        return ((column, row), distance)
    }
}

extension Diorama {
    /// The finished page. `still` is a picture of everything that never moves, if there is one.
    func printed(on still: Exposure? = nil, columns: Int = Sheet.usualColumns, rows: Int = Sheet.usualRows) -> Sheet {
        let exposure = still?.copy() ?? Exposure(columns: columns, rows: rows)
        exposure.take(self, isAddition: still != nil)
        return Typesetter(exposure: exposure, diorama: self).set()
    }
}
