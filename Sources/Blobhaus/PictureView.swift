import AppKit
import BlobhausCore
import Metal
import QuartzCore

/// Shows one picture after another, as big as its frame allows. The graphics chip does the drawing, because a page has almost 20,000 characters.
class PictureView: NSView {
    private static let margin: CGFloat = 12

    var moment: PictureFrame { didSet { show() } }
    private let painter: PicturePainter?
    private var page: CAMetalLayer? { layer as? CAMetalLayer }

    init(moment: PictureFrame) {
        self.moment = moment
        painter = PicturePainter()
        super.init(frame: .zero)
        wantsLayer = true
        layerContentsRedrawPolicy = .duringViewResize
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("PictureView is only made in code") }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }
    override var wantsUpdateLayer: Bool { true }

    override func makeBackingLayer() -> CALayer {
        let page = CAMetalLayer()
        page.device = painter?.device
        page.pixelFormat = PicturePainter.pixelFormat
        page.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
        page.isOpaque = true
        page.backgroundColor = CGColor.make(moment.background)
        return page
    }

    override func updateLayer() { show() }

    override func setFrameSize(_ size: NSSize) {
        super.setFrameSize(size)
        fitPage()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        fitPage()
    }

    // MARK: Drawing

    private var pixels: CGFloat { window?.backingScaleFactor ?? 2 }

    /// As many pixels as the screen has there, so every character stays sharp.
    private func fitPage() {
        guard let page, bounds.width >= 1, bounds.height >= 1 else { return }
        page.contentsScale = pixels
        page.drawableSize = CGSize(width: (bounds.width * pixels).rounded(), height: (bounds.height * pixels).rounded())
        show()
    }

    private func show() {
        // A window that nobody sees has no paper to draw on, and asking for some would wait for a second.
        guard isOnScreen, let page, let painter, page.drawableSize.width >= 1 else { return }
        let area = pictureArea
        painter.paint(moment, on: page, in: CGRect(x: area.minX * pixels, y: area.minY * pixels, width: area.width * pixels, height: area.height * pixels))
    }

    // MARK: Size

    /// Of the cells that places are measured in. A row is twice as tall as a column is wide.
    var columnWidth: CGFloat {
        let width = (bounds.width - 2 * Self.margin) / PictureFrame.columns, height = (bounds.height - 2 * Self.margin) / (PictureFrame.rows * 2)
        return max(1, min(width, height))
    }

    var pictureArea: CGRect {
        let size = CGSize(width: columnWidth * PictureFrame.columns, height: columnWidth * 2 * PictureFrame.rows)
        return CGRect(x: ((bounds.width - size.width) / 2).rounded(), y: ((bounds.height - size.height) / 2).rounded(), width: size.width, height: size.height)
    }
}
