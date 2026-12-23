/// Every blob is the same round outline with two eyes. Only the color, the pose, and the squash change.
struct BlobArt {
    enum Pose: Sendable {
        case standing, walking, typing, reading, chatting, sleeping, sweeping
    }

    static let height = 5
    private static let middle = 6

    let persona: Persona
    let position: Position
    let facesLeft: Bool
    let pose: Pose
    let clock: Double
    let palette: Palette

    func paint(on canvas: inout AsciiCanvas) {
        let feet = position.cell
        let body = isSquished ? squished : round
        let bottom = feet.row - (isHopping ? 1 : 0)
        canvas.stamp(body, column: feet.column - Self.middle, row: bottom - body.height + 1)
        if pose == .reading { canvas.stamp(book, column: feet.column - 4, row: feet.row) }
        if pose == .sweeping { canvas.stamp(broom, column: feet.column + (facesLeft ? -11 : 7), row: feet.row - 3) }
    }

    private var round: Drawing {
        outline("""
            .---.
          .'     '.
         ( \(eyes) )
          '.     .'
            '---'
        """, eyeRow: "   eeeeeee")
    }

    private var squished: Drawing {
        outline("""
           .-----.
         .'       '.
        (  \(eyes)  )
         '-._____.-'
        """, eyeRow: "   eeeeeee")
    }

    private func outline(_ art: String, eyeRow: String) -> Drawing {
        Drawing(art, paint: "\n\n" + eyeRow, base: palette.blob(persona), colors: ["e": palette.strong])
    }

    /// Seven characters wide, so the blob can look to either side.
    private var eyes: String {
        let eye = pose == .sleeping || isBlinking ? "-" : "o"
        switch pose {
        case .walking, .sweeping: return facesLeft ? "\(eye)  \(eye)   " : "   \(eye)  \(eye)"
        case .typing: return "   \(eye)  \(eye)"
        case .standing, .reading, .chatting, .sleeping: return " \(eye)   \(eye) "
        }
    }

    /// Blobs move out of step, because each counts from its own name.
    private var beat: Int { Int(clock * 6) + persona.name.count * 7 }
    private var isMoving: Bool { pose == .walking || pose == .sweeping }
    private var isSquished: Bool { (isMoving && beat % 3 == 0) || (pose == .sleeping && beat / 6 % 2 == 0) }
    private var isHopping: Bool { isMoving && beat % 3 == 1 }
    private var isBlinking: Bool { beat % 23 == 0 }

    private var book: Drawing { Drawing("[===|===]", base: palette.strong) }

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
        return Drawing(art, base: palette.line)
    }
}
