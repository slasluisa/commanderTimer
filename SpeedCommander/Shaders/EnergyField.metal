// SpeedCommander/Shaders/EnergyField.metal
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

float softOrb(float2 uv, float2 center, float2 scale, float softness) {
    float2 delta = (uv - center) * scale;
    return exp(-dot(delta, delta) * softness);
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

    float2 centered = uv - center;
    float centerDist = length(centered * float2(1.0, 1.15));
    float vignette = 1.0 - smoothstep(0.24, 0.82, centerDist);

    // Broad material movement: large, slow color masses under the stone.
    float2 drift = float2(
        fbm(uv * 0.85 + float2(animTime * 0.018, -animTime * 0.012), animTime * 0.12),
        fbm(uv * 0.95 + float2(-animTime * 0.014, animTime * 0.016), animTime * 0.11)
    );
    drift = drift * 0.5 + 0.5;

    float2 bodyUV = uv * (1.05 + temperament * 0.18) + (drift - 0.5) * 0.22;
    float bodyMassA = fbm(bodyUV * 1.4 + float2(0.0, animTime * 0.03), animTime * 0.22) * 0.5 + 0.5;
    float bodyMassB = fbm(bodyUV * 2.1 - float2(animTime * 0.025, 0.0), animTime * 0.18) * 0.5 + 0.5;
    float bodyMass = mix(bodyMassA, bodyMassB, 0.38 + temperament * 0.18);

    float coreGlow = softOrb(uv, float2(0.5, 0.56), float2(1.1, 1.6), 8.5);
    float shoulderGlow = softOrb(uv, float2(0.38, 0.42), float2(1.7, 2.0), 11.0) * 0.35;
    float bodyPresence = clamp(vignette * 0.45 + coreGlow * 0.95 + shoulderGlow * bodyMass, 0.0, 1.0);

    // Stone grain layer — more visible surface texture
    float grain = stoneGrain(uv, animTime);
    float grainDetail = stoneGrain(uv * 1.7 + 5.0, animTime * 0.8) * 0.6;
    grain = grain * 0.7 + grainDetail * 0.3;

    // Veins are now subordinate detail riding on top of the heavier material.
    float2 veinUV = uv * (2.3 + temperament * 0.8) + (drift - 0.5) * 0.12;
    float edge = voronoiEdge(veinUV, animTime * (0.45 + tension * 0.2));
    float veinLine = 1.0 - smoothstep(0.028, 0.11 + (1.0 - intensity) * 0.05, edge);
    float veinMask = smoothstep(0.42, 0.82, bodyMass) * (0.45 + 0.55 * vignette);
    float veinBrightness = veinLine * veinMask * (0.05 + intensity * 0.16) * breathIntensity;

    float seamGlow = 1.0 - smoothstep(0.015, 0.19, edge);
    float seamBloom = seamGlow * veinMask * (0.015 + intensity * 0.05) * breathIntensity;

    // Color mixing
    half4 baseColor = mix(color1, color2, half(bodyMass));

    // Dark stone base — visible surface material with cooler obsidian tint.
    half stoneBase = half(0.028 + grain * 0.026 + vignette * 0.016);
    half4 darkBase = half4(stoneBase * 0.88h, stoneBase * 0.91h, stoneBase + 0.016h, 1.0h);

    // Subsurface energy pool. This is now the main read, not the veins.
    float bodyLight = bodyPresence * (0.14 + intensity * 0.18) * breathIntensity;
    float edgeQuiet = 1.0 - smoothstep(0.28, 0.82, centerDist);
    float colorWash = (0.045 + intensity * 0.06) * (0.4 + bodyMass * 0.6) * (0.65 + edgeQuiet * 0.35);

    half4 result = darkBase;
    result += baseColor * half(colorWash);
    result += baseColor * half(bodyLight * (0.55 + bodyMass * 0.45));
    result += baseColor * half(veinBrightness);
    result += baseColor * half(seamBloom);

    // Ripple flash overlay
    if (rippleOrigin.x >= 0.0 && rippleStrength > 0.0) {
        float rFlash = rippleWave(uv, rippleOrigin, rippleTime, rippleStrength);
        result += half4(half3(baseColor.rgb), 0.0h) * half(rFlash * 0.22);
    }

    // Hold the perimeter down so the tile reads as a slab with energy collected inside it.
    result *= half(0.82 + vignette * 0.18);

    result.a = 1.0h;
    return result;
}
