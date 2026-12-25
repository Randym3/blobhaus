import Foundation

/// Everything that is too far away to come closer: stars, mountains, and the light on top of one of them.
/// Painted once. Directions are measured as `across` and `up` for every step away from you.
final class Sky: @unchecked Sendable {
    struct Look: Sendable {
        var top: Glow, low: Glow
        var rock: Glow, snow: Glow, hills: Glow
        /// Where the peak is, and how high.
        var peak: (across: Float, up: Float) = (0.16, 0.16)
        var hasMoon = true
        var seed: Float = 0
        /// In a cave, only a hole in the wall shows the world outside.
        var isCave = false
    }

    private static let columns = 1280, rows = 200
    private static let widest: Float = 1.9, highest: Float = 0.42

    let look: Look
    /// Red, green, blue, and how much of the warm light from the peak falls there.
    private let pixels: UnsafeBufferPointer<SIMD4<Float>>
    /// How far away the land is, always more than anything you can walk to. Lines are drawn where this jumps.
    private let distances: UnsafeBufferPointer<Float>
    let stars: [(across: Float, up: Float, code: UInt8, phase: Float)]

    init(_ look: Look) {
        self.look = look
        var pixels = [SIMD4<Float>](repeating: .zero, count: Self.columns * Self.rows)
        var distances = [Float](repeating: Self.open, count: pixels.count)
        for row in 0..<Self.rows {
            let up = Float(row) / Float(Self.rows) * Self.highest, share = min(1, up / 0.45)
            let color = look.low * (1 - share) * (1 - share) + look.top * (1 - (1 - share) * (1 - share))
            for column in 0..<Self.columns {
                let across = (Float(column) / Float(Self.columns) * 2 - 1) * Self.widest
                // Thin clouds, so the sky is never quite empty.
                let cloud = max(0, Noise.rough(across * 2.2 + look.seed, up * 11, layers: 3) - 0.52) * (1 - share * 0.7)
                pixels[row * Self.columns + column] = SIMD4(color + look.low * cloud, 0)
            }
        }
        var skyline = [Float](repeating: 0, count: Self.columns)
        for column in 0..<Self.columns {
            let across = (Float(column) / Float(Self.columns) * 2 - 1) * Self.widest
            skyline[column] = Self.paintLand(across: across, column: column, look, on: &pixels, &distances)
        }
        if look.isCave { Self.paintCaveWall(on: &pixels, &distances, look) }
        // Skies live as long as the app, and this is read thousands of times for every picture.
        let kept = UnsafeMutableBufferPointer<SIMD4<Float>>.allocate(capacity: pixels.count)
        _ = kept.initialize(from: pixels)
        self.pixels = UnsafeBufferPointer(kept)
        let keptDistances = UnsafeMutableBufferPointer<Float>.allocate(capacity: distances.count)
        _ = keptDistances.initialize(from: distances)
        self.distances = UnsafeBufferPointer(keptDistances)

        var dice = Dice(seed: 41), stars: [(Float, Float, UInt8, Float)] = []
        for _ in 0..<(look.isCave ? 0 : 260) {
            let across = Float.random(in: -Self.widest...Self.widest, using: &dice), up = Float.random(in: 0.08...Self.highest, using: &dice)
            let column = min(Self.columns - 1, max(0, Int((across / Self.widest + 1) / 2 * Float(Self.columns))))
            guard up > skyline[column] + 0.02 else { continue }
            stars.append((across, up, Array(".'.+*.`".utf8).randomElement(using: &dice)!, .random(in: 0...6, using: &dice)))
        }
        self.stars = stars
    }

    deinit {
        pixels.deallocate()
        distances.deallocate()
    }

    // MARK: Looking at it

    /// The light that comes from one direction. `beacon` is how bright the light on the mountain burns, from 0 to 1.
    @inline(__always)
    func look(across: Float, up: Float, beacon: Float) -> (light: Glow, distance: Float, isBright: Bool) {
        let column = min(Self.columns - 1, max(0, Int((across / Self.widest + 1) / 2 * Float(Self.columns))))
        let row = min(Self.rows - 1, max(0, Int(up / Self.highest * Float(Self.rows))))
        let pixel = pixels[row * Self.columns + column], distance = distances[row * Self.columns + column]
        var light = Glow(pixel.x, pixel.y, pixel.z)
        guard beacon > 0 else { return (light, distance, false) }
        light += Sky.warm * (pixel.w * beacon)
        let x = across - look.peak.across, y = up - look.peak.up - 0.012, away = x * x + y * y
        guard away < 0.06, distance > 1000 else { return (light, distance, false) }
        // A small heart, and rays to the sides and up and down.
        var glow = 0.000_3 / (away + 0.000_1)
        if abs(y) < 0.003 { glow += 0.7 * max(0, 1 - abs(x) * 9) }
        if abs(x) < 0.003 { glow += 0.6 * max(0, 1 - abs(y) * 14) }
        light += Sky.warm * (beacon * glow)
        return (light, distance, beacon * glow > 0.3)
    }

    /// Where there is no land, only sky.
    private static let open: Float = 1_000_000

    static let warm = Glow(1, 0.78, 0.42)

    // MARK: Mountains

    /// Walks away from the eye and paints whatever rises above everything before it. Returns the skyline.
    private static func paintLand(across: Float, column: Int, _ look: Look, on pixels: inout [SIMD4<Float>], _ distances: inout [Float]) -> Float {
        var highest: Float = 0
        var distance: Float = 2
        while distance < 22 {
            defer { distance += distance < 9 ? 0.09 : 0.025 }
            if distance < 5 { distance = 5 }
            let x = across * distance, height = land(x, distance, look), up = height / distance
            if up > highest {
                let step: Float = 0.03
                let slopeAcross = (land(x + step, distance, look) - height) / step, slopeAway = (land(x, distance + step, look) - height) / step
                let facing = Vector(-slopeAcross, 1, slopeAway).normalized
                // The moon stands to the left, behind you.
                let moon = max(0, facing.dot(Vector(-0.78, 0.34, 0.52)))
                let isPeak = distance > 9
                let rough = Noise.rough(x * 9, height * 14, layers: 3)
                let snowLine = look.peak.up * 11 * (0.5 + 0.3 * rough), isSnow = isPeak && height > snowLine && facing.y > 0.32
                var color = (isPeak ? (isSnow ? look.snow * 0.8 : look.rock * 1.3) : look.hills) * (0.13 + 1.1 * moon * moon) * (0.55 + 0.9 * rough)
                let haze = min(0.3, max(0, (distance - 5) / 40))
                color = color * (1 - haze) + look.low * haze
                // Rock close to the light catches some of it.
                let peak = Vector(look.peak.across * 11, look.peak.up * 11 + 0.2, -11), toLight = peak - Vector(x, height, -distance)
                let warmth = isPeak ? min(1, 0.42 / (toLight.dot(toLight) * 1.6 + 0.25)) * max(0.15, facing.dot(toLight.normalized) + 0.35) : 0
                let first = Int(highest / Self.highest * Float(rows)), last = min(rows - 1, Int(up / Self.highest * Float(rows)))
                if first <= last {
                    for row in first...last {
                        // Mist lies at the foot of the hills.
                        let mist: Float = isPeak ? 1 : 0.35 + 0.65 * Float(row) / Float(max(1, last))
                        pixels[row * columns + column] = SIMD4(color * mist, warmth)
                        // The hills, the mountain, and the range behind it. One line for each is enough.
                        distances[row * columns + column] = distance < 9 ? 6000 : (distance < 13.5 ? 11_000 : 18_000)
                    }
                }
                highest = up
            }
        }
        return highest
    }

    private static func land(_ x: Float, _ distance: Float, _ look: Look) -> Float {
        if distance < 8 {
            // Hills with pointed trees on them.
            let base = 0.02 + 0.045 * distance * Noise.rough(x * 0.7 + look.seed, distance * 0.8, layers: 2)
            let trees = x * 9 + (distance * 3).rounded(.down) * 0.37, tree = trees.rounded(.down)
            return base + 0.13 * (1 - abs(trees - tree - 0.5) * 2) * Noise.smooth(tree * 5.3, distance * 2)
        }
        let peakX = look.peak.across * 11, away = ((x - peakX) * (x - peakX) + (distance - 11) * (distance - 11) * 1.3).squareRoot()
        let ridges = Noise.ridged(x * 0.42 + look.seed + 3, distance * 0.42, layers: 5)
        // One tall peak with shoulders, and a range that runs along behind it.
        let tall = look.peak.up * 11, main = tall * pow(max(0, 1 - away / 6.4), 1.3) * (0.78 + 0.5 * ridges * min(1, away * 1.3) + 0.22 * max(0, 1 - away * 1.3))
        let range = (0.35 + 1.3 * ridges * Noise.smooth(x * 0.23 + look.seed, 4.4)) * max(0, 1 - abs(distance - 14) / 6)
        return max(main, range)
    }

    /// Dark rock everywhere, with a wide mouth that you see the mountain through.
    private static func paintCaveWall(on pixels: inout [SIMD4<Float>], _ distances: inout [Float], _ look: Look) {
        for row in 0..<rows {
            let up = Float(row) / Float(rows) * highest
            for column in 0..<columns {
                let across = (Float(column) / Float(columns) * 2 - 1) * widest
                let x = (across - look.peak.across) / 0.62, y = (up - 0.02) / 0.46
                let ragged = Noise.rough(across * 7, up * 9, layers: 3) * 0.34
                let edge = (x * x + y * y).squareRoot() + ragged - 0.17
                guard edge > 0.92 else { continue }
                let bump = Noise.rough(across * 11 + 5, up * 15, layers: 4), next = Noise.rough(across * 11 + 4.7, up * 15 + 0.35, layers: 4)
                // The edge of the mouth catches the light from outside.
                let lit = max(0, 1 - (edge - 0.92) * 5) * 0.6 + 0.16 + max(0, next - bump) * 2.4
                pixels[row * columns + column] = SIMD4(look.rock * lit * (0.5 + bump * 0.7), max(0, 0.25 - (edge - 0.92)))
                distances[row * columns + column] = 1000
            }
        }
    }
}
