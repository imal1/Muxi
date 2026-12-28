import CoreGraphics
import Foundation
import Metal
import QuartzCore
import UIKit

/// GPU-accelerated Metal terminal renderer with instanced quad/glyph pipelines,
/// dynamic glyph atlas caching, 24-bit TrueColor, analytic curly underlines, and
/// iOS 26/27 Metal 4 hardware capability detection.
@MainActor
final class MetalTerminalRenderer {
    struct ViewportUniforms {
        var viewportSize: SIMD2<Float>
        var scale: Float
        var time: Float
    }

    struct QuadInstance {
        var rect: SIMD4<Float>
        var color: SIMD4<Float>
        var style: UInt32
        var _pad0: UInt32 = 0
        var _pad1: UInt32 = 0
        var _pad2: UInt32 = 0
    }

    struct GlyphInstance {
        var rect: SIMD4<Float>
        var uvRect: SIMD4<Float>
        var color: SIMD4<Float>
        var flags: UInt32
        var _pad0: UInt32 = 0
        var _pad1: UInt32 = 0
        var _pad2: UInt32 = 0
    }

    struct Frame {
        var viewportSize: CGSize
        var scale: CGFloat
        var clearColor: SIMD4<Float>
        var quads: [QuadInstance]
        var glyphs: [GlyphInstance]
        var dimOverlayAlpha: Float
        var dimOverlayColor: SIMD4<Float>
    }

    let device: MTLDevice
    let supportsMetal4: Bool
    private let commandQueue: MTLCommandQueue
    private let quadPipeline: MTLRenderPipelineState
    private let glyphPipeline: MTLRenderPipelineState
    private let sampler: MTLSamplerState
    let atlas: GlyphAtlas

    init?(
        device: MTLDevice? = MTLCreateSystemDefaultDevice(),
        regularFont: UIFont,
        boldFont: UIFont,
        cellSize: CGSize,
        scale: CGFloat
    ) {
        guard let device,
              let commandQueue = device.makeCommandQueue(),
              let library = try? device.makeLibrary(source: TerminalShaders.source, options: nil),
              let quadVert = library.makeFunction(name: "terminalQuadVertex"),
              let quadFrag = library.makeFunction(name: "terminalQuadFragment"),
              let glyphVert = library.makeFunction(name: "terminalGlyphVertex"),
              let glyphFrag = library.makeFunction(name: "terminalGlyphFragment"),
              let atlas = GlyphAtlas(
                device: device,
                regularFont: regularFont,
                boldFont: boldFont,
                cellSize: cellSize,
                scale: scale
              ) else {
            return nil
        }

        self.device = device
        self.commandQueue = commandQueue
        self.atlas = atlas

        #if !targetEnvironment(simulator)
        self.supportsMetal4 = device.makeMTL4CommandQueue() != nil
        #else
        self.supportsMetal4 = false
        #endif

        let quadDesc = MTLRenderPipelineDescriptor()
        quadDesc.vertexFunction = quadVert
        quadDesc.fragmentFunction = quadFrag
        quadDesc.colorAttachments[0].pixelFormat = .bgra8Unorm
        Self.configurePremultipliedBlending(quadDesc.colorAttachments[0])

        let glyphDesc = MTLRenderPipelineDescriptor()
        glyphDesc.vertexFunction = glyphVert
        glyphDesc.fragmentFunction = glyphFrag
        glyphDesc.colorAttachments[0].pixelFormat = .bgra8Unorm
        Self.configurePremultipliedBlending(glyphDesc.colorAttachments[0])

        guard let quadPipeline = try? device.makeRenderPipelineState(descriptor: quadDesc),
              let glyphPipeline = try? device.makeRenderPipelineState(descriptor: glyphDesc) else {
            return nil
        }
        self.quadPipeline = quadPipeline
        self.glyphPipeline = glyphPipeline

        let samplerDesc = MTLSamplerDescriptor()
        samplerDesc.minFilter = .linear
        samplerDesc.magFilter = .linear
        samplerDesc.sAddressMode = .clampToEdge
        samplerDesc.tAddressMode = .clampToEdge
        guard let sampler = device.makeSamplerState(descriptor: samplerDesc) else {
            return nil
        }
        self.sampler = sampler
    }

    func render(_ frame: Frame, to layer: CAMetalLayer) {
        guard frame.viewportSize.width > 0, frame.viewportSize.height > 0 else { return }
        let pixelWidth = max(Int(ceil(frame.viewportSize.width * frame.scale)), 1)
        let pixelHeight = max(Int(ceil(frame.viewportSize.height * frame.scale)), 1)
        if Int(layer.drawableSize.width) != pixelWidth || Int(layer.drawableSize.height) != pixelHeight {
            layer.drawableSize = CGSize(width: pixelWidth, height: pixelHeight)
        }
        guard let drawable = layer.nextDrawable() else { return }
        encode(frame: frame, target: drawable.texture) { commandBuffer in
            commandBuffer.present(drawable)
        }
    }

    /// Renders the exact same GPU pipelines into a shared offscreen texture and
    /// returns a `CGImage` for snapshot verification and `CALayer.render(in:)`.
    func renderOffscreen(_ frame: Frame) -> CGImage? {
        guard frame.viewportSize.width > 0, frame.viewportSize.height > 0 else { return nil }
        let pixelWidth = max(Int(ceil(frame.viewportSize.width * frame.scale)), 1)
        let pixelHeight = max(Int(ceil(frame.viewportSize.height * frame.scale)), 1)

        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm,
            width: pixelWidth,
            height: pixelHeight,
            mipmapped: false
        )
        descriptor.usage = [.renderTarget, .shaderRead]
        descriptor.storageMode = .shared
        guard let target = device.makeTexture(descriptor: descriptor) else { return nil }

        encode(frame: frame, target: target, waitUntilCompleted: true)

        let bytesPerRow = pixelWidth * 4
        var bytes = [UInt8](repeating: 0, count: bytesPerRow * pixelHeight)
        target.getBytes(
            &bytes,
            bytesPerRow: bytesPerRow,
            from: MTLRegionMake2D(0, 0, pixelWidth, pixelHeight),
            mipmapLevel: 0
        )

        let data = Data(bytes)
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
        return CGImage(
            width: pixelWidth,
            height: pixelHeight,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: bitmapInfo),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }

    static func rgba(_ color: UIColor) -> SIMD4<Float> {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return SIMD4<Float>(Float(r), Float(g), Float(b), Float(a))
    }

    private func encode(
        frame: Frame,
        target: MTLTexture,
        waitUntilCompleted: Bool = false,
        beforeCommit: ((MTLCommandBuffer) -> Void)? = nil
    ) {
        guard let commandBuffer = commandQueue.makeCommandBuffer() else { return }

        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = target
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor = MTLClearColor(
            red: Double(frame.clearColor.x),
            green: Double(frame.clearColor.y),
            blue: Double(frame.clearColor.z),
            alpha: Double(frame.clearColor.w)
        )

        guard let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: pass) else { return }

        var uniforms = ViewportUniforms(
            viewportSize: SIMD2<Float>(Float(frame.viewportSize.width), Float(frame.viewportSize.height)),
            scale: Float(frame.scale),
            time: 0
        )

        if !frame.quads.isEmpty {
            encoder.setRenderPipelineState(quadPipeline)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<ViewportUniforms>.stride, index: 0)
            frame.quads.withUnsafeBytes { raw in
                guard let base = raw.baseAddress else { return }
                let length = frame.quads.count * MemoryLayout<QuadInstance>.stride
                if length <= 4096 {
                    encoder.setVertexBytes(base, length: length, index: 1)
                } else if let buffer = device.makeBuffer(bytes: base, length: length, options: .storageModeShared) {
                    encoder.setVertexBuffer(buffer, offset: 0, index: 1)
                }
            }
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6, instanceCount: frame.quads.count)
        }

        if !frame.glyphs.isEmpty {
            encoder.setRenderPipelineState(glyphPipeline)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<ViewportUniforms>.stride, index: 0)
            frame.glyphs.withUnsafeBytes { raw in
                guard let base = raw.baseAddress else { return }
                let length = frame.glyphs.count * MemoryLayout<GlyphInstance>.stride
                if length <= 4096 {
                    encoder.setVertexBytes(base, length: length, index: 1)
                } else if let buffer = device.makeBuffer(bytes: base, length: length, options: .storageModeShared) {
                    encoder.setVertexBuffer(buffer, offset: 0, index: 1)
                }
            }
            encoder.setFragmentTexture(atlas.texture, index: 0)
            encoder.setFragmentSamplerState(sampler, index: 0)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6, instanceCount: frame.glyphs.count)
        }

        if frame.dimOverlayAlpha > 0 {
            var dimQuad = QuadInstance(
                rect: SIMD4<Float>(0, 0, Float(frame.viewportSize.width), Float(frame.viewportSize.height)),
                color: SIMD4<Float>(
                    frame.dimOverlayColor.x,
                    frame.dimOverlayColor.y,
                    frame.dimOverlayColor.z,
                    frame.dimOverlayAlpha
                ),
                style: 0
            )
            encoder.setRenderPipelineState(quadPipeline)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<ViewportUniforms>.stride, index: 0)
            encoder.setVertexBytes(&dimQuad, length: MemoryLayout<QuadInstance>.stride, index: 1)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6, instanceCount: 1)
        }

        encoder.endEncoding()
        beforeCommit?(commandBuffer)
        commandBuffer.commit()
        if waitUntilCompleted {
            commandBuffer.waitUntilCompleted()
        }
    }

    private static func configurePremultipliedBlending(_ attachment: MTLRenderPipelineColorAttachmentDescriptor) {
        attachment.isBlendingEnabled = true
        attachment.rgbBlendOperation = .add
        attachment.alphaBlendOperation = .add
        attachment.sourceRGBBlendFactor = .one
        attachment.destinationRGBBlendFactor = .oneMinusSourceAlpha
        attachment.sourceAlphaBlendFactor = .one
        attachment.destinationAlphaBlendFactor = .oneMinusSourceAlpha
    }
}
