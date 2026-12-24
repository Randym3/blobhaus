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

final class QuestPictureView: MovingPictureView {
    var lighting: Lighting
    private let office: Office
    private var controls = Controls()
    private lazy var timer = FrameTimer(framesPerSecond: 60) { [weak self] in self?.showNextFrame() }

    /// A slow Mac draws every other picture. The game itself keeps its speed.
    private static let longestDrawing = 0.011
    private var drawingTime = 0.0
    private var skipsNext = false

    init(office: Office, lighting: Lighting) {
        self.office = office
        self.lighting = lighting
        super.init(moment: office.arcade.painted(lighting, notice: nil))
    }

    private func showNextFrame() {
        office.advance()
        let hasKeyboard = window?.isKeyWindow == true && window?.firstResponder === self
        if !hasKeyboard { controls.releaseAll() }
        office.arcade.advance(controls, isPaused: !hasKeyboard)
        controls.forgetFreshPresses()

        skipsNext = !skipsNext && drawingTime > Self.longestDrawing
        guard isOnScreen, !skipsNext else { return }
        moment = office.arcade.painted(lighting, notice: hasKeyboard ? office.callForYou : "Paused. Click here to play on.")
    }

    override func draw(_ dirtyRect: NSRect) {
        let start = CACurrentMediaTime()
        super.draw(dirtyRect)
        // An average, so one hiccup doesn't change anything.
        drawingTime += (CACurrentMediaTime() - start - drawingTime) * 0.05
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
            // Return, Enter, Escape, Delete, I, C, and N, for the turn-based game.
            36: .confirm, 76: .confirm, 53: .back, 51: .back, 34: .bag, 8: .swap, 45: .notebook,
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
