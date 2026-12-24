/// Mochi up close, for the app icon.
public enum AppIcon {
    public static func painted() -> Picture {
        let tone = Tone.of(.night)
        var brush = Brush(columns: 32, rows: 16, tone: tone, zoom: 1.45)
        brush.glow(x: 10, y: 5.5, radius: 13, Ink(0x5A6AA8), 0.5)
        var art = GunslingerArt(
            look: .hero(tone), position: Position(x: 9, y: 9), velocity: .still, turn: Heading(0.4, 1), aim: Heading(1, -0.05), clock: 1
        )
        art.raise = 1
        art.paint(with: &brush)
        return brush.picture
    }
}
