/// Mochi up close, for the app icon.
public enum AppIcon {
    public static func painted() -> AsciiCanvas {
        let palette = Palette.of(.night)
        var canvas = AsciiCanvas(columns: 32, rows: 16, background: palette.floor)
        canvas.shine(palette.signTail, strength: 0.7, column: 16, row: 8, radius: 24)
        Ball(color: Persona.cast[0].color, halfWidth: 12, height: 12).paint(on: &canvas, column: 16, bottomRow: 13)
        for left in [11, 19] {
            for column in left...(left + 1) {
                for row in 7...8 { canvas.put(" ", .black, on: Ink(0x14101F), column: column, row: row) }
            }
            canvas.put("'", .white, on: Ink(0x14101F), column: left, row: 7)
        }
        return canvas
    }
}
