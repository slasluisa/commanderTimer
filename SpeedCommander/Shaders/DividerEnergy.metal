// SpeedCommander/Shaders/DividerEnergy.metal
#include <metal_stdlib>
using namespace metal;

float hash(float2 p) {
    float3 p3 = fract(float3(p.xyx) * 0.13);
    p3 += dot(p3, p3.yzx + 3.333);
    return fract((p3.x + p3.y) * p3.z);
}

float noise2d(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash(i);
    float b = hash(i + float2(1.0, 0.0));
    float c = hash(i + float2(0.0, 1.0));
    float d = hash(i + float2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

[[ stitchable ]]
half4 dividerEnergy(
    float2 position,
    half4 currentColor,
    float2 size,
    float time,
    float tension,
    half4 baseColor,
    float flowProgress,
    half4 flowColor,
    float pulseStrength
) {
    float2 uv = position / size;

    // Stone crack base texture — gives the divider material presence
    float crackGrain = noise2d(float2(uv.x * 16.0, uv.y * 16.0 + 3.7));
    float crackBase = 0.018 + crackGrain * 0.012;
    half4 stoneColor = half4(half(crackBase * 0.7), half(crackBase * 0.72), half(crackBase * 0.8), 1.0h);

    float lineNoise = noise2d(float2(uv.x * 8.0 + time * 0.3, uv.y * 8.0 + time * 0.2));
    float baseBrightness = 0.02 + tension * 0.06;
    float noisyLine = baseBrightness * (0.72 + lineNoise * 0.35);

    // Secondary noise layer for molten channel appearance
    float moltenNoise = noise2d(float2(uv.x * 5.0 + time * 0.15, uv.y * 5.0 - time * 0.1));
    float moltenLine = 0.008 + moltenNoise * 0.015 * (0.5 + tension * 0.5);

    half4 result = stoneColor;
    result += baseColor * half(noisyLine + moltenLine);

    // Sparkle at high tension
    if (tension > 0.5) {
        float sparkNoise = noise2d(float2(uv.x * 20.0 + time * 2.0, uv.y * 20.0));
        float sparkThreshold = 1.0 - (tension - 0.5) * 0.3;
        if (sparkNoise > sparkThreshold) {
            result += baseColor * half((sparkNoise - sparkThreshold) * 1.6);
        }
    }

    // Edge glow — bright center line fading to dark edges
    float crossAxis = size.x > size.y ? uv.y : uv.x;
    float edgeGlow = 1.0 - abs(crossAxis - 0.5) * 2.0;
    edgeGlow = edgeGlow * edgeGlow;
    result += baseColor * half(edgeGlow * 0.015 * (1.0 + tension * 2.0));

    if (flowProgress >= 0.0) {
        float flowAxis = size.x > size.y ? uv.x : uv.y;
        float flowWidth = 0.2;
        float flowEdge = smoothstep(flowProgress - flowWidth, flowProgress, flowAxis)
                       * smoothstep(flowProgress + flowWidth, flowProgress, flowAxis);
        result += flowColor * half(flowEdge * 0.34);
    }

    if (pulseStrength > 0.0) {
        result += flowColor * half(pulseStrength * 0.24);
    }

    return result;
}
