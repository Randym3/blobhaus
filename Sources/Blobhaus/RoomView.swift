import AppKit
import BlobhausCore
import SwiftUI

/// The office and everyone in it.
struct RoomView: NSViewRepresentable {
    let office: Office
    let options: RoomOptions

    func makeNSView(context: Context) -> RoomCanvasView { RoomCanvasView(office: office, options: options) }

    func updateNSView(_ view: RoomCanvasView, context: Context) { view.options = options }
}

final class RoomCanvasView: AsciiView {
    var options: RoomOptions
    private let office: Office
    private lazy var timer = FrameTimer(framesPerSecond: 15) { [weak self] in self?.showNextFrame() }

    init(office: Office, options: RoomOptions) {
        self.office = office
        self.options = options
        super.init(canvas: office.painted(options))
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        timer.follow(window)
    }

    private func showNextFrame() {
        office.advance()
        if isOnScreen { canvas = office.painted(options) }
    }
}
