import Foundation

/// Hills, soil, and bark: numbers that look like chance but are the same every time.
enum Noise {
    @inline(__always)
    private static func corner(_ x: Int32, _ y: Int32) -> Float {
        var mixed = UInt32(bitPattern: x) &* 374_761_393 &+ UInt32(bitPattern: y) &* 668_265_263
        mixed = (mixed ^ (mixed >> 13)) &* 1_274_126_177
        return Float((mixed ^ (mixed >> 16)) & 0xFFFF) / 65535
    }

    /// By chance, but always the same for the same spot.
    static func spot(_ x: Int, _ y: Int) -> Float { corner(Int32(truncatingIfNeeded: x), Int32(truncatingIfNeeded: y)) }

    private static let waves: UnsafeMutablePointer<Float> = {
        let table = UnsafeMutablePointer<Float>.allocate(capacity: 1024)
        for step in 0..<1024 { table[step] = Float(sin(Double(step) / 1024 * 2 * .pi)) }
        return table
    }()

    /// A sine from a table, for the thousands of little waves on water.
    @inline(__always)
    static func wave(_ angle: Float) -> Float { waves[Int(truncatingIfNeeded: Int32(angle * 162.974_66)) & 1023] }

    /// Smooth, from 0 to 1, with one bump for every unit.
    @inline(__always)
    static func smooth(_ x: Float, _ y: Float) -> Float {
        let left = x.rounded(.down), top = y.rounded(.down), column = Int32(left), row = Int32(top)
        var across = x - left, down = y - top
        across *= across * (3 - 2 * across)
        down *= down * (3 - 2 * down)
        let upper = corner(column, row) * (1 - across) + corner(column &+ 1, row) * across
        let lower = corner(column, row &+ 1) * (1 - across) + corner(column &+ 1, row &+ 1) * across
        return upper * (1 - down) + lower * down
    }

    /// Bumps on bumps.
    static func rough(_ x: Float, _ y: Float, layers: Int) -> Float {
        var sum: Float = 0, weight: Float = 0.5, scale: Float = 1
        for layer in 0..<layers {
            sum += smooth(x * scale + Float(layer) * 17.3, y * scale - Float(layer) * 9.1) * weight
            weight *= 0.5
            scale *= 2.03
        }
        return sum / (1 - weight * 2)
    }

    /// Sharp crests, like on mountains.
    static func ridged(_ x: Float, _ y: Float, layers: Int) -> Float {
        var sum: Float = 0, weight: Float = 0.5, scale: Float = 1
        for layer in 0..<layers {
            let bump = 1 - abs(smooth(x * scale + Float(layer) * 31.7, y * scale + Float(layer) * 11.9) * 2 - 1)
            sum += bump * bump * weight
            weight *= 0.5
            scale *= 2.1
        }
        return sum / (1 - weight * 2)
    }
}
