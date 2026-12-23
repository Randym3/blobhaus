import AppKit
import BlobhausCore

/// Puts a canvas on screen as big as its frame allows.
class AsciiView: NSView {
    private static let lineSpacing: CGFloat = 1.2
    private static let margin: CGFloat = 12

    var canvas: AsciiCanvas { didSet { needsDisplay = true } }
    /// The color around the canvas.
    var backdrop: Ink
    private var letters = LetterSet(size: 12)

    init(canvas: AsciiCanvas, backdrop: Ink) {
        self.canvas = canvas
        self.backdrop = backdrop
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("AsciiView is only made in code") }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.setFillColor(CGColor.make(backdrop))
        context.fill(bounds)

        // Whole pixels per cell, so no gaps show between the backgrounds.
        let cell = cellSize
        if letters.size != cell.width / LetterSet.widthPerPoint { letters = LetterSet(size: cell.width / LetterSet.widthPerPoint) }
        let origin = CGPoint(
            x: ((bounds.width - cell.width * CGFloat(canvas.columns)) / 2).rounded(),
            y: ((bounds.height - cell.height * CGFloat(canvas.rows)) / 2).rounded()
        )
        paintBackgrounds(in: context, origin: origin, cell: cell)
        paintLetters(in: context, origin: origin, cell: cell)
    }

    private var cellSize: CGSize {
        let pixels = window?.backingScaleFactor ?? 2
        func wholePixels(_ length: CGFloat) -> CGFloat { max(1, (length * pixels).rounded(.down)) / pixels }
        let widthThatFits = (bounds.width - 2 * Self.margin) / CGFloat(canvas.columns)
        let heightThatFits = (bounds.height - 2 * Self.margin) / CGFloat(canvas.rows)
        let heightPerWidth = Self.lineSpacing / LetterSet.widthPerPoint
        let width = wholePixels(min(widthThatFits, heightThatFits / heightPerWidth))
        return CGSize(width: width, height: wholePixels(width * heightPerWidth))
    }

    /// One small picture with a pixel per cell, stretched to size. Much cheaper than thousands of rectangles.
    private func paintBackgrounds(in context: CGContext, origin: CGPoint, cell: CGSize) {
        guard let picture = CGImage.make(backgroundsOf: canvas) else { return }
        let size = CGSize(width: cell.width * CGFloat(canvas.columns), height: cell.height * CGFloat(canvas.rows))
        context.saveGState()
        context.interpolationQuality = .none
        // Pictures are drawn upward, and this view counts downward.
        context.translateBy(x: origin.x, y: origin.y + size.height)
        context.scaleBy(x: 1, y: -1)
        context.draw(picture, in: CGRect(origin: .zero, size: size))
        context.restoreGState()
    }

    /// One pass per color, which is much faster than drawing letter by letter.
    private func paintLetters(in context: CGContext, origin: CGPoint, cell: CGSize) {
        var places: [Ink: (glyphs: [CGGlyph], points: [CGPoint])] = [:]
        for (row, line) in canvas.lines.enumerated() {
            // The context is flipped below, so rows count upward here.
            let baseline = -(origin.y + CGFloat(row) * cell.height + letters.ascent)
            for (column, letter) in line.enumerated() where letter.character != " " {
                guard let glyph = letters.glyph(for: letter.character) else { continue }
                places[letter.color, default: ([], [])].glyphs.append(glyph)
                places[letter.color, default: ([], [])].points.append(CGPoint(x: origin.x + CGFloat(column) * cell.width, y: baseline))
            }
        }
        context.saveGState()
        context.textMatrix = .identity
        context.scaleBy(x: 1, y: -1)
        for (color, place) in places {
            context.setFillColor(CGColor.make(color))
            CTFontDrawGlyphs(letters.font, place.glyphs, place.points, place.glyphs.count, context)
        }
        context.restoreGState()
    }
}

/// The keyboard's characters in one font and size, ready to draw.
private struct LetterSet {
    let size: CGFloat
    let font: CTFont
    let ascent: CGFloat
    private var glyphs: [Character: CGGlyph] = [:]

    private static let fontName = "Menlo-Bold" as CFString

    static let widthPerPoint: CGFloat = {
        let sample = LetterSet(size: 100)
        var glyph = sample.glyph(for: "M") ?? 0
        return CGFloat(CTFontGetAdvancesForGlyphs(sample.font, .horizontal, &glyph, nil, 1)) / 100
    }()

    init(size: CGFloat) {
        self.size = size
        font = CTFontCreateWithName(Self.fontName, size, nil)
        ascent = CTFontGetAscent(font)
        let characters = (32..<127).map { UniChar($0) }
        var found = [CGGlyph](repeating: 0, count: characters.count)
        CTFontGetGlyphsForCharacters(font, characters, &found, characters.count)
        for (code, glyph) in zip(characters, found) {
            if let scalar = Unicode.Scalar(code) { glyphs[Character(scalar)] = glyph }
        }
    }

    func glyph(for character: Character) -> CGGlyph? { glyphs[character] }
}

private extension CGImage {
    static func make(backgroundsOf canvas: AsciiCanvas) -> CGImage? {
        var pixels: [UInt8] = []
        pixels.reserveCapacity(canvas.columns * canvas.rows * 4)
        for line in canvas.lines {
            for glyph in line { pixels += [glyph.background.red, glyph.background.green, glyph.background.blue, 255] }
        }
        guard let data = CGDataProvider(data: Data(pixels) as CFData), let colors = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        return CGImage(
            width: canvas.columns, height: canvas.rows, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: canvas.columns * 4,
            space: colors, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
            provider: data, decode: nil, shouldInterpolate: false, intent: .defaultIntent
        )
    }
}

private extension CGColor {
    static func make(_ ink: Ink) -> CGColor {
        CGColor(srgbRed: CGFloat(ink.red) / 255, green: CGFloat(ink.green) / 255, blue: CGFloat(ink.blue) / 255, alpha: 1)
    }
}
