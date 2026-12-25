import BlobhausCore
import CoreGraphics
import CoreText

/// The keyboard's characters in one font and size, ready to draw.
struct LetterSet {
    let font: CTFont
    /// Of every letter, in points.
    let width: CGFloat
    /// Half the height of a capital letter, to put a letter's middle somewhere.
    let halfCapital: CGFloat
    /// One for each ASCII code.
    private var glyphs = [CGGlyph](repeating: 0, count: 128)

    /// The width of a letter in this font, for a size of 1.
    private static let widthPerPoint: CGFloat = {
        let font = CTFontCreateWithName(fontName, 100, nil)
        var code = UniChar(UInt8(ascii: "M")), glyph = CGGlyph()
        CTFontGetGlyphsForCharacters(font, &code, &glyph, 1)
        return CGFloat(CTFontGetAdvancesForGlyphs(font, .horizontal, &glyph, nil, 1)) / 100
    }()
    private static let fontName = "Menlo-Bold" as CFString

    init(width: CGFloat) {
        self.width = width
        font = CTFontCreateWithName(Self.fontName, width / Self.widthPerPoint, nil)
        halfCapital = CTFontGetCapHeight(font) / 2
        let codes = (0..<128).map { UniChar($0) }
        CTFontGetGlyphsForCharacters(font, codes, &glyphs, codes.count)
    }

    /// Nil for spaces and for anything that isn't on the keyboard.
    func glyph(for code: UInt8) -> CGGlyph? { (33..<127).contains(code) ? glyphs[Int(code)] : nil }
}

extension CGColor {
    static func make(_ ink: Ink, opacity: Double = 1) -> CGColor {
        CGColor(srgbRed: CGFloat(ink.red) / 255, green: CGFloat(ink.green) / 255, blue: CGFloat(ink.blue) / 255, alpha: min(1, opacity))
    }
}
