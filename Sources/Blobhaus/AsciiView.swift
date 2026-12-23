import AppKit
import BlobhausCore

/// Puts a canvas on screen as big as its frame allows.
class AsciiView: NSView {
    private static let lineSpacing: CGFloat = 1.2
    private static let margin: CGFloat = 12

    var canvas: AsciiCanvas { didSet { needsDisplay = true } }
    private var letters = LetterSet(size: 12)

    init(canvas: AsciiCanvas) {
        self.canvas = canvas
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("AsciiView is only made in code") }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.setFillColor(CGColor.make(canvas.background))
        context.fill(bounds)

        // Whole pixels per cell, so every column looks the same.
        let cell = cellSize
        if letters.size != cell.width / LetterSet.widthPerPoint { letters = LetterSet(size: cell.width / LetterSet.widthPerPoint) }
        let origin = CGPoint(
            x: ((bounds.width - cell.width * CGFloat(canvas.columns)) / 2).rounded(),
            y: ((bounds.height - cell.height * CGFloat(canvas.rows)) / 2).rounded()
        )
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

    /// One pass per color, which is much faster than drawing letter by letter.
    private func paintLetters(in context: CGContext, origin: CGPoint, cell: CGSize) {
        var places: [Ink: (glyphs: [CGGlyph], points: [CGPoint])] = [:]
        for (row, line) in canvas.lines.enumerated() {
            // The context is flipped below, so rows count upward here.
            let baseline = -(origin.y + CGFloat(row) * cell.height + letters.ascent)
            for (column, letter) in line.enumerated() where letter.character != " " {
                guard let code = letter.character.asciiValue, let glyph = letters.glyph(for: code) else { continue }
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
