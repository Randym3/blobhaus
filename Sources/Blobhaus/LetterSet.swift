import AppKit
import BlobhausCore

/// The keyboard's characters in one font and size, ready to draw.
struct LetterSet {
    let size: CGFloat
    let font: CTFont
    let ascent: CGFloat
    /// Half the height of a capital letter, to put a letter's middle somewhere.
    let halfCapital: CGFloat
    /// One for each ASCII code.
    private var glyphs = [CGGlyph](repeating: 0, count: 128)

    private static let fontName = "Menlo-Bold" as CFString

    static let widthPerPoint: CGFloat = {
        let sample = LetterSet(size: 100)
        var glyph = sample.glyph(for: UInt8(ascii: "M")) ?? 0
        return CGFloat(CTFontGetAdvancesForGlyphs(sample.font, .horizontal, &glyph, nil, 1)) / 100
    }()

    init(size: CGFloat) {
        self.size = size
        font = CTFontCreateWithName(Self.fontName, size, nil)
        ascent = CTFontGetAscent(font)
        halfCapital = CTFontGetCapHeight(font) / 2
        let codes = (0..<128).map { UniChar($0) }
        CTFontGetGlyphsForCharacters(font, codes, &glyphs, codes.count)
    }

    /// Nil for spaces and for anything that isn't on the keyboard.
    func glyph(for code: UInt8) -> CGGlyph? { (33..<127).contains(code) ? glyphs[Int(code)] : nil }
}

extension CGColor {
    static func make(_ ink: Ink) -> CGColor {
        CGColor(srgbRed: CGFloat(ink.red) / 255, green: CGFloat(ink.green) / 255, blue: CGFloat(ink.blue) / 255, alpha: 1)
    }
}
