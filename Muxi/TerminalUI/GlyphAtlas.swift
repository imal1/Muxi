import CoreGraphics
import CoreText
import Foundation
import Metal
import UIKit

/// Dynamic GPU texture atlas packing CoreText-rasterized monochrome glyphs and
/// full-color emoji/graphemes into a single `MTLTexture` for instanced Metal drawing.
@MainActor
final class GlyphAtlas {
    struct Key: Hashable {
        var text: String
        var bold: Bool
        var italic: Bool
    }

    struct Entry {
        var uvRect: SIMD4<Float>
        var sizePoints: CGSize
        var isColor: Bool
    }

    private let device: MTLDevice
    private(set) var texture: MTLTexture
    private var atlasWidth: Int
    private var atlasHeight: Int
    private var scale: CGFloat
    private var regularFont: UIFont
    private var boldFont: UIFont
    private var italicFont: UIFont
    private var boldItalicFont: UIFont
    private var cellSize: CGSize

    private var entries: [Key: Entry] = [:]
    private var cursorX = 1
    private var cursorY = 1
    private var shelfHeight = 0

    init?(
        device: MTLDevice,
        regularFont: UIFont,
        boldFont: UIFont,
        cellSize: CGSize,
        scale: CGFloat,
        initialSize: Int = 1024
    ) {
        self.device = device
        self.atlasWidth = initialSize
        self.atlasHeight = initialSize
        self.scale = max(scale, 1)
        self.regularFont = regularFont
        self.boldFont = boldFont
        self.italicFont = Self.italicVariant(of: regularFont)
        self.boldItalicFont = Self.italicVariant(of: boldFont)
        self.cellSize = cellSize

        guard let tex = Self.makeTexture(device: device, width: initialSize, height: initialSize) else {
            return nil
        }
        self.texture = tex
    }

    func reconfigure(regularFont: UIFont, boldFont: UIFont, cellSize: CGSize, scale: CGFloat) {
        let clampedScale = max(scale, 1)
        if self.regularFont == regularFont,
           self.boldFont == boldFont,
           self.cellSize == cellSize,
           self.scale == clampedScale {
            return
        }
        self.regularFont = regularFont
        self.boldFont = boldFont
        self.italicFont = Self.italicVariant(of: regularFont)
        self.boldItalicFont = Self.italicVariant(of: boldFont)
        self.cellSize = cellSize
        self.scale = clampedScale
        reset()
    }

    func reset() {
        entries.removeAll(keepingCapacity: true)
        cursorX = 1
        cursorY = 1
        shelfHeight = 0
        if let cleared = Self.makeTexture(device: device, width: atlasWidth, height: atlasHeight) {
            texture = cleared
        }
    }

    func entry(for text: String, bold: Bool, italic: Bool, cellSpan: Int = 1) -> Entry? {
        let key = Key(text: text, bold: bold, italic: italic)
        if let cached = entries[key] {
            return cached
        }
        guard let rasterized = rasterize(text: text, bold: bold, italic: italic, cellSpan: cellSpan) else {
            return nil
        }
        entries[key] = rasterized
        return rasterized
    }

    private func rasterize(text: String, bold: Bool, italic: Bool, cellSpan: Int) -> Entry? {
        let widthPoints = max(cellSize.width * CGFloat(max(cellSpan, 1)), 1)
        let heightPoints = max(cellSize.height, 1)
        let pixelWidth = max(Int(ceil(widthPoints * scale)), 1)
        let pixelHeight = max(Int(ceil(heightPoints * scale)), 1)

        if cursorX + pixelWidth + 1 > atlasWidth {
            cursorX = 1
            cursorY += shelfHeight + 1
            shelfHeight = 0
        }
        if cursorY + pixelHeight + 1 > atlasHeight {
            let nextSize = min(atlasWidth * 2, 4096)
            if nextSize > atlasWidth,
               let grown = Self.makeTexture(device: device, width: nextSize, height: nextSize) {
                atlasWidth = nextSize
                atlasHeight = nextSize
                texture = grown
                entries.removeAll(keepingCapacity: true)
                cursorX = 1
                cursorY = 1
                shelfHeight = 0
            } else {
                reset()
            }
        }

        let bytesPerRow = pixelWidth * 4
        var pixels = [UInt8](repeating: 0, count: bytesPerRow * pixelHeight)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue

        guard let context = CGContext(
            data: &pixels,
            width: pixelWidth,
            height: pixelHeight,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else {
            return nil
        }

        let chosenFont = font(bold: bold, italic: italic)
        let isColor = Self.containsColorEmoji(text)

        context.setShouldAntialias(true)
        context.setAllowsAntialiasing(true)
        context.setShouldSmoothFonts(false)
        context.scaleBy(x: scale, y: scale)

        // Flip to UIKit coordinates so CTLine / NSString drawing matches exact cell metrics.
        context.translateBy(x: 0, y: heightPoints)
        context.scaleBy(x: 1, y: -1)

        let attributes: [NSAttributedString.Key: Any] = [
            .font: chosenFont,
            .foregroundColor: UIColor.white
        ]
        let attrString = NSAttributedString(string: text, attributes: attributes)
        let line = CTLineCreateWithAttributedString(attrString)

        // CoreText draws with y-up; position baseline inside the cell matching UIKit's ascender.
        context.saveGState()
        context.textMatrix = .identity
        context.translateBy(x: 0, y: heightPoints)
        context.scaleBy(x: 1, y: -1)
        let baselineY = max(0, heightPoints - chosenFont.ascender)
        context.textPosition = CGPoint(x: 0, y: baselineY)
        CTLineDraw(line, context)
        context.restoreGState()

        let region = MTLRegionMake2D(cursorX, cursorY, pixelWidth, pixelHeight)
        pixels.withUnsafeBytes { raw in
            guard let base = raw.baseAddress else { return }
            texture.replace(region: region, mipmapLevel: 0, withBytes: base, bytesPerRow: bytesPerRow)
        }

        let u0 = Float(cursorX) / Float(atlasWidth)
        let v0 = Float(cursorY) / Float(atlasHeight)
        let uW = Float(pixelWidth) / Float(atlasWidth)
        let vH = Float(pixelHeight) / Float(atlasHeight)

        cursorX += pixelWidth + 1
        shelfHeight = max(shelfHeight, pixelHeight)

        return Entry(
            uvRect: SIMD4<Float>(u0, v0, uW, vH),
            sizePoints: CGSize(width: widthPoints, height: heightPoints),
            isColor: isColor
        )
    }

    private func font(bold: Bool, italic: Bool) -> UIFont {
        switch (bold, italic) {
        case (false, false): return regularFont
        case (true, false): return boldFont
        case (false, true): return italicFont
        case (true, true): return boldItalicFont
        }
    }

    private static func italicVariant(of font: UIFont) -> UIFont {
        var traits = font.fontDescriptor.symbolicTraits
        traits.insert(.traitItalic)
        if let descriptor = font.fontDescriptor.withSymbolicTraits(traits) {
            return UIFont(descriptor: descriptor, size: font.pointSize)
        }
        return font
    }

    private static func containsColorEmoji(_ text: String) -> Bool {
        for scalar in text.unicodeScalars {
            if scalar.properties.isEmojiPresentation || scalar.value == 0xFE0F {
                return true
            }
        }
        return false
    }

    private static func makeTexture(device: MTLDevice, width: Int, height: Int) -> MTLTexture? {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm,
            width: width,
            height: height,
            mipmapped: false
        )
        descriptor.usage = [.shaderRead]
        descriptor.storageMode = .shared
        guard let texture = device.makeTexture(descriptor: descriptor) else { return nil }
        let zeros = [UInt8](repeating: 0, count: width * height * 4)
        zeros.withUnsafeBytes { raw in
            if let base = raw.baseAddress {
                texture.replace(
                    region: MTLRegionMake2D(0, 0, width, height),
                    mipmapLevel: 0,
                    withBytes: base,
                    bytesPerRow: width * 4
                )
            }
        }
        return texture
    }
}
