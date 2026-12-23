import Foundation

/// Every blob is the same shaded ball with two eyes. Only the color, the pose, and the squash change.
struct BlobArt {
    enum Pose: Sendable {
        case standing, walking, typing, reading, chatting, sleeping, sweeping
    }

    static let height = 6

    let persona: Persona
    let position: Position
    let facesLeft: Bool
    let pose: Pose
    let clock: Double
    let palette: Palette

    func paint(on canvas: inout AsciiCanvas) {
        let feet = position.cell
        canvas.darken(to: palette.shadow, columns: (feet.column - 3)...(feet.column + 3), row: feet.row + (isHopping ? 1 : 0))
        let ball = Ball(color: persona.color, halfWidth: isSquished ? 6.4 : 5.7, height: isSquished ? Self.height - 1 : Self.height)
        let bottom = feet.row - (isHopping ? 1 : 0)
        ball.paint(on: &canvas, column: feet.column, bottomRow: bottom)
        paintEyes(on: &canvas, column: feet.column, row: bottom - 2)
        if pose == .reading { canvas.stamp(book, column: feet.column - 4, row: feet.row) }
        if pose == .sweeping { canvas.stamp(broom, column: feet.column + (facesLeft ? -10 : 6), row: feet.row - 3) }
    }

    private func paintEyes(on canvas: inout AsciiCanvas, column: Int, row: Int) {
        let gaze: Int
        switch pose {
        case .walking, .sweeping: gaze = facesLeft ? -2 : 2
        case .typing: gaze = 2
        case .standing, .reading, .chatting, .sleeping: gaze = 0
        }
        let pupil = Ink(0x14101F)
        for side in [-2, 2] {
            let eye = column + gaze + side
            if pose == .sleeping || isBlinking {
                canvas.put(pose == .sleeping ? "u" : "-", pupil, column: eye, row: row)
            } else {
                canvas.put("'", .white, on: pupil, column: eye, row: row - 1)
                canvas.put(" ", pupil, on: pupil, column: eye, row: row)
            }
        }
    }

    /// Blobs move out of step, because each counts from its own name.
    private var beat: Int { Int(clock * 6) + persona.name.count * 7 }
    private var isMoving: Bool { pose == .walking || pose == .sweeping }
    private var isSquished: Bool { (isMoving && beat % 3 == 0) || (pose == .sleeping && beat / 6 % 2 == 0) }
    private var isHopping: Bool { isMoving && beat % 3 == 1 }
    private var isBlinking: Bool { beat % 23 == 0 }

    private var book: Drawing {
        Drawing("[===|===]", base: .init(ink: palette.paper, fill: palette.paperFill))
    }

    private var broom: Drawing {
        let art = beat % 2 == 0 ? """
           /
          /
         /
        ###
        """ : """
        \\
         \\
          \\
          ###
        """
        let paint = """
        wwwww
        wwwww
        wwwww
        """
        return Drawing(art, paint: paint, base: .init(ink: palette.alarm, fill: palette.potFill), colors: ["w": .init(ink: palette.wood)])
    }
}

/// A round ball lit from the top left, shaded with characters and with color.
struct Ball {
    let color: Ink
    /// In columns.
    let halfWidth: Double
    /// In rows.
    let height: Int

    private static let shades = Array("@%#*+=-:. ")

    func paint(on canvas: inout AsciiCanvas, column: Int, bottomRow: Int) {
        let reach = Int(halfWidth.rounded(.up))
        for row in 0..<height {
            let down = (Double(row) + 0.5) / Double(height) * 2 - 1
            let edge = (1 - down * down).squareRoot() * halfWidth
            for across in -reach...reach where Double(abs(across)) <= edge + 0.9 {
                let place = (column: column + across, row: bottomRow - height + 1 + row)
                if Double(abs(across)) <= edge {
                    let shade = shade(across: Double(across) / halfWidth, down: down)
                    canvas.put(character(for: shade), ink(for: shade + 0.22), on: ink(for: shade), column: place.column, row: place.row)
                } else {
                    let rim = down < 0 ? (across < 0 ? "," : ".") : (across < 0 ? "`" : "'")
                    canvas.put(Character(rim), ink(for: down < 0 ? 0.7 : 0.3), column: place.column, row: place.row)
                }
            }
        }
    }

    /// From 0 in the dark to 1 in full light.
    private func shade(across: Double, down: Double) -> Double {
        let toward = max(0, 1 - across * across - down * down).squareRoot()
        return min(1, max(0, 0.42 - 0.3 * across - 0.42 * down + 0.26 * toward))
    }

    private func character(for shade: Double) -> Character {
        Self.shades[min(Self.shades.count - 1, Int(shade * Double(Self.shades.count)))]
    }

    /// Dark sides are deep instead of gray, and the lightest spot turns nearly white.
    private func ink(for shade: Double) -> Ink {
        if shade > 0.72 { return color.mixed(with: .white, (shade - 0.72) * 1.6) }
        return color.mixed(with: Ink(0x24124A), (0.72 - shade) * 0.85)
    }
}
