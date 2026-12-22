/// Every blob is the same drawing in a different color. Only the pose changes.
enum BlobArt {
    enum Pose: Sendable {
        case standing, walking, typing, reading, chatting, asking, sleeping, sweeping
    }

    static let height = 4
    private static let middle = 4

    static func paint(_ blob: Blob, pose: Pose, clock: Double, on canvas: inout AsciiCanvas) {
        let beat = Int(clock * 5) + blob.persona.name.count * 7
        let column = blob.position.cell.column - middle
        let row = blob.position.cell.row - height + 1
        let isSquished = (pose == .walking || pose == .sweeping) && beat % 2 == 0
        let eyes = eyes(for: pose, facesLeft: blob.facesLeft, isBlinking: beat % 19 == 0)
        let mouth = mouth(for: pose, beat: beat)

        canvas.stamp(
            body(eyes: eyes, mouth: mouth, isSquished: isSquished, color: blob.persona.color),
            column: column, row: row
        )
        if pose == .reading { canvas.stamp(book, column: column + 1, row: row + 3) }
        if pose == .sweeping {
            let side = blob.facesLeft ? column - 4 : column + 9
            canvas.stamp(broom(leansLeft: beat % 2 == 0), column: side, row: row + 1)
        }
    }

    private static func body(eyes: String, mouth: String, isSquished: Bool, color: Ink) -> Drawing {
        let colors: [Character: Ink] = ["e": .chalk, "m": .chalk, "s": color.dimmed(to: 0.6)]
        if isSquished {
            return Drawing("""

             .-----.
            ( \(eyes) )
            (_._\(mouth)_.:)
            """, paint: """

             bbbbbbb
            bbeeeeebb
            bbbbmbbsb
            """, base: color, colors: colors)
        }
        return Drawing("""
          .---.
         /\(eyes)\\
        (   \(mouth)  :)
        `-.___.-'
        """, paint: """
          bbbbb
         beeeeeb
        bbbbmbbsb
        """, base: color, colors: colors)
    }

    private static func eyes(for pose: Pose, facesLeft: Bool, isBlinking: Bool) -> String {
        let eye = pose == .sleeping || isBlinking ? "-" : (pose == .asking ? "O" : "o")
        switch pose {
        case .walking, .sweeping: return facesLeft ? "\(eye) \(eye)  " : "  \(eye) \(eye)"
        case .typing: return "  \(eye) \(eye)"
        case .standing, .reading, .chatting, .asking, .sleeping: return " \(eye) \(eye) "
        }
    }

    private static func mouth(for pose: Pose, beat: Int) -> String {
        switch pose {
        case .standing, .walking: return "u"
        case .typing, .reading: return "-"
        case .chatting: return beat / 2 % 2 == 0 ? "o" : "-"
        case .asking: return "o"
        case .sleeping: return "."
        case .sweeping: return "w"
        }
    }

    private static let book = Drawing("[==|==]", base: .chalk)

    private static func broom(leansLeft: Bool) -> Drawing {
        let art = leansLeft ? """
          /
         /
        ###
        """ : """
        \\
         \\
         ###
        """
        let paint = """
        wwww
        wwww
        bbbb
        """
        return Drawing(art, paint: paint, base: .coffee, colors: ["w": .wood])
    }
}
