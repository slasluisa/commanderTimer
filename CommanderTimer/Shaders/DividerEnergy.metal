// CommanderTimer/Shaders/DividerEnergy.metal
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

    float lineNoise = noise2d(float2(uv.x * 8.0 + time * 0.3, uv.y * 8.0 + time * 0.2));
    float baseBrightness = 0.012 + tension * 0.045;
    float noisyLine = baseBrightness * (0.72 + lineNoise * 0.35);

    half4 result = half4(0.0h, 0.0h, 0.0h, 1.0h);
    result += baseColor * half(noisyLine);

    if (tension > 0.6) {
        float sparkNoise = noise2d(float2(uv.x * 20.0 + time * 2.0, uv.y * 20.0));
        float sparkThreshold = 1.0 - (tension - 0.6) * 0.28;
        if (sparkNoise > sparkThreshold) {
            result += baseColor * half((sparkNoise - sparkThreshold) * 1.4);
        }
    }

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
