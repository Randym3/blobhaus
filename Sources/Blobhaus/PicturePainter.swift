import AppKit
import BlobhausCore

/// Draws pictures with Core Graphics. Keeps fonts, color fades, soft light, and stamps, because making them takes longer than using them.
final class PicturePainter {
    private var letterSets: [CGFloat: LetterSet] = [:]
    private var fades: [[Picture.Stop]: CGGradient] = [:]
    private var images: [ImageName: CGImage] = [:]
    private var imagePixels = 0

    /// How many pixels a point has. 2 on most Macs.
    var pixels: CGFloat = 2 {
        didSet { if pixels != oldValue { (images, imagePixels) = ([:], 0) } }
    }

    /// Enough for everything on screen. When a cache is full it starts over.
    private static let mostLetterSets = 60, mostFades = 800, mostImagePixels = 16_000_000

    private static let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

    func paint(_ picture: Picture, in context: CGContext, origin: CGPoint, columnWidth: CGFloat) {
        // Without this, letters would snap to whole pixels and shiver when they glide.
        context.setAllowsFontSubpixelPositioning(true)
        context.setShouldSubpixelPositionFonts(true)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        let page = Page(origin: origin, columnWidth: columnWidth)
        for mark in picture.marks {
            switch mark {
            case .letters(let letters):
                paint(letters, in: context, on: page)
            case .shapes(let outlines, let fill):
                paint(page.path(outlines, isClosed: true), fill, in: context, on: page)
            case .lines(let outlines, let width, let color, let opacity, let isClosed):
                context.setStrokeColor(CGColor.make(color, opacity: opacity))
                context.setLineWidth(width * columnWidth)
                context.addPath(page.path(outlines, isClosed: isClosed))
                context.strokePath()
            case .glow(let middle, let radius, let squash, let color, let strength):
                paintLight(Light(color: color, radius: radius * columnWidth, squash: squash), in: context, middle: page.point(middle), strength: strength)
            case .stamp(let name, let corner, let picture):
                paintStamp(name, picture, in: context, corner: page.point(corner), columnWidth: columnWidth)
            }
        }
    }

    /// Turns cells into points on screen.
    private struct Page {
        let origin: CGPoint
        let columnWidth: CGFloat

        func point(_ position: Position) -> CGPoint { point(position.x, position.y) }

        func point(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: origin.x + x * columnWidth, y: origin.y + y * columnWidth * 2)
        }

        func path(_ outlines: [Picture.Outline], isClosed: Bool) -> CGPath {
            let path = CGMutablePath()
            for outline in outlines where outline.points.count > 1 {
                let points = outline.points.map { point($0) }
                if outline.isSmooth && points.count > 2 {
                    addCurve(through: points, isClosed: isClosed, to: path)
                } else {
                    path.addLines(between: points)
                }
                if isClosed { path.closeSubpath() }
            }
            return path
        }

        /// Curves from the middle of one side to the middle of the next, pulled toward the corner between them.
        private func addCurve(through points: [CGPoint], isClosed: Bool, to path: CGMutablePath) {
            func middle(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }
            let last = points.count - 1
            if isClosed {
                path.move(to: middle(points[last], points[0]))
                for index in 0...last { path.addQuadCurve(to: middle(points[index], points[(index + 1) % points.count]), control: points[index]) }
            } else {
                path.move(to: points[0])
                for index in 1..<last { path.addQuadCurve(to: middle(points[index], points[index + 1]), control: points[index]) }
                path.addLine(to: points[last])
            }
        }
    }

    // MARK: Shapes and light

    private func paint(_ path: CGPath, _ fill: Picture.Fill, in context: CGContext, on page: Page) {
        if case .flat(let color, let opacity) = fill {
            context.setFillColor(CGColor.make(color, opacity: opacity))
            context.addPath(path)
            return context.fillPath()
        }
        context.saveGState()
        defer { context.restoreGState() }
        context.addPath(path)
        context.clip()
        switch fill {
        case .flat: break
        case .fade(let stops, let start, let end):
            guard let fade = fade(stops) else { return }
            context.drawLinearGradient(fade, start: page.point(start), end: page.point(end), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        case .round(let stops, let middle, let radius, let squash):
            paintRings(stops, in: context, middle: page.point(middle), radius: radius * page.columnWidth, squash: squash, fillsRest: true)
        }
    }

    private func paintRings(_ stops: [Picture.Stop], in context: CGContext, middle: CGPoint, radius: CGFloat, squash: CGFloat, fillsRest: Bool) {
        guard let fade = fade(stops), radius > 0, squash > 0 else { return }
        context.saveGState()
        context.translateBy(x: middle.x, y: middle.y)
        context.scaleBy(x: 1, y: squash)
        context.drawRadialGradient(fade, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: radius, options: fillsRest ? .drawsAfterEndLocation : [])
        context.restoreGState()
    }

    /// One color and size of soft light. Sizes go in steps, so one that pulses doesn't need a new image for every frame.
    private struct Light: Hashable {
        let color: Ink
        let width: CGFloat, height: CGFloat

        init(color: Ink, radius: CGFloat, squash: CGFloat) {
            self.color = color
            width = max(4, (radius / 2).rounded() * 4)
            height = max(2, (radius * squash).rounded() * 2)
        }
    }

    private func paintLight(_ light: Light, in context: CGContext, middle: CGPoint, strength: CGFloat) {
        let size = CGSize(width: light.width, height: light.height)
        let image = keptImage(.light(light), size: size) { [self] context in
            paintRings(
                Self.softEdge(light.color), in: context, middle: CGPoint(x: size.width / 2, y: size.height / 2),
                radius: size.width / 2, squash: size.height / size.width, fillsRest: false
            )
        }
        guard let image else { return }
        context.saveGState()
        context.setAlpha(strength)
        show(image, in: context, corner: CGPoint(x: middle.x - size.width / 2, y: middle.y - size.height / 2))
        context.restoreGState()
    }

    /// Strong in the middle, then fading faster than a straight line would.
    private static func softEdge(_ color: Ink) -> [Picture.Stop] {
        [0, 0.25, 0.5, 0.75, 1].map { share in Picture.Stop(color: color, opacity: (1 - share) * (1 - share), share: share) }
    }

    private func fade(_ stops: [Picture.Stop]) -> CGGradient? {
        if let known = fades[stops] { return known }
        if fades.count > Self.mostFades { fades = [:] }
        let colors = stops.map { CGColor.make($0.color, opacity: $0.opacity) }
        let fade = CGGradient(colorsSpace: Self.colorSpace, colors: colors as CFArray, locations: stops.map { CGFloat($0.share) })
        fades[stops] = fade
        return fade
    }

    // MARK: Letters

    private struct Style: Hashable {
        let color: Ink
        let opacity: Double
        let size: CGFloat
    }

    /// One pass for each color and size, which is much faster than drawing letter by letter.
    private func paint(_ letters: [Picture.Letter], in context: CGContext, on page: Page) {
        var places: [Style: (glyphs: [CGGlyph], points: [CGPoint])] = [:]
        for letter in letters {
            let set = letterSet(width: letter.size * page.columnWidth)
            guard let glyph = set.glyph(for: letter.code) else { continue }
            let middle = page.point(letter.x, letter.y)
            // The context is flipped below, so heights count upward here.
            let place = CGPoint(x: middle.x - set.size * LetterSet.widthPerPoint / 2, y: -middle.y - set.halfCapital)
            let style = Style(color: letter.color, opacity: letter.opacity, size: set.size)
            places[style, default: ([], [])].glyphs.append(glyph)
            places[style, default: ([], [])].points.append(place)
        }
        context.saveGState()
        context.textMatrix = .identity
        context.scaleBy(x: 1, y: -1)
        for (style, place) in places {
            guard let font = letterSets[style.size]?.font else { continue }
            context.setFillColor(CGColor.make(style.color, opacity: style.opacity))
            CTFontDrawGlyphs(font, place.glyphs, place.points, place.glyphs.count, context)
        }
        context.restoreGState()
    }

    /// Sizes are rounded to half points, so there are only a few fonts.
    private func letterSet(width: CGFloat) -> LetterSet {
        let size = max(1, (width / LetterSet.widthPerPoint * 2).rounded() / 2)
        if let known = letterSets[size] { return known }
        if letterSets.count > Self.mostLetterSets { letterSets = [:] }
        let set = LetterSet(size: size)
        letterSets[size] = set
        return set
    }

    // MARK: Ready-made images

    private enum ImageName: Hashable {
        case light(Light)
        /// The width of a column tells the sizes apart.
        case stamp(String, columnWidth: CGFloat, columns: Double)
    }

    private func paintStamp(_ name: String, _ picture: Picture, in context: CGContext, corner: CGPoint, columnWidth: CGFloat) {
        let size = CGSize(width: picture.columns * columnWidth, height: picture.rows * columnWidth * 2)
        let image = keptImage(.stamp(name, columnWidth: columnWidth, columns: picture.columns), size: size) { [self] context in
            paint(picture, in: context, origin: .zero, columnWidth: columnWidth)
        }
        if let image { show(image, in: context, corner: corner) }
    }

    private func keptImage(_ name: ImageName, size: CGSize, paint: (CGContext) -> Void) -> CGImage? {
        if let known = images[name] { return known }
        guard let image = makeImage(size: size, isSeeThrough: true, paint: paint) else { return nil }
        if imagePixels > Self.mostImagePixels { (images, imagePixels) = ([:], 0) }
        images[name] = image
        imagePixels += image.width * image.height
        return image
    }

    /// Inside `paint`, heights count downward, like in the view.
    func makeImage(size: CGSize, isSeeThrough: Bool, paint: (CGContext) -> Void) -> CGImage? {
        let width = Int((size.width * pixels).rounded(.up)), height = Int((size.height * pixels).rounded(.up))
        // The layout that screens use, so nothing has to be converted when the image is shown.
        let layout = (isSeeThrough ? CGImageAlphaInfo.premultipliedFirst : .noneSkipFirst).rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        guard width > 0, height > 0, let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: Self.colorSpace, bitmapInfo: layout
        ) else { return nil }
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: pixels, y: -pixels)
        paint(context)
        return context.makeImage()
    }

    /// Puts pixels exactly on pixels. Copying an image like that is many times faster than drawing its fades again.
    func show(_ image: CGImage, in context: CGContext, corner: CGPoint) {
        func wholePixel(_ value: CGFloat) -> CGFloat { (value * pixels).rounded() / pixels }
        let size = CGSize(width: CGFloat(image.width) / pixels, height: CGFloat(image.height) / pixels)
        context.saveGState()
        // Images are drawn upward, and the view counts downward.
        context.translateBy(x: wholePixel(corner.x), y: wholePixel(corner.y) + size.height)
        context.scaleBy(x: 1, y: -1)
        context.interpolationQuality = .none
        context.draw(image, in: CGRect(origin: .zero, size: size))
        context.restoreGState()
    }
}
