import AppKit

/// Calls back many times a second for as long as its view is in a window.
@MainActor
final class FrameTimer {
    private let framesPerSecond: Double
    private let showNextFrame: @MainActor () -> Void
    private var timer: Timer?

    init(framesPerSecond: Double, showNextFrame: @escaping @MainActor () -> Void) {
        self.framesPerSecond = framesPerSecond
        self.showNextFrame = showNextFrame
    }

    /// Call this whenever the view moves to a window or out of one.
    func follow(_ window: NSWindow?) {
        timer?.invalidate()
        timer = nil
        guard window != nil else { return }
        let timer = Timer(timeInterval: 1 / framesPerSecond, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.showNextFrame() }
        }
        timer.tolerance = 0.1 / framesPerSecond
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }
}

extension NSView {
    /// Covered or minimized windows don't need pictures.
    var isOnScreen: Bool { window?.occlusionState.contains(.visible) ?? false }
}
