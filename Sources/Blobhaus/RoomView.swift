import BlobhausCore
import SwiftUI

/// The office and everyone in it.
struct RoomView: NSViewRepresentable {
    let office: Office
    let options: RoomOptions

    func makeNSView(context: Context) -> RoomCanvasView { RoomCanvasView(office: office, options: options) }

    func updateNSView(_ view: RoomCanvasView, context: Context) {
        view.options = options
        view.backdrop = Palette.of(options.lighting).backdrop
    }
}

final class RoomCanvasView: MovingAsciiView {
    var options: RoomOptions
    private let office: Office

    init(office: Office, options: RoomOptions) {
        self.office = office
        self.options = options
        super.init(framesPerSecond: 15, canvas: office.painted(options))
    }

    override func nextCanvas() -> AsciiCanvas? {
        office.advance()
        return isOnScreen ? office.painted(options) : nil
    }
}
