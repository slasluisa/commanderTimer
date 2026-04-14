#include <metal_stdlib>
#include <SwiftUI/SwiftUI.h>
using namespace metal;

[[ stitchable ]]
half4 chromaticAberration(
    float2 position,
    SwiftUI::Layer layer,
    float2 size,
    float strength   // 0 = no effect, 1 = full aberration
) {
    float2 uv = position / size;
    float2 center = float2(0.5, 0.5);
    float2 dir = uv - center;

    // Offset scales with distance from center and strength
    float dist = length(dir);
    float offset = strength * dist * 0.012; // max ~3px at edges for strength=1

    float2 rUV = (uv + dir * offset) * size;
    float2 gUV = position; // green stays centered
    float2 bUV = (uv - dir * offset) * size;

    half4 rSample = layer.sample(rUV);
    half4 gSample = layer.sample(gUV);
    half4 bSample = layer.sample(bUV);

    return half4(rSample.r, gSample.g, bSample.b, gSample.a);
}
