import AppKit
import BlobhausCore

/// One piece of text on the stage, with its label or bubble.
final class CaptionLayer: CALayer {
    private let words = CATextLayer()
    private var shown: Caption?
    private var size = CGSize.zero

    override init() {
        super.init()
        addSublayer(words)
    }

    /// Core Animation copies layers this way.
    override init(layer: Any) { super.init(layer: layer) }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("CaptionLayer is only made in code") }

    func show(_ caption: Caption, sharpness: CGFloat) {
        if !isShowing(caption) || words.contentsScale != sharpness { setUp(caption, sharpness: sharpness) }
        shown = caption
        opacity = Float(caption.opacity)
        let left = caption.alignment == .center ? caption.place.x - size.width / 2 : caption.place.x
        frame = CGRect(x: left, y: caption.place.y - size.height / 2, width: size.width, height: size.height)
    }

    /// Most captions only move from one frame to the next, and moving is much cheaper than drawing text.
    private func isShowing(_ caption: Caption) -> Bool {
        guard let shown else { return false }
        return shown.text == caption.text && shown.color == caption.color && shown.size == caption.size && shown.style == caption.style
    }

    private func setUp(_ caption: Caption, sharpness: CGFloat) {
        let color = CGColor.make(caption.color)
        let text = NSAttributedString(string: caption.text, attributes: [
            .font: NSFont.monospacedSystemFont(ofSize: caption.size, weight: .bold),
            .foregroundColor: NSColor(cgColor: color) ?? .white,
        ])
        let textSize = text.size()
        let margin = Self.margin(for: caption.style)
        size = CGSize(width: ceil(textSize.width) + 2 * margin.width, height: ceil(textSize.height) + 2 * margin.height)
        words.string = text
        words.contentsScale = sharpness
        words.frame = CGRect(x: margin.width, y: margin.height, width: ceil(textSize.width), height: ceil(textSize.height))

        words.shadowColor = color
        words.shadowOffset = .zero
        words.shadowRadius = 4
        words.shadowOpacity = caption.style == .glowing ? 1 : 0

        cornerRadius = caption.style == .tag ? size.height / 2 : 6
        borderWidth = caption.style == .bubble ? 1 : 0
        borderColor = color
        backgroundColor = Self.background(for: caption.style)
    }

    private static func margin(for style: Caption.Style) -> CGSize {
        switch style {
        case .plain, .glowing: return .zero
        case .tag: return CGSize(width: 6, height: 1)
        case .bubble: return CGSize(width: 6, height: 2)
        }
    }

    private static func background(for style: Caption.Style) -> CGColor? {
        switch style {
        case .plain, .glowing: return nil
        case .tag: return CGColor(srgbRed: 0.02, green: 0.06, blue: 0.06, alpha: 0.7)
        case .bubble: return CGColor(srgbRed: 0.04, green: 0.12, blue: 0.11, alpha: 0.92)
        }
    }
}

extension CGColor {
    static func make(_ ink: Ink) -> CGColor {
        CGColor(srgbRed: CGFloat(ink.red) / 255, green: CGFloat(ink.green) / 255, blue: CGFloat(ink.blue) / 255, alpha: 1)
    }
}
