import AppKit
import BlobhausCore
import SwiftUI

/// The world outside. Takes the keyboard and the mouse while it is on screen.
struct QuestView: NSViewRepresentable {
    let office: Office
    let lighting: Lighting

    func makeNSView(context: Context) -> QuestPictureView { QuestPictureView(office: office, lighting: lighting) }

    func updateNSView(_ view: QuestPictureView, context: Context) { view.lighting = lighting }
}

final class QuestPictureView: PictureView {
    var lighting: Lighting
    private let office: Office
    private var controls = Controls()
    private var questFrame: QuestFrame
    private var backdrop: (name: String, columnWidth: CGFloat, pixels: CGFloat, image: CGImage)?
    private lazy var timer = FrameTimer(framesPerSecond: 60) { [weak self] in self?.showNextFrame() }

    /// A slow Mac draws every other picture. The game itself keeps its speed.
    private static let longestDrawing = 0.011
    private var drawingTime = 0.0
    private var skipsNext = false

    init(office: Office, lighting: Lighting) {
        self.office = office
        self.lighting = lighting
        questFrame = office.arcade.painted(lighting, notice: nil)
        super.init(picture: questFrame.front)
    }

    private func showNextFrame() {
        office.advance()
        let hasKeyboard = window?.isKeyWindow == true && window?.firstResponder === self
        if !hasKeyboard { controls.releaseAll() }
        office.arcade.advance(controls, isPaused: !hasKeyboard)
        controls.forgetFreshPresses()

        skipsNext = !skipsNext && drawingTime > Self.longestDrawing
        guard isOnScreen, !skipsNext else { return }
        questFrame = office.arcade.painted(lighting, notice: hasKeyboard ? office.callForYou : "Paused. Click here to play on.")
        picture = questFrame.front
    }

    override func draw(_ dirtyRect: NSRect) {
        let start = CACurrentMediaTime()
        super.draw(dirtyRect)
        // An average, so one hiccup doesn't change anything.
        drawingTime += (CACurrentMediaTime() - start - drawingTime) * 0.05
    }

    // MARK: Backdrop

    override func paintBackdrop(in context: CGContext, area: CGRect) {
        guard let image = backdropImage(columnWidth: columnWidth * questFrame.zoom) else { return }
        let width = columnWidth
        let place = CGRect(
            x: area.minX + questFrame.offset.x * width, y: area.minY + questFrame.offset.y * width * 2,
            width: questFrame.backdrop.columns * width * questFrame.zoom, height: questFrame.backdrop.rows * width * 2 * questFrame.zoom
        )
        context.saveGState()
        // Images are drawn upward, and this view counts downward.
        context.translateBy(x: place.minX, y: place.maxY)
        context.scaleBy(x: 1, y: -1)
        context.interpolationQuality = .low
        context.draw(image, in: CGRect(origin: .zero, size: place.size))
        context.restoreGState()
    }

    /// Thousands of letters that never move, drawn once for each place and window size.
    private func backdropImage(columnWidth: CGFloat) -> CGImage? {
        let pixels = window?.backingScaleFactor ?? 2
        if let backdrop, backdrop.name == questFrame.backdropName, backdrop.columnWidth == columnWidth, backdrop.pixels == pixels {
            return backdrop.image
        }
        let still = questFrame.backdrop
        let size = CGSize(width: still.columns * columnWidth, height: still.rows * columnWidth * 2)
        guard let colors = CGColorSpace(name: CGColorSpace.sRGB), let context = CGContext(
            data: nil, width: Int((size.width * pixels).rounded(.up)), height: Int((size.height * pixels).rounded(.up)),
            bitsPerComponent: 8, bytesPerRow: 0, space: colors, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }
        // Counts downward, like the view does.
        context.scaleBy(x: pixels, y: pixels)
        context.translateBy(x: 0, y: size.height)
        context.scaleBy(x: 1, y: -1)
        context.setFillColor(CGColor.make(still.background))
        context.fill(CGRect(origin: .zero, size: size))
        paint(still, in: context, origin: .zero, columnWidth: columnWidth)
        guard let image = context.makeImage() else { return nil }
        backdrop = (questFrame.backdropName, columnWidth, pixels, image)
        return image
    }

    // MARK: Keyboard

    override var acceptsFirstResponder: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        timer.follow(window)
        // The window only hands over the keyboard once this view is fully in place.
        DispatchQueue.main.async { [weak self] in self?.takeKeyboard() }
    }

    private func takeKeyboard() { window?.makeFirstResponder(self) }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == KeyCode.h && !event.isARepeat { return office.arcade.goHome() }
        guard let key = KeyCode.keys[event.keyCode] else { return super.keyDown(with: event) }
        controls.press(key)
    }

    override func keyUp(with event: NSEvent) {
        if let key = KeyCode.keys[event.keyCode] { controls.release(key) }
    }

    override func flagsChanged(with event: NSEvent) {
        // While Command is down, macOS doesn't say when other keys are let go.
        if event.modifierFlags.contains(.command) { controls.releaseAll() }
        if event.modifierFlags.contains(.shift) { controls.press(.dash) } else { controls.release(.dash) }
    }

    /// Where keys sit, not what is printed on them, so the game also works on French or German keyboards.
    private enum KeyCode {
        static let h: UInt16 = 4
        static let keys: [UInt16: Controls.Key] = [
            13: .up, 126: .up, 1: .down, 125: .down, 0: .left, 123: .left, 2: .right, 124: .right,
            38: .shoot, 15: .reload, 49: .sword, 3: .fireball, 14: .lightning,
            // Return, Enter, Escape, Delete, I, and C, for the turn-based game.
            36: .confirm, 76: .confirm, 53: .back, 51: .back, 34: .bag, 8: .swap,
        ]
    }

    // MARK: Mouse

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect], owner: self))
    }

    override func resetCursorRects() { addCursorRect(bounds, cursor: isTurnBased ? .arrow : .crosshair) }

    override func mouseMoved(with event: NSEvent) { aim(at: event) }
    override func mouseDragged(with event: NSEvent) { aim(at: event) }

    override func mouseDown(with event: NSEvent) {
        // The first click after a pause only brings the game back.
        let isPlaying = window?.firstResponder === self
        takeKeyboard()
        aim(at: event)
        if isPlaying { controls.press(clickKey) }
    }

    override func mouseUp(with event: NSEvent) { controls.release(clickKey) }

    private var isTurnBased: Bool { office.arcade.mode == .turns }
    private var clickKey: Controls.Key { isTurnBased ? .click : .shoot }

    private func aim(at event: NSEvent) {
        let spot = convert(event.locationInWindow, from: nil), area = pictureArea
        controls.point(atColumn: (spot.x - area.minX) / columnWidth, row: (spot.y - area.minY) / (columnWidth * 2))
    }
}
