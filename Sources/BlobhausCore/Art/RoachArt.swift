enum RoachArt {
    static func paint(_ roach: Roach, clock: Double, on canvas: inout AsciiCanvas) {
        let cell = roach.position.cell
        canvas.stamp(drawing(of: roach, clock: clock), column: cell.column - 3, row: cell.row - 2)
    }

    private static func drawing(of roach: Roach, clock: Double) -> Drawing {
        let isScurrying = roach.position != roach.target
        let step = isScurrying ? Int(clock * 12) % 2 : 0
        let colors: [Character: Ink] = ["l": .roachLegs]
        switch roach.state {
        case .squashed:
            return Drawing("""
            \\ ' /
            - * -
            / , \\
            """, base: .splat)
        case .cornered:
            return Drawing("""
             \(step == 0 ? "\\|/" : "/|\\")
            (xx#)
             '''
            """, paint: """
             lll
            """, base: .roach, colors: colors)
        case .loose:
            let legs = step == 0 ? "/|\\" : "\\|/"
            let kick = step == 0 ? "\\|/" : "/|\\"
            return Drawing(roach.facesLeft ? """
            \\ \(legs)
             @###)
            / \(kick)
            """ : """
             \(legs) /
            (###@
             \(kick) \\
            """, paint: """
            llllll
            bbbbbb
            llllll
            """, base: .roach, colors: colors)
        }
    }
}
