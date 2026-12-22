import AppKit
import BlobhausCore
import SwiftUI

/// Puts the room on screen as big as the window allows.
struct RoomView: NSViewRepresentable {
    let office: Office

    func makeNSView(context: Context) -> CanvasView { CanvasView(office: office) }
    func updateNSView(_ view: CanvasView, context: Context) {}
}

final class CanvasView: NSView {
    private static let framesPerSecond: TimeInterval = 15
    private static let fontName = "Menlo-Bold"
    private static let lineSpacing: CGFloat = 1.2
    private static let margin: CGFloat = 12

    private let office: Office
    private var canvas: BlobhausCore.Canvas
    private var timer: Timer?
    private var colors: [BlobhausCore.Color: NSColor] = [:]

    init(office: Office) {
        self.office = office
        canvas = office.nextFrame()
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("CanvasView is only made in code") }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        timer?.invalidate()
        guard window != nil else { return }
        let timer = Timer(timeInterval: 1 / Self.framesPerSecond, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.showNextFrame() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func showNextFrame() {
        canvas = office.nextFrame()
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        nsColor(.night).setFill()
        bounds.fill()

        let font = fittingFont()
        let lineHeight = font.pointSize * Self.lineSpacing
        let left = (bounds.width - width(of: font) * CGFloat(canvas.columns)) / 2
        let top = (bounds.height - lineHeight * CGFloat(canvas.rows)) / 2
        for (row, line) in canvas.lines.enumerated() {
            attributed(line, font: font).draw(at: NSPoint(x: left, y: top + CGFloat(row) * lineHeight))
        }
    }

    private func fittingFont() -> NSFont {
        let sample = font(size: 100)
        let widthPerPoint = width(of: sample) / 100 * CGFloat(canvas.columns)
        let heightPerPoint = Self.lineSpacing * CGFloat(canvas.rows)
        let size = min((bounds.width - 2 * Self.margin) / widthPerPoint, (bounds.height - 2 * Self.margin) / heightPerPoint)
        return font(size: max(size, 4))
    }

    private func font(size: CGFloat) -> NSFont {
        NSFont(name: Self.fontName, size: size) ?? .monospacedSystemFont(ofSize: size, weight: .bold)
    }

    private func width(of font: NSFont) -> CGFloat {
        NSAttributedString(string: "M", attributes: [.font: font]).size().width
    }

    /// Neighbors of the same color become one run, which draws much faster than single characters.
    private func attributed(_ line: [BlobhausCore.Canvas.Glyph], font: NSFont) -> NSAttributedString {
        let text = NSMutableAttributedString(string: "")
        var remaining = line[...]
        while let color = remaining.first?.color {
            let run = remaining.prefix { $0.color == color }
            text.append(NSAttributedString(
                string: String(run.map(\.character)),
                attributes: [.font: font, .foregroundColor: nsColor(color), .ligature: 0]
            ))
            remaining = remaining.dropFirst(run.count)
        }
        return text
    }

    private func nsColor(_ color: BlobhausCore.Color) -> NSColor {
        if let known = colors[color] { return known }
        let made = NSColor(
            srgbRed: CGFloat(color.red) / 255, green: CGFloat(color.green) / 255, blue: CGFloat(color.blue) / 255, alpha: 1
        )
        colors[color] = made
        return made
    }
}
