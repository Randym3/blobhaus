import Foundation

/// All the light there is, without anything that has to be counted. It is asked about for every bit of the picture.
private struct Lights {
    let moonlight: Float, dusk: Float
    let haze: Glow
    let hazeStart: Float, hazeLength: Float
    let lamps: UnsafeBufferPointer<Diorama.Lamp>

    init(_ diorama: Diorama, _ lamps: UnsafeBufferPointer<Diorama.Lamp>) {
        moonlight = diorama.moonlight
        dusk = diorama.dusk
        haze = diorama.haze
        hazeStart = diorama.hazeStart
        hazeLength = diorama.hazeLength
        self.lamps = lamps
    }
}

/// Looks at a diorama and finds out how much light comes from every direction. It takes six looks for every character.
final class Exposure {
    /// Looks for every character, side by side and one above the other.
    static let across = 2, down = 3

    let columns: Int, rows: Int
    private let width: Int, height: Int, count: Int
    /// The direction that each surface faces, and how far away it is.
    private let surfaces: UnsafeMutablePointer<SIMD4<Float>>
    /// Which solid it is. `ground` and `sky` are what is left.
    private let owners: UnsafeMutablePointer<Int32>
    let light: UnsafeMutablePointer<Glow>
    private static let sky: Int32 = -1, ground: Int32 = -2, water: Int32 = -3

    init(columns: Int, rows: Int) {
        (self.columns, self.rows) = (columns, rows)
        width = columns * Self.across
        height = rows * Self.down
        count = width * height
        surfaces = .allocate(capacity: count)
        owners = .allocate(capacity: count)
        light = .allocate(capacity: count)
        surfaces.initialize(repeating: SIMD4(0, 0, 0, .greatestFiniteMagnitude), count: count)
        owners.initialize(repeating: Self.sky, count: count)
        light.initialize(repeating: .zero, count: count)
    }

    deinit {
        surfaces.deallocate()
        owners.deallocate()
        light.deallocate()
    }

    /// For things that never move: a picture that others can be put on top of.
    func copy() -> Exposure {
        let other = Exposure(columns: columns, rows: rows)
        other.surfaces.update(from: surfaces, count: count)
        other.owners.update(from: owners, count: count)
        other.light.update(from: light, count: count)
        return other
    }

    func owner(column: Int, row: Int) -> Int { Int(owners[row * width + column]) }
    func isGround(_ index: Int) -> Bool { owners[index] == Self.ground }
    func isSky(_ index: Int) -> Bool { owners[index] == Self.sky }
    func distance(column: Int, row: Int) -> Float { surfaces[row * width + column].w }

    // MARK: Taking the picture

    /// `isAddition` puts the solids into a picture that is there already.
    func take(_ diorama: Diorama, isAddition: Bool = false) {
        let first = isAddition ? 100_000 : 0
        for (index, solid) in diorama.solids.enumerated() { draw(solid, number: Int32(first + index), eye: diorama.eye, on: surfaces, owners) }
        diorama.lamps.withUnsafeBufferPointer { lamps in
            let lighting = Lights(diorama, lamps)
            if !isAddition { paintDistance(diorama, lighting) }
            darken(diorama.shades, diorama)
            paintSolids(diorama, lighting, first: Int32(first))
        }
    }

    // MARK: Solids

    /// Finds out where a solid is the first thing you see.
    private func draw(_ solid: Solid, number: Int32, eye: Eye, on surfaces: UnsafeMutablePointer<SIMD4<Float>>, _ owners: UnsafeMutablePointer<Int32>) {
        let way = solid.middle - eye.place, distance = way.dot(eye.ahead)
        let ahead = Self.reach(of: solid, along: eye.ahead)
        guard distance + ahead > 3 else { return }
        let nearest = max(2, distance - ahead)
        let halfAcross = eye.spread, halfUp = eye.spread * Float(Eye.rows * 2 / Eye.columns)
        let x = way.x, y = way.dot(eye.above), reachX = Self.reach(of: solid, along: Vector(1, 0, 0)), reachY = Self.reach(of: solid, along: eye.above)
        func edge(_ value: Float, _ half: Float) -> Float { max(-9, min(9, max(value / nearest, value / max(2, distance)) / half)) }
        func lowEdge(_ value: Float, _ half: Float) -> Float { max(-9, min(9, min(value / nearest, value / max(2, distance)) / half)) }
        let left = max(0, Int((lowEdge(x - reachX, halfAcross) + 1) / 2 * Float(width))), right = min(width - 1, Int((edge(x + reachX, halfAcross) + 1) / 2 * Float(width)) + 1)
        let top = max(0, Int((1 - edge(y + reachY, halfUp)) / 2 * Float(height))), bottom = min(height - 1, Int((1 - lowEdge(y - reachY, halfUp)) / 2 * Float(height)) + 1)
        guard left <= right, top <= bottom else { return }

        // Everything is measured in the solid's own space, where a ball has a radius of 1.
        let a = solid.right / solid.right.dot(solid.right), b = solid.up / solid.up.dot(solid.up), c = solid.front / solid.front.dot(solid.front)
        func inside(_ vector: Vector) -> Vector { Vector(a.dot(vector), b.dot(vector), c.dot(vector)) }
        let start = inside(-way), stepAcross = inside(Vector(eye.spread, 0, 0)) * (2 / Float(width)), isFaint = solid.material.isFaint, isBubble = solid.material.isBubble
        let shape = solid.shape
        for row in top...bottom {
            let upward = 1 - (Float(row) + 0.5) / Float(height) * 2
            var ray = inside(eye.ray(across: (Float(left) + 0.5) / Float(width) * 2 - 1, upward: upward)) - stepAcross
            var index = row * width + left - 1
            for column in left...right {
                ray += stepAcross
                index += 1
                // Every other character, so what is left still has clean shapes.
                if isFaint, (row / Self.down &+ column / Self.across) & 1 == 0 { continue }
                var hit: SIMD4<Float>
                switch shape {
                case .ball:
                    let square = ray.dot(ray), half = start.dot(ray), inner = half * half - square * (start.dot(start) - 1)
                    guard inner > 0 else { continue }
                    let distance = (-half - inner.squareRoot()) / square
                    hit = SIMD4(start + ray * distance, distance)
                    // Straight on, a bubble is clear.
                    if isBubble, inner / square > 0.3 { continue }
                case .block:
                    guard let found = Self.hitBlock(start, ray) else { continue }
                    hit = found
                case .cone(let narrow):
                    guard let found = Self.hitCone(start, ray, top: narrow) else { continue }
                    hit = found
                }
                guard hit.w > 1, hit.w < surfaces[index].w else { continue }
                let facing = a * hit.x + b * hit.y + c * hit.z
                surfaces[index] = SIMD4(facing.normalized, hit.w)
                owners[index] = number
            }
        }
    }

    /// How far a solid sticks out in some direction.
    private static func reach(of solid: Solid, along way: Vector) -> Float {
        let right = abs(solid.right.dot(way)), up = abs(solid.up.dot(way)), front = abs(solid.front.dot(way))
        switch solid.shape {
        case .ball: return (right * right + up * up + front * front).squareRoot()
        case .block: return right + up + front
        case .cone(let top): return (right * right + front * front).squareRoot() * max(1, top) + up
        }
    }

    @inline(__always)
    private static func hitBlock(_ start: Vector, _ ray: Vector) -> SIMD4<Float>? {
        let turned = 1 / ray, one = (Vector(repeating: -1) - start) * turned, other = (Vector(repeating: 1) - start) * turned
        let near = pointwiseMin(one, other), far = pointwiseMax(one, other)
        let enter = max(near.x, max(near.y, near.z)), leave = min(far.x, min(far.y, far.z))
        guard enter < leave, enter > 0 else { return nil }
        if enter == near.x { return SIMD4(ray.x > 0 ? -1 : 1, 0, 0, enter) }
        if enter == near.y { return SIMD4(0, ray.y > 0 ? -1 : 1, 0, enter) }
        return SIMD4(0, 0, ray.z > 0 ? -1 : 1, enter)
    }

    /// The radius is 1 at the foot and `top` at the top.
    @inline(__always)
    private static func hitCone(_ start: Vector, _ ray: Vector, top: Float) -> SIMD4<Float>? {
        let slope = (top - 1) / 2, middle = (top + 1) / 2
        let radius = middle + slope * start.y, change = slope * ray.y
        let square = ray.x * ray.x + ray.z * ray.z - change * change
        let half = start.x * ray.x + start.z * ray.z - radius * change
        let rest = start.x * start.x + start.z * start.z - radius * radius
        var best: SIMD4<Float>?
        let inner = half * half - square * rest
        if inner > 0, abs(square) > 1e-9 {
            let root = inner.squareRoot()
            let one = (-half - root) / square, other = (-half + root) / square, distance = min(one, other), late = max(one, other)
            for option in [distance, late] where best == nil && option > 0 {
                let up = start.y + ray.y * option
                guard abs(up) <= 1, middle + slope * up >= 0 else { continue }
                let x = start.x + ray.x * option, z = start.z + ray.z * option
                best = SIMD4(x, -slope * (middle + slope * up), z, option)
            }
        }
        // The lid and the floor.
        for (level, size) in [(Float(1), top), (-1, Float(1))] {
            let distance = (level - start.y) / ray.y
            guard distance > 0, distance < best?.w ?? .greatestFiniteMagnitude else { continue }
            let x = start.x + ray.x * distance, z = start.z + ray.z * distance
            if x * x + z * z <= size * size { best = SIMD4(0, level, 0, distance) }
        }
        return best
    }

    private func paintSolids(_ diorama: Diorama, _ lighting: Lights, first: Int32) {
        let eye = diorama.eye, solids = diorama.solids
        guard !solids.isEmpty else { return }
        let materials = solids.map(\.material)
        materials.withUnsafeBufferPointer { paint($0, eye, lighting, first: first) }
    }

    private func paint(_ materials: UnsafeBufferPointer<Material>, _ eye: Eye, _ lighting: Lights, first: Int32) {
        for row in 0..<height {
            let upward = 1 - (Float(row) + 0.5) / Float(height) * 2
            for column in 0..<width {
                let index = row * width + column, owner = owners[index] - first
                guard owner >= 0, Int(owner) < materials.count else { continue }
                let ray = eye.ray(across: (Float(column) + 0.5) / Float(width) * 2 - 1, upward: upward), surface = surfaces[index]
                light[index] = Self.light(on: materials[Int(owner)], facing: Vector(surface.x, surface.y, surface.z), at: eye.place + ray * surface.w, ray: ray, distance: surface.w, lighting)
            }
        }
    }

    /// The moon, the lamps, and the edge that makes everything stand out from the dark.
    @inline(__always)
    private static func light(on material: Material, facing: Vector, at spot: Vector, ray: Vector, distance: Float, _ diorama: Lights) -> Glow {
        if material.isBubble { return material.color * material.shining }
        let toEye = -ray.normalized, moon = Diorama.moon
        let straight = max(0, facing.dot(moon)), turned = 1 - max(0, facing.dot(toEye))
        var sum = Glow(repeating: diorama.dusk * (0.65 + 0.35 * facing.y) + diorama.moonlight * straight)
        for lamp in diorama.lamps {
            let way = lamp.place - spot, square = way.dot(way), fall = lamp.strength / (1 + square / (lamp.reach * lamp.reach))
            if fall > 0.02 { sum += lamp.color * (fall * max(0, 0.25 + 0.75 * facing.dot(way) / square.squareRoot())) }
        }
        if material.isRough { sum *= 0.55 + 0.9 * Noise.smooth(spot.x * 0.9 + spot.z * 0.4, spot.y * 0.9 - spot.z * 0.3) }
        var light = material.color * sum * material.brightness + material.color * material.shining
        light += material.edge * (turned * turned * turned * 1.25)
        if material.polish > 0 {
            let half = (moon + toEye).normalized, shine = max(0, facing.dot(half))
            let fourth = shine * shine * shine * shine
            light += Glow(repeating: material.polish * fourth * fourth * fourth * fourth)
        }
        let haze = min(0.9, max(0, distance - diorama.hazeStart) / diorama.hazeLength)
        return light * (1 - haze) + diorama.haze * haze
    }

    // MARK: Ground, water, and sky

    private func paintDistance(_ diorama: Diorama, _ lighting: Lights) {
        let eye = diorama.eye, sky = diorama.sky, beacon = Float(diorama.beacon), shift = Float(diorama.skyShift)
        var waterTop = height, waterBottom = -1
        let map = diorama.ground?.map
        let ground = diorama.ground ?? Ground(kind: .soil, near: .zero, far: .zero, backEdge: .infinity)
        for row in 0..<height {
            let upward = 1 - (Float(row) + 0.5) / Float(height) * 2
            // Without a turn to the side, a whole row is equally high and equally far away.
            let straight = eye.ray(across: 0, upward: upward), away = -straight.z
            let distance = straight.y < -0.000_5 ? -eye.place.y / straight.y : .greatestFiniteMagnitude
            let spot = eye.place + straight * distance, share = min(1, distance / 420)
            let hasGround = distance < 4000 && spot.z > ground.backEdge
            if !hasGround {
                if let sky { paintSky(sky, row: row, slope: straight.y / away, away: away, eye, shift: shift, beacon: beacon) }
                continue
            }
            for column in 0..<width {
                let index = row * width + column
                guard owners[index] < 0 else {
                    // The ground behind a solid still matters for the water around it.
                    continue
                }
                let across = ((Float(column) + 0.5) / Float(width) * 2 - 1) * eye.spread
                let x = eye.place.x + across * distance
                surfaces[index] = SIMD4(0, 1, 0, distance)
                let known = map?.spot(x, spot.z), shore = known?.w ?? ground.shore(x, spot.z)
                if shore < 1 {
                    owners[index] = Self.water
                    waterTop = min(waterTop, row)
                    waterBottom = max(waterBottom, row)
                    // How deep it is, for later.
                    light[index] = Glow(shore, 0, 0)
                } else {
                    owners[index] = Self.ground
                    let color = known.map { Glow($0.x, $0.y, $0.z) } ?? ground.color(x, spot.z, share: share)
                    // Wet sand and a bright line where the water ends.
                    let wet: Float = shore < 1.05 ? 1.9 : (shore < 1.2 ? 0.6 : 1)
                    light[index] = lit(color * wet, at: Vector(x, 0, spot.z), distance: distance, lighting)
                }
            }
        }
        if waterBottom >= waterTop { paintWater(diorama, lighting, rows: waterTop...waterBottom) }
    }

    private func paintSky(_ sky: Sky, row: Int, slope: Float, away: Float, _ eye: Eye, shift: Float, beacon: Float) {
        let step = 2 / Float(width) * eye.spread / away
        var across = (1 / Float(width) - 1) * eye.spread / away + shift - step
        for index in row * width..<(row + 1) * width {
            across += step
            if owners[index] < 0 { light[index] = sky.light(across: across, up: slope, beacon: beacon) }
        }
    }

    @inline(__always)
    private func lit(_ color: Glow, at spot: Vector, distance: Float, _ diorama: Lights) -> Glow {
        var sum = Glow(repeating: diorama.dusk + diorama.moonlight * Diorama.moon.y)
        for lamp in diorama.lamps {
            let way = lamp.place - spot, square = way.dot(way), fall = lamp.strength / (1 + square / (lamp.reach * lamp.reach))
            if fall > 0.02 { sum += lamp.color * (fall * (0.35 + 0.65 * max(0, way.y) / square.squareRoot())) }
        }
        let haze = min(0.9, max(0, distance - diorama.hazeStart) / diorama.hazeLength)
        return color * sum * (1 - haze) + diorama.haze * haze
    }

    /// Water shows the world upside down: whatever stands near it, the mountain, and its light.
    private func paintWater(_ diorama: Diorama, _ lighting: Lights, rows: ClosedRange<Int>) {
        guard let ground = diorama.ground else { return }
        let eye = diorama.eye, clock = Float(diorama.clock.truncatingRemainder(dividingBy: 6000)), beacon = Float(diorama.beacon), shift = Float(diorama.skyShift)
        let below = UnsafeMutablePointer<SIMD4<Float>>.allocate(capacity: count), who = UnsafeMutablePointer<Int32>.allocate(capacity: count)
        below.initialize(repeating: SIMD4(0, 0, 0, .greatestFiniteMagnitude), count: count)
        who.initialize(repeating: Self.water, count: count)
        defer {
            below.deallocate()
            who.deallocate()
        }
        let mirrored = diorama.solids.map(\.mirrored), materials = ContiguousArray(mirrored.map(\.material))
        for (index, solid) in mirrored.enumerated() where solid.middle.y < 1 { draw(solid, number: Int32(index), eye: eye, on: below, who) }
        for row in rows {
            let upward = 1 - (Float(row) + 0.5) / Float(height) * 2, straight = eye.ray(across: 0, upward: upward), away = -straight.z
            guard straight.y < -0.000_5 else { continue }
            let distance = -eye.place.y / straight.y, z = eye.place.z + straight.z * distance
            for column in 0..<width {
                let index = row * width + column
                guard owners[index] == Self.water else { continue }
                let across = ((Float(column) + 0.5) / Float(width) * 2 - 1) * eye.spread, x = eye.place.x + across * distance, shore = light[index].x
                // Two sets of waves that cross each other.
                let bend = Noise.wave(x * 0.11 + clock * 0.6), first = Noise.wave(z * 0.55 + x * 0.09 + clock * 1.5)
                let wave = first + 0.7 * Noise.wave(z * 0.92 - x * 0.16 - clock * 1.15 + bend)
                let calm = min(1, 60 / distance), push = Int(wave * 1.35 * calm * Float(width) / 400)
                let sideways = min(width - 1, max(0, column + push)), upper = min(height - 1, max(0, row + Int(wave * 0.9 * calm))) * width + sideways
                var color: Glow
                let number = who[upper]
                if number >= 0, Int(number) < diorama.solids.count {
                    let surface = below[upper], ray = eye.ray(across: across / eye.spread, upward: upward), spot = eye.place + ray * surface.w
                    // Lit like the real one, which stands the right way up.
                    color = Self.light(on: materials[Int(number)], facing: Vector(surface.x, -surface.y, surface.z), at: Vector(spot.x, -spot.y, spot.z), ray: Vector(ray.x, -ray.y, ray.z), distance: surface.w, lighting) * 0.62
                } else if let sky = diorama.sky {
                    // Steeper water shows higher sky, and close to you most of the light sinks in.
                    let up = min(0.6, max(0.004, (-straight.y / away) * 0.9 + wave * 0.018)), grazing = 0.35 + 0.65 * min(1, distance / 170)
                    color = sky.light(across: across / away + shift + wave * 0.006, up: up, beacon: beacon * 0.85) * grazing
                } else {
                    color = .zero
                }
                let crest = max(0, wave - 1.05) * 0.45 * calm
                color += ground.waterColor * (0.55 + 0.45 * shore) + Glow(0.55, 0.62, 0.72) * crest
                if shore > 0.93 { color += Glow(0.4, 0.44, 0.5) * (0.6 + 0.4 * sin(clock * 1.3 + x * 0.3)) }
                if ground.heat > 0 {
                    let crust = Noise.rough(x * 0.11 + clock * 0.05, z * 0.16 - clock * 0.03, layers: 2)
                    color = color * 0.25 + Glow(1.1, 0.42, 0.12) * (ground.heat * max(0.06, 1.5 - crust * 2.3))
                }
                for lamp in lighting.lamps {
                    let way = Vector(lamp.place.x - x, 0, lamp.place.z - z), square = way.dot(way), glitter = lamp.strength / (1 + square / (lamp.reach * lamp.reach) * 2)
                    if glitter > 0.03 { color += lamp.color * (glitter * (0.18 + max(0, wave) * 0.3)) }
                }
                light[index] = color
            }
        }
    }

    private func darken(_ shades: [Diorama.Shade], _ diorama: Diorama) {
        let eye = diorama.eye
        for shade in shades {
            let corners = [(-1, -1), (1, -1), (-1, 1), (1, 1)].compactMap { eye.onScreen(shade.middle + Vector(Float($0.0) * shade.halfWidth, 0, Float($0.1) * shade.halfDepth))?.place }
            guard corners.count == 4 else { continue }
            let left = max(0, Int(corners.map(\.x).min()! / Eye.columns * Double(width))), right = min(width - 1, Int(corners.map(\.x).max()! / Eye.columns * Double(width)) + 1)
            let top = max(0, Int(corners.map(\.y).min()! / Eye.rows * Double(height))), bottom = min(height - 1, Int(corners.map(\.y).max()! / Eye.rows * Double(height)) + 1)
            guard left <= right, top <= bottom else { continue }
            for row in top...bottom {
                let straight = eye.ray(across: 0, upward: 1 - (Float(row) + 0.5) / Float(height) * 2)
                guard straight.y < -0.000_5 else { continue }
                let distance = -eye.place.y / straight.y, near = (eye.place.z + straight.z * distance - shade.middle.z) / shade.halfDepth
                for column in left...right {
                    let index = row * width + column, owner = owners[index]
                    guard owner == Self.ground || owner == Self.water else { continue }
                    let across = (eye.place.x + ((Float(column) + 0.5) / Float(width) * 2 - 1) * eye.spread * distance - shade.middle.x) / shade.halfWidth
                    let square = across * across + near * near
                    if square < 1 { light[index] *= 1 - shade.strength * min(1, (1 - square) * 1.7) * (owner == Self.water ? 0.4 : 1) }
                }
            }
        }
    }
}
