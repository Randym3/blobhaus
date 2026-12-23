/// Mochi up close, for the app icon.
public enum AppIcon {
    public static func painted() -> Picture {
        let tone = Tone.of(.night)
        var brush = Brush(columns: 32, rows: 16, tone: tone, zoom: 1.7)
        GunslingerArt(
            look: .hero(tone), position: Position(x: 9.4, y: 8.6), velocity: .still, turn: Heading(0.2, 1), aim: Heading(1, 0.4), clock: 1
        ).paint(with: &brush)
        return brush.picture
    }
}
