# AA Visual Polish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Elevate the visual quality of all particle effects, shaders, typography, and color hierarchy from "indie prototype" to AA-studio polish.

**Architecture:** Five independent visual systems are upgraded: (1) particle physics & shape, (2) chromatic aberration post-processing on damage, (3) saturation hierarchy tied to VisualPriority, (4) typography split between display/instrument/chrome, (5) shader art direction toward a "molten rune stone" material metaphor.

**Tech Stack:** SwiftUI Canvas, Metal shaders (colorEffect), UIColor HSB manipulation, SF system fonts.

---

### Task 1: Particle Physics & Shape — Struct & Renderer

**Files:**
- Modify: `CommanderTimer/Views/Effects/ParticleCanvasView.swift:4-64`

- [ ] **Step 1: Add physics fields to Particle struct**

Replace the Particle struct (lines 4-15) with:

```swift
struct Particle: Identifiable {
    let id = UUID()
    var x: CGFloat        // 0-1 normalized position
    var y: CGFloat
    var vx: CGFloat       // velocity in normalized units per second
    var vy: CGFloat
    var ax: CGFloat = 0   // acceleration (gravity, drag force)
    var ay: CGFloat = 0
    var drag: CGFloat = 1.0 // velocity multiplier per second (0.92 = strong drag)
    let birth: Date
    let lifetime: TimeInterval
    let size: CGFloat     // radius in points at peak
    let color: Color
    let startOpacity: CGFloat
    var stretch: CGFloat = 1.0  // elongation along velocity (1.0 = circle, 3.0 = spark)
    var growDuration: CGFloat = 0.1 // fraction of lifetime to grow from 0 to full size
}
```

- [ ] **Step 2: Upgrade the renderer to support stretch, drag, gravity, and size curves**

Replace the Canvas body (lines 20-63) with:

```swift
var body: some View {
    TimelineView(.animation) { timeline in
        Canvas { context, size in
            let now = timeline.date
            var expired: Set<UUID> = []

            for i in particles.indices {
                var particle = particles[i]
                let age = now.timeIntervalSince(particle.birth)
                if age > particle.lifetime {
                    expired.insert(particle.id)
                    continue
                }

                let dt = 1.0 / 60.0 // approximate frame delta
                let progress = age / particle.lifetime

                // Apply drag: velocity *= drag^dt (exponential decay per second)
                let dragFactor = pow(particle.drag, dt)
                particle.vx *= dragFactor
                particle.vy *= dragFactor

                // Apply acceleration
                particle.vx += particle.ax * dt
                particle.vy += particle.ay * dt

                // Update position
                let px = (particle.x + particle.vx * age) * size.width
                let py = (particle.y + particle.vy * age) * size.height

                // Opacity: quadratic ease-out fade
                let easeOut = 1 - (1 - progress) * (1 - progress)
                let opacity = particle.startOpacity * (1 - easeOut)

                // Size curve: grow in first N%, hold, then shrink last 30%
                let growEnd = particle.growDuration
                let shrinkStart: CGFloat = 0.7
                let sizeMult: CGFloat
                if progress < growEnd {
                    sizeMult = CGFloat(progress / growEnd)
                } else if progress > shrinkStart {
                    let shrinkProgress = (CGFloat(progress) - shrinkStart) / (1.0 - shrinkStart)
                    sizeMult = 1.0 - shrinkProgress * 0.7
                } else {
                    sizeMult = 1.0
                }
                let radius = particle.size * sizeMult

                // Stretch along velocity direction
                let speed = sqrt(particle.vx * particle.vx + particle.vy * particle.vy)
                let effectiveStretch = 1.0 + (particle.stretch - 1.0) * min(speed * 4, 1.0)

                if effectiveStretch > 1.2 && speed > 0.01 {
                    // Draw elongated ellipse rotated along velocity
                    let angle = atan2(particle.vy, particle.vx)
                    let w = radius * 2.0 * effectiveStretch
                    let h = radius * 2.0 / effectiveStretch

                    context.opacity = opacity
                    var transform = CGAffineTransform.identity
                    transform = transform.translatedBy(x: px, y: py)
                    transform = transform.rotated(by: angle)

                    let ellipseRect = CGRect(x: -w / 2, y: -h / 2, width: w, height: h)
                    let ellipsePath = Ellipse().path(in: ellipseRect)
                    var transformedPath = ellipsePath
                    transformedPath = Path(ellipsePath.cgPath.copy(using: &transform)!)

                    context.fill(transformedPath, with: .color(particle.color))
                } else {
                    // Standard circle for slow/non-stretched particles
                    let rect = CGRect(
                        x: px - radius,
                        y: py - radius,
                        width: radius * 2,
                        height: radius * 2
                    )
                    context.opacity = opacity
                    context.fill(Circle().path(in: rect), with: .color(particle.color))
                }

                // Write back mutated velocity for next frame
                particles[i].vx = particle.vx
                particles[i].vy = particle.vy
            }

            if !expired.isEmpty {
                DispatchQueue.main.async {
                    particles.removeAll { expired.contains($0.id) }
                }
            }
        }
    }
    .allowsHitTesting(false)
}
```

- [ ] **Step 3: Build and verify no compilation errors**

Run: `xcodebuild -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' build 2>&1 | tail -20`

Expected: BUILD SUCCEEDED. All existing particle spawns still compile because the new fields have defaults.

- [ ] **Step 4: Commit**

```bash
git add CommanderTimer/Views/Effects/ParticleCanvasView.swift
git commit -m "feat: add particle physics — drag, gravity, stretch, size curves"
```

---

### Task 2: Particle Physics — Upgrade All Spawn Sites

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift:344-686`

- [ ] **Step 1: Upgrade victory burst particles (lines 344-356)**

Replace the victory particle spawn block:

```swift
for _ in 0..<20 {
    let angle = CGFloat.random(in: 0...(2 * .pi))
    particles.append(Particle(
        x: 0.5, y: 0.5,
        vx: cos(angle) * CGFloat.random(in: 0.2...0.5),
        vy: sin(angle) * CGFloat.random(in: 0.2...0.5),
        birth: now,
        lifetime: Double.random(in: 1.0...2.0),
        size: CGFloat.random(in: 3...8),
        color: Arcane.relicGold,
        startOpacity: CGFloat.random(in: 0.7...1.0)
    ))
}
```

With:

```swift
for _ in 0..<20 {
    let angle = CGFloat.random(in: 0...(2 * .pi))
    let speed = CGFloat.random(in: 0.3...0.7)
    particles.append(Particle(
        x: 0.5, y: 0.5,
        vx: cos(angle) * speed,
        vy: sin(angle) * speed - 0.1, // slight upward bias
        ax: 0, ay: 0.15, // gentle gravity pulls sparks into arcs
        drag: 0.88,
        birth: now,
        lifetime: Double.random(in: 1.2...2.5),
        size: CGFloat.random(in: 3...8),
        color: Arcane.relicGold,
        startOpacity: CGFloat.random(in: 0.7...1.0),
        stretch: 2.5, // elongated sparks
        growDuration: 0.05
    ))
}
```

- [ ] **Step 2: Upgrade active turn stir particles (lines 414-425)**

Replace:

```swift
for _ in 0..<8 {
    particles.append(Particle(
        x: CGFloat.random(in: 0.1...0.9),
        y: CGFloat.random(in: 0.3...0.7),
        vx: CGFloat.random(in: -0.15...0.15),
        vy: CGFloat.random(in: -0.2...0.0),
        birth: now,
        lifetime: Double.random(in: 0.5...0.8),
        size: CGFloat.random(in: 2...4),
        color: Color(hex: player.theme.primaryHex),
        startOpacity: CGFloat.random(in: 0.3...0.6)
    ))
}
```

With:

```swift
for _ in 0..<8 {
    particles.append(Particle(
        x: CGFloat.random(in: 0.1...0.9),
        y: CGFloat.random(in: 0.3...0.7),
        vx: CGFloat.random(in: -0.1...0.1),
        vy: CGFloat.random(in: -0.25 ... -0.05),
        ax: CGFloat.random(in: -0.02...0.02), ay: -0.03, // slight upward accel
        drag: 0.93,
        birth: now,
        lifetime: Double.random(in: 0.6...1.0),
        size: CGFloat.random(in: 2...5),
        color: Color(hex: player.theme.primaryHex),
        startOpacity: CGFloat.random(in: 0.3...0.6),
        stretch: 1.8,
        growDuration: 0.15
    ))
}
```

- [ ] **Step 3: Upgrade exhale particles (lines 440-450)**

Replace:

```swift
particles.append(Particle(
    x: 0.5 + cos(angle) * 0.2,
    y: 0.5 + sin(angle) * 0.2,
    vx: cos(angle) * 0.1,
    vy: sin(angle) * 0.1,
    birth: now,
    lifetime: Double.random(in: 0.6...1.0),
    size: CGFloat.random(in: 2...4),
    color: Color(hex: player.theme.primaryHex),
    startOpacity: CGFloat.random(in: 0.2...0.4)
))
```

With:

```swift
particles.append(Particle(
    x: 0.5 + cos(angle) * 0.2,
    y: 0.5 + sin(angle) * 0.2,
    vx: cos(angle) * 0.15,
    vy: sin(angle) * 0.15,
    drag: 0.90,
    birth: now,
    lifetime: Double.random(in: 0.6...1.0),
    size: CGFloat.random(in: 2...5),
    color: Color(hex: player.theme.primaryHex),
    startOpacity: CGFloat.random(in: 0.2...0.4),
    stretch: 2.0
))
```

- [ ] **Step 4: Upgrade minor damage particles (lines 492-501)**

Replace:

```swift
particles.append(Particle(
    x: 0.5 + CGFloat.random(in: -0.03...0.03),
    y: 0.5 + CGFloat.random(in: -0.03...0.03),
    vx: cos(angle) * 0.1,
    vy: sin(angle) * 0.1 + (isGain ? -0.05 : 0.05),
    birth: now, lifetime: 0.5,
    size: CGFloat.random(in: 2...4),
    color: isGain ? Arcane.etherBlue : Arcane.bloodRose,
    startOpacity: CGFloat.random(in: 0.4...0.7)
))
```

With:

```swift
particles.append(Particle(
    x: 0.5 + CGFloat.random(in: -0.03...0.03),
    y: 0.5 + CGFloat.random(in: -0.03...0.03),
    vx: cos(angle) * 0.12,
    vy: sin(angle) * 0.12 + (isGain ? -0.08 : 0.08),
    ax: 0, ay: isGain ? -0.05 : 0.12, // gain rises, damage falls
    drag: 0.91,
    birth: now, lifetime: 0.6,
    size: CGFloat.random(in: 2...4),
    color: isGain ? Arcane.etherBlue : Arcane.bloodRose,
    startOpacity: CGFloat.random(in: 0.4...0.7),
    stretch: isGain ? 1.5 : 2.0
))
```

- [ ] **Step 5: Upgrade moderate damage particles (lines 509-519)**

Replace:

```swift
particles.append(Particle(
    x: 0.5 + CGFloat.random(in: -0.05...0.05),
    y: 0.5 + CGFloat.random(in: -0.05...0.05),
    vx: cos(angle) * speed,
    vy: sin(angle) * speed + (isGain ? -0.15 : 0.15),
    birth: now,
    lifetime: Double.random(in: 0.6...1.0),
    size: CGFloat.random(in: 3...6),
    color: isGain ? Arcane.etherBlue : Arcane.bloodRose,
    startOpacity: CGFloat.random(in: 0.6...0.9)
))
```

With:

```swift
particles.append(Particle(
    x: 0.5 + CGFloat.random(in: -0.05...0.05),
    y: 0.5 + CGFloat.random(in: -0.05...0.05),
    vx: cos(angle) * speed * 1.3,
    vy: sin(angle) * speed * 1.3 + (isGain ? -0.15 : 0.15),
    ax: 0, ay: isGain ? -0.04 : 0.18, // gravity arc on damage
    drag: 0.89,
    birth: now,
    lifetime: Double.random(in: 0.7...1.2),
    size: CGFloat.random(in: 3...7),
    color: isGain ? Arcane.etherBlue : Arcane.bloodRose,
    startOpacity: CGFloat.random(in: 0.6...0.9),
    stretch: 2.5,
    growDuration: 0.05
))
```

- [ ] **Step 6: Upgrade massive damage particles (lines 539-549)**

Replace:

```swift
particles.append(Particle(
    x: 0.5 + CGFloat.random(in: -0.08...0.08),
    y: 0.5 + CGFloat.random(in: -0.08...0.08),
    vx: cos(angle) * speed,
    vy: sin(angle) * speed + (isGain ? -0.2 : 0.2),
    birth: now,
    lifetime: Double.random(in: 0.8...1.5),
    size: CGFloat.random(in: 2...10),
    color: isGain ? Arcane.etherBlue : Arcane.bloodRose,
    startOpacity: CGFloat.random(in: 0.7...1.0)
))
```

With:

```swift
// Primary impact sparks
particles.append(Particle(
    x: 0.5 + CGFloat.random(in: -0.08...0.08),
    y: 0.5 + CGFloat.random(in: -0.08...0.08),
    vx: cos(angle) * speed * 1.5,
    vy: sin(angle) * speed * 1.5 + (isGain ? -0.2 : 0.2),
    ax: 0, ay: isGain ? -0.05 : 0.22, // strong gravity arc
    drag: 0.86,
    birth: now,
    lifetime: Double.random(in: 0.8...1.5),
    size: CGFloat.random(in: 3...10),
    color: isGain ? Arcane.etherBlue : Arcane.bloodRose,
    startOpacity: CGFloat.random(in: 0.7...1.0),
    stretch: 3.0,
    growDuration: 0.03
))
```

After the existing massive-damage for-loop (after line 550), add a second layer of residual ember particles:

```swift
// Residual embers — slower, smaller, longer lived
for _ in 0..<(count / 2) {
    let angle = CGFloat.random(in: 0...(2 * .pi))
    particles.append(Particle(
        x: 0.5 + CGFloat.random(in: -0.12...0.12),
        y: 0.5 + CGFloat.random(in: -0.08...0.08),
        vx: cos(angle) * CGFloat.random(in: 0.02...0.08),
        vy: sin(angle) * CGFloat.random(in: 0.02...0.08) + (isGain ? -0.03 : 0.06),
        ax: 0, ay: isGain ? 0 : 0.08,
        drag: 0.95,
        birth: now,
        lifetime: Double.random(in: 1.5...2.5),
        size: CGFloat.random(in: 1.5...3),
        color: isGain ? Arcane.etherBlue : Arcane.bloodRose,
        startOpacity: CGFloat.random(in: 0.3...0.5),
        stretch: 1.2,
        growDuration: 0.2
    ))
}
```

- [ ] **Step 7: Upgrade elimination drain particles (lines 640-650)**

Replace:

```swift
particles.append(Particle(
    x: CGFloat.random(in: 0.1...0.9),
    y: CGFloat.random(in: 0.2...0.6),
    vx: CGFloat.random(in: -0.05...0.05),
    vy: CGFloat.random(in: 0.1...0.35),
    birth: now,
    lifetime: Double.random(in: 1.5...3.0),
    size: CGFloat.random(in: 2...6),
    color: [Arcane.bloodRose, Arcane.void, Color(hex: "#3A0A18")].randomElement()!,
    startOpacity: CGFloat.random(in: 0.4...0.8)
))
```

With:

```swift
particles.append(Particle(
    x: CGFloat.random(in: 0.1...0.9),
    y: CGFloat.random(in: 0.2...0.6),
    vx: CGFloat.random(in: -0.05...0.05),
    vy: CGFloat.random(in: 0.05...0.15),
    ax: 0, ay: 0.12, // accelerating downward drain
    drag: 0.96,
    birth: now,
    lifetime: Double.random(in: 1.5...3.0),
    size: CGFloat.random(in: 2...7),
    color: [Arcane.bloodRose, Arcane.void, Color(hex: "#3A0A18")].randomElement()!,
    startOpacity: CGFloat.random(in: 0.4...0.8),
    stretch: 2.0,
    growDuration: 0.1
))
```

- [ ] **Step 8: Upgrade ambient particles (lines 675-680)**

Replace:

```swift
let particle = Particle(
    x: px, y: py, vx: pvx, vy: pvy,
    birth: now, lifetime: plife,
    size: psize, color: themeColor,
    startOpacity: popacity
)
```

With:

```swift
let wobbleAx = CGFloat.random(in: -0.008...0.008) // gentle sine-like x drift
let particle = Particle(
    x: px, y: py, vx: pvx, vy: pvy,
    ax: wobbleAx, ay: -0.005, // slight upward acceleration
    drag: 0.98,
    birth: now, lifetime: plife,
    size: psize, color: themeColor,
    startOpacity: popacity,
    stretch: 1.3,
    growDuration: 0.2
)
```

- [ ] **Step 9: Build and verify**

Run: `xcodebuild -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' build 2>&1 | tail -20`

Expected: BUILD SUCCEEDED

- [ ] **Step 10: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: upgrade all particle spawns with physics, drag, stretch, embers"
```

---

### Task 3: Chromatic Aberration on Damage

**Files:**
- Create: `CommanderTimer/Shaders/ChromaticAberration.metal`
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift` (add state + apply modifier)

- [ ] **Step 1: Create the chromatic aberration shader**

Create `CommanderTimer/Shaders/ChromaticAberration.metal`:

```metal
#include <metal_stdlib>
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
```

- [ ] **Step 2: Add aberration state to BattlefieldTile**

In `BattlefieldTileViews.swift`, add a new `@State` property after the existing `shakeOffset` (line 17):

```swift
@State private var aberrationStrength: CGFloat = 0
```

- [ ] **Step 3: Apply the layerEffect to the tile ZStack**

In `BattlefieldTileViews.swift`, on the ZStack (after `.offset(shakeOffset)` on line 364, before `.clipShape`), add:

```swift
.layerEffect(
    ShaderLibrary.chromaticAberration(
        .float2(geometry.size.width, geometry.size.height),
        .float(Float(aberrationStrength))
    ),
    maxSampleOffset: CGSize(width: 8, height: 8)
)
```

- [ ] **Step 4: Trigger aberration on moderate+ damage**

In the `onChange(of: player.life)` handler, inside the moderate damage block (after the shake code, around line 532), add:

```swift
// Chromatic aberration flash
aberrationStrength = min(CGFloat(magnitude) / 15.0, 1.0)
withAnimation(.easeOut(duration: 0.3)) {
    aberrationStrength = 0
}
```

In the massive damage block (after the shake code, around line 561), add:

```swift
// Strong chromatic aberration
aberrationStrength = 1.0
withAnimation(.easeOut(duration: 0.4)) {
    aberrationStrength = 0
}
```

- [ ] **Step 5: Build and verify**

Run: `xcodebuild -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' build 2>&1 | tail -20`

Expected: BUILD SUCCEEDED

- [ ] **Step 6: Commit**

```bash
git add CommanderTimer/Shaders/ChromaticAberration.metal CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: add chromatic aberration flash on damage impacts"
```

---

### Task 4: Saturation Hierarchy

**Files:**
- Modify: `CommanderTimer/Theme/ArcaneTheme.swift` (add saturation scaling helper)
- Modify: `CommanderTimer/Models/VisualPriority.swift` (add saturation factor)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift` (apply dimmed colors to ambient tiles)
- Modify: `CommanderTimer/Views/Battlefield/TileEdgeGlowView.swift` (use priority-scaled color)

- [ ] **Step 1: Add saturation factor to VisualPriority**

In `VisualPriority.swift`, add after the `shaderIntensity` property (after line 23):

```swift
/// Saturation multiplier for accent colors. Ambient tiles are desaturated
/// so active/alert elements pop against a muted backdrop.
var saturationFactor: CGFloat {
    switch self {
    case .ambient:  return 0.55
    case .active:   return 1.0
    case .alert:    return 1.0
    case .urgent:   return 1.1
    case .critical: return 1.15
    }
}
```

- [ ] **Step 2: Add Color saturation scaling helper to ArcaneTheme**

In `ArcaneTheme.swift`, add before the closing of the hex Color extension (before line 204):

```swift
/// Returns a new color with its saturation multiplied by the given factor.
/// Factor < 1.0 desaturates; > 1.0 oversaturates.
func scaledSaturation(_ factor: CGFloat) -> Color {
    guard factor != 1.0 else { return self }
    let uiColor = UIColor(self)
    var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
    uiColor.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
    let newS = min(1.0, max(0.0, s * factor))
    return Color(hue: h, saturation: newS, brightness: b, opacity: a)
}
```

- [ ] **Step 3: Apply saturation scaling to edge glow color**

In `BattlefieldTileViews.swift`, modify the `edgeColor` computed property (lines 104-119). Change the `ambient` case:

```swift
case .ambient:
    return Color(hex: player.theme.primaryHex).scaledSaturation(currentPriority.saturationFactor)
```

And wrap all the other return values with the saturation factor:

```swift
private var edgeColor: Color {
    let base: Color
    switch currentPriority {
    case .critical:
        base = player.isEliminated ? Arcane.bloodRose : Arcane.relicGold
    case .urgent:
        base = Arcane.bloodRose
    case .alert:
        if isClockLow { base = Arcane.relicGold }
        else if isRouletteWinner { base = Arcane.relicGold }
        else { base = Arcane.violet }
    case .active:
        base = Arcane.violet
    case .ambient:
        base = Color(hex: player.theme.primaryHex)
    }
    return base.scaledSaturation(currentPriority.saturationFactor)
}
```

- [ ] **Step 4: Apply saturation to shadow color**

In `BattlefieldTileViews.swift`, update the `.shadow` modifier (lines 373-376):

```swift
.shadow(
    color: edgeColor.scaledSaturation(currentPriority.saturationFactor)
        .opacity(Double(currentPriority.shaderIntensity) * 0.4),
    radius: CGFloat(8 + currentPriority.shaderIntensity * 12)
)
```

Note: `edgeColor` already applies saturation from step 3, so this can stay as:

```swift
.shadow(
    color: edgeColor.opacity(Double(currentPriority.shaderIntensity) * 0.4),
    radius: CGFloat(8 + currentPriority.shaderIntensity * 12)
)
```

(No change needed — edgeColor already carries the saturation.)

- [ ] **Step 5: Build and verify**

Run: `xcodebuild -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' build 2>&1 | tail -20`

Expected: BUILD SUCCEEDED

- [ ] **Step 6: Commit**

```bash
git add CommanderTimer/Models/VisualPriority.swift CommanderTimer/Theme/ArcaneTheme.swift CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: add saturation hierarchy — ambient tiles muted, active tiles vivid"
```

---

### Task 5: Typography Split

**Files:**
- Modify: `CommanderTimer/Theme/ArcaneTheme.swift` (add instrument/chrome font helpers)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldLifeFaceViews.swift:73-89` (clock font)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldLifeFaceViews.swift:57` ("FIRST" badge)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldLifeFaceViews.swift:137,161,185,229` (button labels)

- [ ] **Step 1: Add font helpers for instrument and chrome roles**

In `ArcaneTheme.swift`, add after the palatino helper (after line 39):

```swift
/// Instrument font: monospaced, for clocks and timers.
static func instrument(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
    .system(size: size, weight: weight, design: .monospaced)
}

/// Chrome font: condensed for UI labels, badges, and controls.
static func chrome(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
    .system(size: size, weight: weight, design: .default).width(.condensed)
}
```

- [ ] **Step 2: Switch clock to instrument font**

In `BattlefieldLifeFaceViews.swift`, replace the clock Text (line 74):

```swift
.font(Font.georgia(42, bold: true))
```

With:

```swift
.font(Font.instrument(38))
```

- [ ] **Step 3: Switch "FIRST" badge to chrome font**

In `BattlefieldLifeFaceViews.swift`, replace line 57:

```swift
.font(.system(size: 9, weight: .black))
```

With:

```swift
.font(.chrome(9, weight: .black))
```

- [ ] **Step 4: Switch button labels to chrome font**

In `BattlefieldLifeFaceViews.swift`, replace all `.font(.system(size: 13, weight: .black))` and `.font(.system(size: 16, weight: .bold))` and `.font(.system(size: 13, weight: .bold))` and `.font(.system(size: 12, weight: .bold))` instances in the button section:

Line 137 — "Start Game":
```swift
.font(.chrome(13, weight: .black))
```

Line 162 — "Pass Turn":
```swift
.font(.chrome(15, weight: .bold))
```

Line 185 — "Release Priority":
```swift
.font(.chrome(13, weight: .bold))
```

Line 207 — "Priority":
```swift
.font(.chrome(13, weight: .bold))
```

Line 232 — "Commander Damage":
```swift
.font(.chrome(12, weight: .bold))
```

- [ ] **Step 5: Build and verify**

Run: `xcodebuild -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' build 2>&1 | tail -20`

Expected: BUILD SUCCEEDED

- [ ] **Step 6: Commit**

```bash
git add CommanderTimer/Theme/ArcaneTheme.swift CommanderTimer/Views/Battlefield/BattlefieldLifeFaceViews.swift
git commit -m "feat: typography split — instrument font for clock, condensed chrome for UI"
```

---

### Task 6: Shader Art Direction — Molten Rune Stone

**Files:**
- Modify: `CommanderTimer/Shaders/EnergyField.metal:97-186`

- [ ] **Step 1: Add grain noise and center-weighted frequency**

In `EnergyField.metal`, add a new helper function before the main shader (before line 97):

```metal
// Fine-grain static texture (stone surface micro-detail)
float stoneGrain(float2 uv, float time) {
    float2 p = uv * 40.0;
    float grain = snoise(p + time * 0.01) * 0.5 + 0.5;
    grain *= snoise(p * 2.3 + 17.0) * 0.5 + 0.5;
    return grain;
}
```

- [ ] **Step 2: Replace the composition section of the main shader**

Replace the composition section (lines 149-186) with art-directed version:

```metal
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
```

- [ ] **Step 3: Build and verify**

Run: `xcodebuild -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' build 2>&1 | tail -20`

Expected: BUILD SUCCEEDED

- [ ] **Step 4: Commit**

```bash
git add CommanderTimer/Shaders/EnergyField.metal
git commit -m "feat: shader art direction — molten rune stone with grain and sharp veins"
```

---

### Task 7: Integration Verification

**Files:**
- All modified files from Tasks 1-6

- [ ] **Step 1: Full clean build**

Run: `xcodebuild -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' clean build 2>&1 | tail -30`

Expected: BUILD SUCCEEDED with zero warnings related to our changes.

- [ ] **Step 2: Run existing tests**

Run: `xcodebuild -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' test 2>&1 | tail -30`

Expected: All existing tests pass. No visual code changes should break logic tests.

- [ ] **Step 3: Verify reduce-motion accessibility path**

Grep for `reduceMotion` to confirm no new particle spawns bypass the accessibility guard:

Run: `grep -n "reduceMotion" CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift`

Expected: All particle spawn blocks are inside `guard !reduceMotion` or `if !reduceMotion` checks. The chromatic aberration should also be skipped when reduce motion is on.

- [ ] **Step 4: Add reduce-motion guard for chromatic aberration**

If not already guarded, wrap the aberration triggers in `if !reduceMotion { ... }` blocks (in the moderate and massive damage sections).

- [ ] **Step 5: Final commit if any fixes needed**

```bash
git add -A
git commit -m "fix: ensure reduce-motion guards cover new visual effects"
```
