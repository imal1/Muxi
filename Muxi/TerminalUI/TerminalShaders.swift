import Foundation

/// Metal Shading Language source compiled on-device via `MTLDevice.makeLibrary(source:options:)`.
///
/// Runtime compilation avoids the optional offline `MetalToolchain` Xcode component
/// on CI runners while producing identical GPU pipelines and enabling custom shader effects.
enum TerminalShaders {
    static let source = """
    #include <metal_stdlib>
    using namespace metal;

    struct ViewportUniforms {
        float2 viewportSize;
        float scale;
        float time;
    };

    struct QuadInstance {
        float4 rect;
        float4 color;
        uint style;
        uint _pad0;
        uint _pad1;
        uint _pad2;
    };

    struct GlyphInstance {
        float4 rect;
        float4 uvRect;
        float4 color;
        uint flags;
        uint _pad0;
        uint _pad1;
        uint _pad2;
    };

    struct QuadVertexOut {
        float4 position [[position]];
        float4 color;
        float2 localPos;
        float2 rectSize;
        uint style;
    };

    struct GlyphVertexOut {
        float4 position [[position]];
        float2 uv;
        float4 color;
        uint flags;
    };

    constant float2 kUnitQuad[6] = {
        float2(0.0, 0.0),
        float2(1.0, 0.0),
        float2(0.0, 1.0),
        float2(1.0, 0.0),
        float2(1.0, 1.0),
        float2(0.0, 1.0),
    };

    static inline float2 toClipSpace(float2 pointPos, float2 viewportSize) {
        float2 ndc = (pointPos / viewportSize) * 2.0 - 1.0;
        return float2(ndc.x, -ndc.y);
    }

    vertex QuadVertexOut terminalQuadVertex(
        uint vertexID [[vertex_id]],
        uint instanceID [[instance_id]],
        constant ViewportUniforms& uniforms [[buffer(0)]],
        constant QuadInstance* instances [[buffer(1)]]
    ) {
        QuadInstance inst = instances[instanceID];
        float2 unit = kUnitQuad[vertexID];
        float2 pos = inst.rect.xy + unit * inst.rect.zw;

        QuadVertexOut out;
        out.position = float4(toClipSpace(pos, uniforms.viewportSize), 0.0, 1.0);
        out.color = inst.color;
        out.localPos = unit * inst.rect.zw;
        out.rectSize = inst.rect.zw;
        out.style = inst.style;
        return out;
    }

    fragment float4 terminalQuadFragment(QuadVertexOut in [[stage_in]]) {
        float alpha = in.color.a;
        if (in.style == 3u) {
            float freq = 0.85;
            float midY = in.rectSize.y * 0.5;
            float amp = max(0.5, in.rectSize.y * 0.35);
            float waveY = midY + sin(in.localPos.x * freq) * amp;
            float dist = abs(in.localPos.y - waveY);
            alpha *= smoothstep(1.1, 0.35, dist);
        } else if (in.style == 4u) {
            float cycle = fmod(in.localPos.x, 3.0);
            alpha *= step(cycle, 1.4);
        } else if (in.style == 5u) {
            float cycle = fmod(in.localPos.x, 6.0);
            alpha *= step(cycle, 3.5);
        }
        return float4(in.color.rgb * alpha, alpha);
    }

    vertex GlyphVertexOut terminalGlyphVertex(
        uint vertexID [[vertex_id]],
        uint instanceID [[instance_id]],
        constant ViewportUniforms& uniforms [[buffer(0)]],
        constant GlyphInstance* instances [[buffer(1)]]
    ) {
        GlyphInstance inst = instances[instanceID];
        float2 unit = kUnitQuad[vertexID];
        float2 pos = inst.rect.xy + unit * inst.rect.zw;

        GlyphVertexOut out;
        out.position = float4(toClipSpace(pos, uniforms.viewportSize), 0.0, 1.0);
        out.uv = inst.uvRect.xy + unit * inst.uvRect.zw;
        out.color = inst.color;
        out.flags = inst.flags;
        return out;
    }

    fragment float4 terminalGlyphFragment(
        GlyphVertexOut in [[stage_in]],
        texture2d<float> atlas [[texture(0)]],
        sampler atlasSampler [[sampler(0)]]
    ) {
        float4 texel = atlas.sample(atlasSampler, in.uv);
        float dimFactor = ((in.flags & 2u) != 0u) ? 0.58 : 1.0;

        if ((in.flags & 1u) != 0u) {
            return float4(texel.rgb * dimFactor, texel.a * dimFactor);
        }

        float coverage = texel.a * in.color.a * dimFactor;
        return float4(in.color.rgb * coverage, coverage);
    }
    """
}
