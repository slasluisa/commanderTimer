// CommanderTimer/Shaders/EnergyField.metal
#include <metal_stdlib>
using namespace metal;

// MARK: - Simplex Noise (2D)

float2 mod289_2(float2 x) { return x - floor(x * (1.0 / 289.0)) * 289.0; }
float3 mod289_3(float3 x) { return x - floor(x * (1.0 / 289.0)) * 289.0; }
float3 permute(float3 x) { return mod289_3(((x * 34.0) + 1.0) * x); }

float snoise(float2 v) {
    const float4 C = float4(0.211324865405187, 0.366025403784439,
                            -0.577350269189626, 0.024390243902439);
    float2 i  = floor(v + dot(v, C.yy));
    float2 x0 = v - i + dot(i, C.xx);

    float2 i1 = (x0.x > x0.y) ? float2(1.0, 0.0) : float2(0.0, 1.0);
    float4 x12 = x0.xyxy + C.xxzz;
    x12.xy -= i1;

    i = mod289_2(i);
    float3 p = permute(permute(i.y + float3(0.0, i1.y, 1.0))
                                    + i.x + float3(0.0, i1.x, 1.0));

    float3 m = max(0.5 - float3(dot(x0, x0), dot(x12.xy, x12.xy),
                                  dot(x12.zw, x12.zw)), 0.0);
    m = m * m;
    m = m * m;

    float3 x_  = 2.0 * fract(p * C.www) - 1.0;
    float3 h   = abs(x_) - 0.5;
    float3 ox  = floor(x_ + 0.5);
    float3 a0  = x_ - ox;
    m *= 1.79284291400159 - 0.85373472095314 * (a0 * a0 + h * h);

    float3 g;
    g.x = a0.x * x0.x + h.x * x0.y;
    g.yz = a0.yz * x12.xz + h.yz * x12.yw;
    return 130.0 * dot(m, g);
}

// Multi-octave fractal noise
float fbm(float2 p, float time) {
    float value = 0.0;
    float amplitude = 0.5;
    float2 shift = float2(100.0);
    for (int i = 0; i < 3; i++) {
        value += amplitude * snoise(p + time * 0.05);
        p = p * 2.0 + shift;
        amplitude *= 0.5;
    }
    return value;
}

// MARK: - Voronoi Edge Detection (energy veins)

float voronoiEdge(float2 p, float time) {
    float2 n = floor(p);
    float2 f = fract(p);

    float md = 8.0;
    float md2 = 8.0;

    for (int j = -1; j <= 1; j++) {
        for (int i = -1; i <= 1; i++) {
            float2 g = float2(float(i), float(j));
            float2 o = float2(
                snoise(n + g + float2(time * 0.03, 0.0)) * 0.5 + 0.5,
                snoise(n + g + float2(0.0, time * 0.03 + 50.0)) * 0.5 + 0.5
            );
            float2 r = g + o - f;
            float d = dot(r, r);

            if (d < md) {
                md2 = md;
                md = d;
            } else if (d < md2) {
                md2 = d;
            }
        }
    }

    return md2 - md;
}

// MARK: - Ripple distortion

float rippleWave(float2 uv, float2 origin, float rippleTime, float strength) {
    float dist = distance(uv, origin);
    float waveFront = rippleTime * 1.5;
    float waveWidth = 0.15;
    float wave = smoothstep(waveFront - waveWidth, waveFront, dist)
               * smoothstep(waveFront + waveWidth, waveFront, dist);
    return wave * strength * (1.0 - rippleTime);
}

// Fine-grain static texture (stone surface micro-detail)
float stoneGrain(float2 uv, float time) {
    float2 p = uv * 40.0;
    float grain = snoise(p + time * 0.01) * 0.5 + 0.5;
    grain *= snoise(p * 2.3 + 17.0) * 0.5 + 0.5;
    return grain;
}

// MARK: - Main Shader

[[ stitchable ]]
half4 energyField(
    float2 position,
    half4 currentColor,
    float2 size,
    float time,
    float intensity,
    float tension,
    half4 color1,
    half4 color2,
    float temperament,
    float gravity,
    float breathPhase,
    float2 touchPos,
    float2 rippleOrigin,
    float rippleStrength,
    float rippleTime
) {
    float2 uv = position / size;

    // Breathing modulation
    float breathCycle = 8.0 + temperament * 4.0;
    float breath = sin(time / breathCycle * 2.0 * M_PI_F + breathPhase) * 0.5 + 0.5;
    float breathIntensity = mix(0.85, 1.0, breath);

    // Speed modulation from tension
    float speedMult = 1.0 + tension * 0.4;
    float animTime = time * speedMult;

    // Touch attraction
    if (touchPos.x >= 0.0) {
        float2 toTouch = touchPos - uv;
        float touchDist = length(toTouch);
        float touchPull = exp(-touchDist * 4.0) * 0.08;
        uv += normalize(toTouch) * touchPull;
    }

    // Gravity warp
    float2 center = float2(0.5, 0.5);
    float2 toCenter = center - uv;
    float gravityWarp = gravity * 0.04;
    uv += toCenter * gravityWarp;

    // Ripple distortion
    if (rippleOrigin.x >= 0.0 && rippleStrength > 0.0) {
        float rWave = rippleWave(uv, rippleOrigin, rippleTime, rippleStrength);
        float2 rippleDir = normalize(uv - rippleOrigin);
        uv += rippleDir * rWave * 0.03;
    }

    // Scale UV for noise sampling — center-weighted frequency
    float centerDist = distance(uv, float2(0.5, 0.5));
    float freqMult = 1.0 + centerDist * 0.8; // denser detail at center
    float2 noiseUV = uv * 3.0 * freqMult;

    // Nebula layer — reduced contribution for stone base
    float nebula = fbm(noiseUV, animTime) * 0.5 + 0.5;

    // Vein layer — sharper edges for "cracks in stone"
    float veinScale = 4.0 + temperament * 2.0;
    float edge = voronoiEdge(uv * veinScale * freqMult, animTime);
    float vein = smoothstep(0.0, 0.05 + (1.0 - intensity) * 0.06, edge); // tighter threshold
    vein = 1.0 - vein;

    // Stone grain layer
    float grain = stoneGrain(uv, animTime);

    // Color mixing
    half4 baseColor = mix(color1, color2, half(nebula));

    // Vein brightness — energy glowing through cracks
    float veinBrightness = vein * (0.2 + intensity * 0.6) * breathIntensity;

    // Dark stone base with subtle grain texture
    half grainTint = half(0.03 + grain * 0.025); // very subtle surface variation
    half4 darkBase = half4(grainTint, grainTint, grainTint + 0.01h, 1.0h);

    // Compose: stone base with reduced nebula (just a color tint, not a glow)
    half nebulaStrength = half(0.08 + intensity * 0.15) * half(breathIntensity); // much lower than before
    half4 result = mix(darkBase, baseColor * 0.5h, nebulaStrength);

    // Add energy veins — the primary visual element
    result += baseColor * half(veinBrightness);

    // Vein glow bleed (soft light around cracks)
    float veinGlow = smoothstep(0.0, 0.2, edge);
    veinGlow = 1.0 - veinGlow;
    float glowBrightness = veinGlow * (0.03 + intensity * 0.08) * breathIntensity;
    result += baseColor * half(glowBrightness) * 0.5h;

    // Inner glow — more subtle, larger radius
    float innerGlow = exp(-centerDist * 2.0) * (0.02 + intensity * 0.1) * breathIntensity;
    result += half4(half3(baseColor.rgb * half(innerGlow)), 0.0h);

    // Ripple flash overlay
    if (rippleOrigin.x >= 0.0 && rippleStrength > 0.0) {
        float rFlash = rippleWave(uv, rippleOrigin, rippleTime, rippleStrength);
        result += half4(half3(baseColor.rgb), 0.0h) * half(rFlash * 0.4); // colored flash, not white
    }

    result.a = 1.0h;
    return result;
}
