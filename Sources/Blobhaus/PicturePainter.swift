import BlobhausCore
import CoreGraphics
import CoreText
import Metal
import QuartzCore

/// Draws pictures on the graphics chip. It stamps every character from a sheet that holds them all, in one go.
/// Web/painter.js does the same in a browser.
@MainActor
final class PicturePainter {
    static let pixelFormat = MTLPixelFormat.bgra8Unorm

    let device: MTLDevice
    private let line: MTLCommandQueue
    private let stampPage: MTLRenderPipelineState, stampLetters: MTLRenderPipelineState
    /// For the page, in exactly the size it is needed in.
    private var smallSheet: CharacterSheet?
    /// For words. They come in many sizes, so they share one big sheet that shrinks well.
    private let bigSheet: CharacterSheet

    private static let bigCell = (width: 64, height: 128, letter: 48)

    /// Nil on a Mac without a graphics chip that Metal knows, which no Mac with macOS 14 is.
    init?() {
        guard let device = MTLCreateSystemDefaultDevice(), let line = device.makeCommandQueue(),
              let library = try? device.makeLibrary(source: Self.program, options: nil),
              let stampPage = Self.stamp("placeOnPage", library, device), let stampLetters = Self.stamp("placeOnTop", library, device),
              let bigSheet = CharacterSheet(width: Self.bigCell.width, height: Self.bigCell.height, letterWidth: Self.bigCell.letter, shrinksWell: true, line: line)
        else { return nil }
        (self.device, self.line, self.stampPage, self.stampLetters, self.bigSheet) = (device, line, stampPage, stampLetters, bigSheet)
    }

    /// `area` is where the picture goes, in pixels.
    func paint(_ frame: PictureFrame, on page: CAMetalLayer, in area: CGRect) {
        let sheet = frame.sheet
        guard let small = smallSheet(for: sheet, in: area), let paper = page.nextDrawable(), let commands = line.makeCommandBuffer() else { return }
        let pass = MTLRenderPassDescriptor(), background = frame.background
        pass.colorAttachments[0].texture = paper.texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor = MTLClearColor(red: Double(background.red) / 255, green: Double(background.green) / 255, blue: Double(background.blue) / 255, alpha: 1)
        guard let pen = commands.makeRenderCommandEncoder(descriptor: pass) else { return }
        pen.setViewport(MTLViewport(originX: area.minX, originY: area.minY, width: area.width, height: area.height, znear: 0, zfar: 1))

        if let cells = device.makeBuffer(bytes: sheet.cells, length: sheet.cells.count * MemoryLayout<UInt32>.stride) {
            var grid = SIMD2(UInt32(sheet.columns), UInt32(sheet.rows))
            pen.setRenderPipelineState(stampPage)
            pen.setVertexBuffer(cells, offset: 0, index: 0)
            pen.setVertexBytes(&grid, length: MemoryLayout.size(ofValue: grid), index: 1)
            pen.setFragmentTexture(small.characters, index: 0)
            pen.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: sheet.cells.count)
        }
        let letters = frame.letters.map(Stamp.init)
        if !letters.isEmpty, let list = device.makeBuffer(bytes: letters, length: letters.count * MemoryLayout<Stamp>.stride) {
            // How much room a letter of size 1 has on the big sheet, as a share of the picture.
            let width = Float(Self.bigCell.width) / Float(Self.bigCell.letter), height = Float(Self.bigCell.height) / Float(Self.bigCell.letter) / 2
            var shape = SIMD4(width, height, Float(PictureFrame.columns), Float(PictureFrame.rows))
            pen.setRenderPipelineState(stampLetters)
            pen.setVertexBuffer(list, offset: 0, index: 0)
            pen.setVertexBytes(&shape, length: MemoryLayout.size(ofValue: shape), index: 1)
            pen.setFragmentTexture(bigSheet.characters, index: 0)
            pen.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: letters.count)
        }
        pen.endEncoding()
        commands.present(paper)
        commands.commit()
    }

    private func smallSheet(for sheet: Sheet, in area: CGRect) -> CharacterSheet? {
        let width = max(3, Int((area.width / Double(sheet.columns)).rounded())), height = max(4, Int((area.height / Double(sheet.rows)).rounded()))
        if let smallSheet, smallSheet.width == width, smallSheet.height == height { return smallSheet }
        smallSheet = CharacterSheet(width: width, height: height, letterWidth: width, shrinksWell: false, line: line)
        return smallSheet
    }

    /// A letter the way the program below reads it.
    private struct Stamp {
        let code: UInt32
        let x: Float, y: Float, size: Float, opacity: Float
        let color: UInt32

        init(_ letter: PictureFrame.Letter) {
            code = UInt32(letter.code)
            (x, y, size, opacity) = (Float(letter.x), Float(letter.y), Float(letter.size), Float(letter.opacity))
            color = UInt32(letter.color.red) << 16 | UInt32(letter.color.green) << 8 | UInt32(letter.color.blue)
        }
    }

    private static func stamp(_ place: String, _ library: MTLLibrary, _ device: MTLDevice) -> MTLRenderPipelineState? {
        let plan = MTLRenderPipelineDescriptor()
        plan.vertexFunction = library.makeFunction(name: place)
        plan.fragmentFunction = library.makeFunction(name: "ink")
        guard let paper = plan.colorAttachments[0] else { return nil }
        paper.pixelFormat = pixelFormat
        paper.isBlendingEnabled = true
        paper.sourceRGBBlendFactor = .sourceAlpha
        paper.destinationRGBBlendFactor = .oneMinusSourceAlpha
        paper.sourceAlphaBlendFactor = .zero
        paper.destinationAlphaBlendFactor = .one
        return try? device.makeRenderPipelineState(descriptor: plan)
    }

    /// Runs on the graphics chip. Every character is a rectangle of four corners.
    private static let program = """
    #include <metal_stdlib>
    using namespace metal;

    constant float2 sheet = float2(\(CharacterSheet.columns), \(CharacterSheet.rows));

    struct Corner {
        float4 place [[position]];
        float2 spot;
        float4 color [[flat]];
    };

    static float2 cornerOf(uint number) { return float2(number & 1, number >> 1); }

    static float2 spotOf(int character, float2 corner) {
        return (float2(character % \(CharacterSheet.columns), character / \(CharacterSheet.columns)) + corner) / sheet;
    }

    static float4 onScreen(float2 share) { return float4(share.x * 2 - 1, 1 - share.y * 2, 0, 1); }

    static float3 colorOf(uint number) { return float3((number >> 16) & 255, (number >> 8) & 255, number & 255) / 255; }

    // Characters of the page. Where one goes follows from its number.
    vertex Corner placeOnPage(uint number [[vertex_id]], uint which [[instance_id]], constant uint *cells [[buffer(0)]], constant uint2 &grid [[buffer(1)]]) {
        float2 corner = cornerOf(number);
        uint cell = cells[which];
        int character = int(cell >> 24) - \(CharacterSheet.first);
        Corner result;
        result.place = character <= 0 ? float4(2, 2, 0, 1) : onScreen((float2(which % grid.x, which / grid.x) + corner) / float2(grid));
        result.spot = spotOf(max(character, 0), corner);
        result.color = float4(colorOf(cell), 1);
        return result;
    }

    struct Stamp { uint code; float x, y, size, opacity; uint color; };

    // Letters on top can be anywhere and have any size.
    vertex Corner placeOnTop(uint number [[vertex_id]], uint which [[instance_id]], constant Stamp *letters [[buffer(0)]], constant float4 &shape [[buffer(1)]]) {
        float2 corner = cornerOf(number);
        Stamp letter = letters[which];
        Corner result;
        result.place = onScreen((float2(letter.x, letter.y) + (corner - 0.5) * shape.xy * letter.size) / shape.zw);
        result.spot = spotOf(int(letter.code) - \(CharacterSheet.first), corner);
        result.color = float4(colorOf(letter.color), letter.opacity);
        return result;
    }

    fragment float4 ink(Corner corner [[stage_in]], texture2d<float> characters [[texture(0)]]) {
        constexpr sampler smooth(filter::linear, mip_filter::linear, address::clamp_to_edge);
        return float4(corner.color.rgb, corner.color.a * characters.sample(smooth, corner.spot).r);
    }
    """
}
