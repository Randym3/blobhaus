import BlobhausCore
import CoreText
import SwiftUI

/// A small picture that doesn't move, such as a portrait. It is drawn once, so it doesn't need the graphics chip.
struct StillPictureView: View {
    let picture: PictureFrame

    var body: some View {
        Canvas { context, size in
            context.withCGContext { paint(on: $0, size: size) }
        }
        .background(Color(cgColor: .make(picture.background)))
    }

    private func paint(on context: CGContext, size: CGSize) {
        let column = min(size.width / PictureFrame.columns, size.height / (PictureFrame.rows * 2))
        let area = CGSize(width: column * PictureFrame.columns, height: column * 2 * PictureFrame.rows)
        let sheet = picture.sheet, width = area.width / Double(sheet.columns), height = area.height / Double(sheet.rows)
        let letters = LetterSet(width: width)
        // The canvas counts downward and letters count upward.
        context.translateBy(x: (size.width - area.width) / 2, y: (size.height + area.height) / 2)
        context.scaleBy(x: 1, y: -1)
        context.textMatrix = .identity
        for (index, cell) in sheet.cells.enumerated() {
            guard var glyph = letters.glyph(for: UInt8(cell >> 24)) else { continue }
            var place = CGPoint(x: Double(index % sheet.columns) * width, y: area.height - (Double(index / sheet.columns) + 0.5) * height - letters.halfCapital)
            context.setFillColor(CGColor.make(Ink(cell & 0xFFFFFF)))
            CTFontDrawGlyphs(letters.font, &glyph, &place, 1, context)
        }
    }
}
