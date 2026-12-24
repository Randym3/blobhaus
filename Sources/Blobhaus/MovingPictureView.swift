import AppKit
import BlobhausCore

/// Shows one moment after another. The backdrop is drawn once and kept as an image, so each moment only costs what moves.
class MovingPictureView: PictureView {
    var moment: PictureFrame {
        didSet {
            changes = moment.changes(since: oldValue)
            picture = moment.front
        }
    }
    /// Nil when everything has changed.
    private var changes: [CellArea]?
    private var backdrop: (name: String, columnWidth: CGFloat, pixels: CGFloat, image: CGImage)?

    init(moment: PictureFrame) {
        self.moment = moment
        super.init(picture: moment.front)
    }

    /// macOS keeps the rest of the picture from last time.
    override func showChanges() {
        guard let changes else { return needsDisplay = true }
        let corner = pictureArea.origin, width = columnWidth
        for area in changes {
            let rect = CGRect(x: corner.x + area.left * width, y: corner.y + area.top * width * 2, width: (area.right - area.left) * width, height: (area.bottom - area.top) * width * 2)
            setNeedsDisplay(rect.insetBy(dx: -1, dy: -1))
        }
    }

    override func paintBackdrop(in context: CGContext, area: CGRect) {
        guard let image = backdropImage(columnWidth: columnWidth * moment.zoom) else { return }
        let corner = CGPoint(x: area.minX + moment.offset.x * columnWidth, y: area.minY + moment.offset.y * columnWidth * 2)
        painter.show(image, in: context, corner: corner)
    }

    /// Everything that never moves, drawn once for each place and window size.
    private func backdropImage(columnWidth: CGFloat) -> CGImage? {
        let pixels = painter.pixels
        if let backdrop, backdrop.name == moment.backdropName, backdrop.columnWidth == columnWidth, backdrop.pixels == pixels {
            return backdrop.image
        }
        let still = moment.backdrop, size = CGSize(width: still.columns * columnWidth, height: still.rows * columnWidth * 2)
        let image = painter.makeImage(size: size, isSeeThrough: false) { [painter] context in
            context.setFillColor(CGColor.make(still.background))
            context.fill(CGRect(origin: .zero, size: size))
            painter.paint(still, in: context, origin: .zero, columnWidth: columnWidth)
        }
        backdrop = image.map { (moment.backdropName, columnWidth, pixels, $0) }
        return image
    }
}
