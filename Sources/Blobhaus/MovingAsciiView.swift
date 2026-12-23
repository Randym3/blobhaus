import AppKit
import BlobhausCore

/// Shows a new canvas many times a second.
class MovingAsciiView: AsciiView {
    private let framesPerSecond: Double
    private var timer: Timer?

    init(framesPerSecond: Double, canvas: AsciiCanvas) {
        self.framesPerSecond = framesPerSecond
        super.init(canvas: canvas, backdrop: Palette.of(.night).backdrop)
    }

    /// Nil leaves the screen as it is.
    func nextCanvas() -> AsciiCanvas? { nil }

    /// Covered or minimized windows don't need pictures.
    var isOnScreen: Bool { window?.occlusionState.contains(.visible) ?? false }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        timer?.invalidate()
        timer = nil
        guard window != nil else { return }
        let timer = Timer(timeInterval: 1 / framesPerSecond, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.showNextCanvas() }
        }
        timer.tolerance = 0.1 / framesPerSecond
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func showNextCanvas() {
        if let next = nextCanvas() { canvas = next }
    }
}
