import AppKit
import BlobhausCore
import SwiftUI

/// Puts the room on screen as big as the window allows.
struct RoomView: NSViewRepresentable {
    let office: Office
    let options: StageOptions

    func makeNSView(context: Context) -> StageView { StageView(office: office) }
    func updateNSView(_ view: StageView, context: Context) { view.options = options }
}

/// Shows each frame with Core Animation layers, so the graphics chip does the work.
final class StageView: NSView {
    private static let framesPerSecond: TimeInterval = 60

    var options = StageOptions()
    private let office: Office
    private let art = ArtLibrary.shared
    private let stage = CALayer()
    private var pictureLayers: [CALayer] = []
    private var captionLayers: [CaptionLayer] = []
    private var timer: Timer?

    init(office: Office) {
        self.office = office
        super.init(frame: .zero)
        wantsLayer = true
        layer?.masksToBounds = true
        stage.bounds = CGRect(x: 0, y: 0, width: StageScene.width, height: StageScene.height)
        layer?.addSublayer(stage)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("StageView is only made in code") }

    /// The stage counts down from the top, like the scene does.
    override var isFlipped: Bool { true }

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
        let scene = office.nextFrame(options)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer?.backgroundColor = .make(.backdrop(options.lighting))
        fitStage()
        show(scene.pictures)
        show(scene.captions)
        CATransaction.commit()
    }

    private var zoom: CGFloat { min(bounds.width / StageScene.width, bounds.height / StageScene.height) }

    private func fitStage() {
        stage.position = CGPoint(x: bounds.midX, y: bounds.midY)
        stage.setAffineTransform(CGAffineTransform(scaleX: zoom, y: zoom))
    }

    private func show(_ pictures: [Picture]) {
        while pictureLayers.count < pictures.count {
            let layer = CALayer()
            layer.zPosition = CGFloat(pictureLayers.count)
            stage.addSublayer(layer)
            pictureLayers.append(layer)
        }
        for (index, layer) in pictureLayers.enumerated() {
            let picture = index < pictures.count ? pictures[index] : nil
            guard let picture, let (frame, image) = art.picture(picture.name) else {
                layer.isHidden = true
                continue
            }
            layer.isHidden = false
            layer.contents = image
            layer.opacity = Float(picture.opacity)
            layer.frame = CGRect(
                x: picture.place.x - frame.x * picture.stretch.across,
                y: picture.place.y - frame.y * picture.stretch.up,
                width: frame.width * picture.stretch.across,
                height: frame.height * picture.stretch.up
            )
        }
    }

    private func show(_ captions: [Caption]) {
        while captionLayers.count < captions.count {
            let layer = CaptionLayer()
            layer.zPosition = 10_000 + CGFloat(captionLayers.count)
            stage.addSublayer(layer)
            captionLayers.append(layer)
        }
        let sharpness = (window?.backingScaleFactor ?? 2) * max(zoom, 1)
        for (index, layer) in captionLayers.enumerated() {
            layer.isHidden = index >= captions.count
            if index < captions.count { layer.show(captions[index], sharpness: sharpness) }
        }
    }
}
