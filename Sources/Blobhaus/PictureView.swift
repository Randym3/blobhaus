import AppKit
import BlobhausCore
import SwiftUI

/// AppKit brings along an old QuickDraw type that is also called Picture. In this app the name means ours.
typealias Picture = BlobhausCore.Picture

/// Puts a picture on screen as big as its frame allows.
class PictureView: NSView {
    private static let margin: CGFloat = 12

    var picture: Picture { didSet { showChanges() } }
    let painter = PicturePainter()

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
        painter.pixels = window?.backingScaleFactor ?? 2
        context.setFillColor(CGColor.make(picture.background))
        context.fill(bounds)
        let area = pictureArea
        context.clip(to: area)
        paintBackdrop(in: context, area: area)
        painter.paint(picture, in: context, origin: area.origin, columnWidth: columnWidth)
    }

    /// For views that know which part has changed.
    func showChanges() { needsDisplay = true }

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
}

/// A picture that doesn't move.
struct StillPictureView: NSViewRepresentable {
    let picture: Picture

    func makeNSView(context: Context) -> PictureView { PictureView(picture: picture) }

    func updateNSView(_ view: PictureView, context: Context) { view.picture = picture }
}
