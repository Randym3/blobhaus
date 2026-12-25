import Foundation

/// Turns outlines into characters with the same shape. Only things that shine are filled.
struct Typesetter {
    let exposure: Exposure
    let diorama: Diorama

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
            putSpecks(on: &cells)
            putShades(on: &cells)
            putStars(on: &cells)
            for writing in diorama.writings { put(writing, on: &cells) }
        }
        return Sheet(columns: columns, rows: rows, cells: cells)
    }

    @inline(__always)
    private func character(_ column: Int, _ row: Int, _ closest: UnsafeBufferPointer<UInt8>, _ ramp: UnsafeBufferPointer<UInt8>) -> UInt32 {
        let width = exposure.columns * Exposure.across, first = row * Exposure.down * width + column * Exposure.across, light = exposure.light, marks = exposure.marks
        @inline(__always)
        func look(_ index: Int) -> Glow { marks[index] == .nothing ? .zero : light[index] }
        let looks = (look(first), look(first + 1), look(first + width), look(first + width + 1), look(first + 2 * width), look(first + 2 * width + 1))
        // How bright each of the six is.
        let one = max(looks.0.x, looks.0.y, looks.0.z), two = max(looks.1.x, looks.1.y, looks.1.z), three = max(looks.2.x, looks.2.y, looks.2.z)
        let four = max(looks.3.x, looks.3.y, looks.3.z), five = max(looks.4.x, looks.4.y, looks.4.z), six = max(looks.5.x, looks.5.y, looks.5.z)
        let most = max(one, two, three, four, five, six)
        guard most > 0.036 else { return 0 }
        let least = min(one, two, three, four, five, six), sum = one + two + three + four + five + six
        let code: UInt8
        if most - least < 0.09 + 0.22 * most {
            let share = min(1, sum / 6)
            let level = min(ramp.count - 1, Int(share.squareRoot() * Float(ramp.count) * 0.98))
            code = ramp[level]
        } else {
            // The brightest part counts as full, and dark parts drop out, so edges stay sharp.
            let full = min(1, most.squareRoot() * 1.15) * 3 / (most * most)
            func step(_ value: Float) -> Int { min(3, Int(value * value * full + 0.45)) }
            code = closest[step(one) | step(two) << 2 | step(three) << 4 | step(four) << 6 | step(five) << 8 | step(six) << 10]
        }
        guard code != 32 else { return 0 }
        let color = (looks.0 + looks.1 + looks.2 + looks.3 + looks.4 + looks.5) / sum
        return Sheet.cell(code, color * min(1, 0.3 + 1.05 * most.squareRoot()))
    }

    // MARK: The ground

    /// Blades of grass and pebbles, few and far between. They show how the ground lies and that you move.
    private func putSpecks(on cells: inout UnsafeMutableBufferPointer<UInt32>) {
        guard let ground = diorama.ground, ground.kind != .planks, !ground.isSea else { return }
        let eye = diorama.eye.place, size: Float = 9, codes: [UInt8] = Array((ground.kind == .soil ? "\"',v.\"" : ".,-'_.").utf8)
        diorama.lamps.withUnsafeBufferPointer { lamps in
            let lights = Lights(diorama, lamps)
            for away in 1..<30 {
                let row = ((eye.z / size).rounded(.down) - Float(away)), reach = Float(away) * size * diorama.eye.spread + size
                for column in Int((eye.x - reach) / size)...Int((eye.x + reach) / size) {
                    let chance = Noise.spot(column, Int(row))
                    guard chance < 0.5 else { continue }
                    let spot = Vector((Float(column) + chance * 2) * size, 0, (row + Noise.spot(column + 99, Int(row))) * size)
                    guard spot.z > ground.backEdge, let (place, distance) = cell(of: spot), isGround(place) else { continue }
                    let color = ground.near / max(0.05, ground.near.max()) * 0.42
                    cells[place.row * exposure.columns + place.column] = Sheet.cell(codes[Int(chance * 2 * Float(codes.count))], lights.onGround(color, at: spot, distance: Float(distance)))
                }
            }
        }
    }

    /// A few dots under whatever stands there, so it has weight.
    private func putShades(on cells: inout UnsafeMutableBufferPointer<UInt32>) {
        for shade in diorama.shades {
            for step in 0..<9 {
                let across = Float(step - 4) / 4.5
                for near in [Float(0.5), 0.85] {
                    let spot = shade.middle + Vector(across * shade.halfWidth, 0, (1 - across * across).squareRoot() * near * shade.halfDepth)
                    guard let (place, _) = cell(of: spot), isGround(place) else { continue }
                    cells[place.row * exposure.columns + place.column] = Sheet.cell(46, Glow(0.34, 0.36, 0.44) * shade.strength)
                }
            }
        }
    }

    private func isGround(_ place: (column: Int, row: Int)) -> Bool {
        let first = place.row * Exposure.down * exposure.width + place.column * Exposure.across
        return exposure.owners[first] == Exposure.ground && exposure.owners[first + 2 * exposure.width + 1] == Exposure.ground
    }

    // MARK: Stars and writing

    private func putStars(on cells: inout UnsafeMutableBufferPointer<UInt32>) {
        guard let sky = diorama.sky else { return }
        for star in sky.stars {
            let way = Vector(star.across - Float(diorama.skyShift), star.up, -1)
            guard let (column, row) = cell(of: diorama.eye.place + way * 1000)?.place, cells[row * exposure.columns + column] == 0, exposure.isOpenSky(column: column, row: row) else { continue }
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
