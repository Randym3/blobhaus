import AppKit
import BlobhausCore
import SwiftUI

/// The world outside. Takes the keyboard and the mouse while it is on screen.
struct QuestView: NSViewRepresentable {
    let office: Office

    func makeNSView(context: Context) -> QuestPictureView { QuestPictureView(office: office) }

    func updateNSView(_ view: QuestPictureView, context: Context) {}
}

final class QuestPictureView: PictureView {
    private let office: Office
    private var controls = Controls()
    private lazy var timer = FrameTimer(framesPerSecond: 60) { [weak self] in self?.showNextFrame() }

    /// When a picture takes longer than this, only every other one is drawn. The game itself keeps its speed, and the Mac stays cool.
    private static let longestDrawing = 0.006
    private var drawingTime = 0.0
    private var skipsNext = false
    private var hadCrosshair = false

    init(office: Office) {
        self.office = office
        super.init(moment: office.arcade.painted(notice: nil))
    }

    private func showNextFrame() {
        office.advance()
        let hasKeyboard = window?.isKeyWindow == true && window?.firstResponder === self
        if !hasKeyboard { controls.releaseAll() }
        office.arcade.advance(controls, isPaused: !hasKeyboard)
        controls.forgetFreshPresses()

        if isFighting != hadCrosshair {
            hadCrosshair = isFighting
            window?.invalidateCursorRects(for: self)
        }
        // Menus, the map, and scenes are calm enough for half as many pictures.
        skipsNext = !skipsNext && (!isFighting || drawingTime > Self.longestDrawing)
        guard isOnScreen, !skipsNext else { return }
        let start = CACurrentMediaTime()
        moment = office.arcade.painted(notice: hasKeyboard ? office.callForYou : "Paused. Click here to play on.")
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
            38: .shoot, 15: .reload, 49: .strike, 3: .first, 14: .second, 12: .finale, 18: .potion,
            // Return, Enter, Escape, Delete, I, C, and N, for menus and the map.
            36: .confirm, 76: .confirm, 53: .back, 51: .back, 34: .bag, 8: .swap, 45: .notebook,
        ]
    }

    // MARK: Mouse

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect], owner: self))
    }

    override func resetCursorRects() { addCursorRect(bounds, cursor: isFighting ? .crosshair : .arrow) }

    override func mouseMoved(with event: NSEvent) { aim(at: event) }
    override func mouseDragged(with event: NSEvent) { aim(at: event) }

    override func mouseDown(with event: NSEvent) {
        // The first click after a pause only brings the game back.
        let isPlaying = window?.firstResponder === self
        takeKeyboard()
        aim(at: event)
        if isPlaying { controls.press(clickKey) }
    }

    override func mouseUp(with event: NSEvent) {
        // The fight can begin or end while the button is down.
        controls.release(.click)
        controls.release(.shoot)
    }

    private var isFighting: Bool { office.arcade.isFighting }
    private var clickKey: Controls.Key { isFighting ? .shoot : .click }

    private func aim(at event: NSEvent) {
        let spot = convert(event.locationInWindow, from: nil), area = pictureArea
        controls.point(atColumn: (spot.x - area.minX) / columnWidth, row: (spot.y - area.minY) / (columnWidth * 2))
    }
}
