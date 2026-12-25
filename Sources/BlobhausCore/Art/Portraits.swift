import Foundation

/// One figure up close, without a world around it.
private func portrait(_ add: (inout Diorama) -> Void, columns: Int, rows: Int, height: Double) -> PictureFrame {
    let distance = height * 2.6
    var world = Diorama(eye: Eye(at: Vector(0, Float(height * 0.62), Float(distance)), lookingDown: 0.06, spread: height / distance * 0.98))
    world.haze = .zero
    world.moonlight = 1
    world.dusk = 0.24
    add(&world)
    return Pen(on: world.printed(columns: columns, rows: rows)).frame
}

extension Enemy {
    /// For the enemy list.
    public func portrait() -> PictureFrame {
        BlobhausCore.portrait({ $0.add(EnemyModels(clock: 0.4).model(of: self), at: .zero, facing: Heading(0.25, 1)) }, columns: 72, rows: 24, height: isBoss ? 25 : 13)
    }
}

/// Mochi up close, for the app icon.
public enum AppIcon {
    public static func painted() -> PictureFrame {
        portrait({ HeroFigure(heroClass: nil, clock: 1).add(to: &$0, at: .zero, facing: Heading(0.25, 1)) }, columns: 66, rows: 22, height: 11)
    }
}
