import AppKit
import BlobhausCore
import SwiftUI

/// AppKit brings along an old QuickDraw type that is also called Picture. In this app the name means ours.
typealias Picture = BlobhausCore.Picture

/// Puts a picture on screen as big as its frame allows. Unlike in `AsciiView`, letters can stand anywhere.
class PictureView: NSView {
    private static let margin: CGFloat = 12

    var picture: Picture { didSet { needsDisplay = true } }
    private var letterSets: [CGFloat: LetterSet] = [:]

    init(picture: Picture) {
        self.picture = picture
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("PictureView is only made in code") }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.setFillColor(CGColor.make(picture.background))
        context.fill(bounds)
        let area = pictureArea
        context.clip(to: area)
        paintBackdrop(in: context, area: area)
        paint(picture, in: context, origin: area.origin, columnWidth: columnWidth)
    }

    /// For views that have something still behind the picture.
    func paintBackdrop(in context: CGContext, area: CGRect) {}

    // MARK: Size

    /// A row is twice as tall as a column is wide.
    var columnWidth: CGFloat {
        let width = (bounds.width - 2 * Self.margin) / picture.columns, height = (bounds.height - 2 * Self.margin) / (picture.rows * 2)
        return max(1, min(width, height))
    }

    var pictureArea: CGRect {
        let size = CGSize(width: columnWidth * picture.columns, height: columnWidth * 2 * picture.rows)
        return CGRect(x: ((bounds.width - size.width) / 2).rounded(), y: ((bounds.height - size.height) / 2).rounded(), width: size.width, height: size.height)
    }

    // MARK: Marks

    func paint(_ picture: Picture, in context: CGContext, origin: CGPoint, columnWidth: CGFloat) {
        func point(_ position: Position) -> CGPoint {
            CGPoint(x: origin.x + position.x * columnWidth, y: origin.y + position.y * columnWidth * 2)
        }
        // Without this, letters would snap to whole pixels and shiver when they glide.
        context.setAllowsFontSubpixelPositioning(true)
        context.setShouldSubpixelPositionFonts(true)
        for mark in picture.marks {
            switch mark {
            case .letters(let letters):
                paint(letters, in: context, origin: origin, columnWidth: columnWidth)
            case .shape(let corners, let fill):
                context.setFillColor(CGColor.make(fill))
                context.addLines(between: corners.map(point))
                context.closePath()
                context.fillPath()
            case .glow(let middle, let radius, let color, let strength):
                paintGlow(in: context, middle: point(middle), radius: radius * columnWidth, color: CGColor.make(color), strength: strength)
            }
        }
    }

    private struct Style: Hashable {
        let color: Ink
        let size: CGFloat
    }

    /// One pass for each color and size, which is much faster than drawing letter by letter.
    private func paint(_ letters: [Picture.Letter], in context: CGContext, origin: CGPoint, columnWidth: CGFloat) {
        var places: [Style: (glyphs: [CGGlyph], points: [CGPoint])] = [:]
        for letter in letters {
            let set = letterSet(width: letter.size * columnWidth)
            guard let glyph = set.glyph(for: letter.code) else { continue }
            // The context is flipped below, so heights count upward here.
            let place = CGPoint(
                x: origin.x + letter.x * columnWidth - set.size * LetterSet.widthPerPoint / 2,
                y: -(origin.y + letter.y * columnWidth * 2) - set.halfCapital
            )
            let style = Style(color: letter.color, size: set.size)
            places[style, default: ([], [])].glyphs.append(glyph)
            places[style, default: ([], [])].points.append(place)
        }
        context.saveGState()
        context.textMatrix = .identity
        context.scaleBy(x: 1, y: -1)
        for (style, place) in places {
            guard let font = letterSets[style.size]?.font else { continue }
            context.setFillColor(CGColor.make(style.color))
            CTFontDrawGlyphs(font, place.glyphs, place.points, place.glyphs.count, context)
        }
        context.restoreGState()
    }

    /// Sizes are rounded to half points, so there are only a few fonts.
    private func letterSet(width: CGFloat) -> LetterSet {
        let size = max(1, (width / LetterSet.widthPerPoint * 2).rounded() / 2)
        if let known = letterSets[size] { return known }
        if letterSets.count > 60 { letterSets = [:] }
        let set = LetterSet(size: size)
        letterSets[size] = set
        return set
    }

    private func paintGlow(in context: CGContext, middle: CGPoint, radius: CGFloat, color: CGColor, strength: CGFloat) {
        let shares: [CGFloat] = [0, 0.25, 0.5, 0.75, 1]
        let colors = shares.compactMap { color.copy(alpha: strength * (1 - $0) * (1 - $0)) }
        guard let light = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: shares) else { return }
        context.drawRadialGradient(light, startCenter: middle, startRadius: 0, endCenter: middle, endRadius: radius, options: [])
    }
}

/// A picture that doesn't move.
struct StillPictureView: NSViewRepresentable {
    let picture: Picture

    func makeNSView(context: Context) -> PictureView { PictureView(picture: picture) }

    func updateNSView(_ view: PictureView, context: Context) { view.picture = picture }
}
