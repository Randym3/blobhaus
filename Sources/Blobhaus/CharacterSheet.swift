import CoreGraphics
import CoreText
import Metal

/// All characters of the keyboard, drawn once, side by side.
struct CharacterSheet {
    /// From the space to the tilde.
    static let first = 32, columns = 16, rows = 6

    /// The room for each character, in pixels.
    let width: Int, height: Int
    let characters: MTLTexture

    /// `shrinksWell` keeps smaller copies too, for letters that are shown in any size.
    init?(width: Int, height: Int, letterWidth: Int, shrinksWell: Bool, line: MTLCommandQueue) {
        (self.width, self.height) = (width, height)
        let across = width * Self.columns, down = height * Self.rows
        guard let context = CGContext(data: nil, width: across, height: down, bitsPerComponent: 8, bytesPerRow: across, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return nil }
        Self.draw(on: context, width: width, height: height, letters: LetterSet(width: CGFloat(letterWidth)))

        let plan = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .r8Unorm, width: across, height: down, mipmapped: shrinksWell)
        guard let pixels = context.data, let characters = line.device.makeTexture(descriptor: plan) else { return nil }
        characters.replace(region: MTLRegionMake2D(0, 0, across, down), mipmapLevel: 0, withBytes: pixels, bytesPerRow: across)
        self.characters = characters
        guard shrinksWell else { return }
        let commands = line.makeCommandBuffer(), copier = commands?.makeBlitCommandEncoder()
        copier?.generateMipmaps(for: characters)
        copier?.endEncoding()
        commands?.commit()
    }

    private static func draw(on context: CGContext, width: Int, height: Int, letters: LetterSet) {
        context.setFillColor(gray: 1, alpha: 1)
        for number in 1..<(127 - first) {
            guard var glyph = letters.glyph(for: UInt8(first + number)) else { continue }
            // Heights count upward here, and the first row belongs at the top.
            let cell = CGRect(x: number % columns * width, y: (rows - 1 - number / columns) * height, width: width, height: height)
            var place = CGPoint(x: cell.midX - letters.width / 2, y: cell.midY - letters.halfCapital)
            context.saveGState()
            context.clip(to: cell)
            CTFontDrawGlyphs(letters.font, &glyph, &place, 1, context)
            context.restoreGState()
        }
    }
}
