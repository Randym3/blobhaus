import AppKit
import BlobhausCore
import SwiftUI

/// The world outside. Takes the keyboard while it is on screen.
struct QuestView: NSViewRepresentable {
    let office: Office
    let lighting: Lighting

    func makeNSView(context: Context) -> QuestCanvasView { QuestCanvasView(office: office, lighting: lighting) }

    func updateNSView(_ view: QuestCanvasView, context: Context) {
        view.lighting = lighting
        view.backdrop = Palette.of(lighting).backdrop
    }
}

final class QuestCanvasView: MovingAsciiView {
    var lighting: Lighting
    private let office: Office
    private var controls = Controls()

    init(office: Office, lighting: Lighting) {
        self.office = office
        self.lighting = lighting
        super.init(framesPerSecond: 30, canvas: office.arcade.painted(lighting, notice: nil))
    }

    override func nextCanvas() -> AsciiCanvas? {
        office.advance()
        let hasKeyboard = window?.isKeyWindow == true && window?.firstResponder === self
        if !hasKeyboard { controls.releaseAll() }
        office.arcade.advance(controls, isPaused: !hasKeyboard)
        guard isOnScreen else { return nil }
        return office.arcade.painted(lighting, notice: hasKeyboard ? office.callForYou : "Paused. Click here to play on.")
    }

    // MARK: Keyboard

    override var acceptsFirstResponder: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        // The window only hands over the keyboard once this view is fully in place.
        DispatchQueue.main.async { [weak self] in self?.takeKeyboard() }
    }

    override func mouseDown(with event: NSEvent) { takeKeyboard() }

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
            49: .sword, 3: .fireball, 14: .lightning,
        ]
    }
}
