import AppKit
import BlobhausCore
import ImageIO

/// The pictures in the app's Resources/Art folder.
@MainActor
final class ArtLibrary {
    /// A picture's size, and the point in it that sits on its place on the stage.
    struct Frame: Decodable {
        let x: Double
        let y: Double
        let width: Double
        let height: Double
    }

    static let shared = ArtLibrary()

    private let folder = Bundle.main.resourceURL?.appendingPathComponent("Art")
    private let frames: [String: Frame]
    private var images: [String: CGImage] = [:]
    private var portraits: [String: CGImage] = [:]

    private init() {
        let manifest = folder.flatMap { try? Data(contentsOf: $0.appendingPathComponent("manifest.json")) }
        frames = manifest.flatMap { try? JSONDecoder().decode([String: Frame].self, from: $0) } ?? [:]
    }

    /// Nothing when the app was started without its Resources folder, such as with `swift run`.
    func picture(_ name: String) -> (frame: Frame, image: CGImage)? {
        guard let frame = frames[name], let image = image(name) else { return nil }
        return (frame, image)
    }

    /// A persona's face, cut close.
    func portrait(of persona: Persona) -> CGImage? {
        if let known = portraits[persona.look] { return known }
        let portrait = image("\(persona.look)-south")?.cropping(to: CGRect(x: 66, y: 20, width: 132, height: 132))
        portraits[persona.look] = portrait
        return portrait
    }

    private func image(_ name: String) -> CGImage? {
        if let known = images[name] { return known }
        guard let file = folder?.appendingPathComponent("\(name).png"),
              let source = CGImageSourceCreateWithURL(file as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        images[name] = image
        return image
    }
}
