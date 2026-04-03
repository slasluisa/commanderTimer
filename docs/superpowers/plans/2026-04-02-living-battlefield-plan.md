# Living Battlefield Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Transform battlefield tiles from flat utility surfaces into living, reactive, interconnected game spaces — targeting 9/10 aesthetics, engagement, and novelty.

**Architecture:** Metal shaders drive tile backgrounds with animated energy fields. A `VisualPriority` system prevents competing effects by resolving to a single highest-priority tier. A `BattlefieldTension` float computed from game state drives environmental escalation. Cross-tile communication happens through an `EnvironmentObject` event bus on the board-level ZStack. All existing interactions remain unchanged.

**Tech Stack:** SwiftUI, Metal (via ShaderLibrary), AVAudioEngine, Core Animation, Canvas API

**Spec:** `docs/superpowers/specs/2026-04-02-living-battlefield-design.md`

---

## File Structure

### New Files
| File | Responsibility |
|------|---------------|
| `CommanderTimer/Shaders/EnergyField.metal` | Metal shader for tile energy field background |
| `CommanderTimer/Shaders/DividerEnergy.metal` | Metal shader for dynamic divider gaps |
| `CommanderTimer/Models/VisualPriority.swift` | Priority tier enum + resolution logic |
| `CommanderTimer/Models/BattlefieldEnvironment.swift` | Tension computation, cross-tile event bus, life gravity |
| `CommanderTimer/Views/Battlefield/ShaderBackgroundView.swift` | SwiftUI wrapper applying Metal shader to tile background |
| `CommanderTimer/Views/Battlefield/TileEdgeGlowView.swift` | Layered edge glow + depth border treatment |
| `CommanderTimer/Views/Battlefield/DividerView.swift` | Dynamic energy divider between tiles |
| `CommanderTimer/Views/Battlefield/EliminationFractureView.swift` | Shader-driven fracture effect for elimination |
| `CommanderTimerTests/VisualPriorityTests.swift` | Tests for priority tier resolution |
| `CommanderTimerTests/BattlefieldEnvironmentTests.swift` | Tests for tension, gravity, ripple computation |

### Modified Files
| File | Changes |
|------|---------|
| `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift` | Integrate VisualPriority, graduated choreography, touch-reactive idle, breathing rhythm |
| `CommanderTimer/Views/Battlefield/BattlefieldTileBackgroundView.swift` | Replace gradient with ShaderBackgroundView |
| `CommanderTimer/Views/Battlefield/BattlefieldBoardViews.swift` | Add DividerViews, inject BattlefieldEnvironment, cross-tile communication |
| `CommanderTimer/Views/Battlefield/BattlefieldViews.swift` | Create and inject BattlefieldEnvironment as EnvironmentObject |
| `CommanderTimer/Views/Battlefield/BattlefieldTileOverlayViews.swift` | Respect VisualPriority suppression |
| `CommanderTimer/Services/FeedbackServices.swift` | New synthesized sounds for turn sweep, impact, priority, tension drone, victory chord |
| `CommanderTimer/Theme/ArcaneTheme.swift` | New FeedbackEvent cases |

---

## Task 1: Visual Priority System

**Files:**
- Create: `CommanderTimer/Models/VisualPriority.swift`
- Create: `CommanderTimerTests/VisualPriorityTests.swift`

This is the foundation everything else reads from. Pure logic, no UI.

- [ ] **Step 1: Write failing tests for VisualPriority resolution**

```swift
// CommanderTimerTests/VisualPriorityTests.swift
import XCTest
@testable import CommanderTimer

final class VisualPriorityTests: XCTestCase {

    // MARK: - Single state resolution

    func testEliminatedPlayerResolves_toCriticalTier() {
        let result = VisualPriority.resolve(
            isEliminated: true,
            isGameWinner: false,
            isClockCritical: false,
            isClockLow: false,
            activeMilestone: nil,
            isRouletteWinner: false,
            isActive: false,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .critical)
    }

    func testVictoryResolves_toCriticalTier() {
        let result = VisualPriority.resolve(
            isEliminated: false,
            isGameWinner: true,
            isClockCritical: false,
            isClockLow: false,
            activeMilestone: nil,
            isRouletteWinner: false,
            isActive: false,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .critical)
    }

    func testClockCriticalResolves_toUrgentTier() {
        let result = VisualPriority.resolve(
            isEliminated: false,
            isGameWinner: false,
            isClockCritical: true,
            isClockLow: false,
            activeMilestone: nil,
            isRouletteWinner: false,
            isActive: false,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .urgent)
    }

    func testClockLowResolves_toAlertTier() {
        let result = VisualPriority.resolve(
            isEliminated: false,
            isGameWinner: false,
            isClockCritical: false,
            isClockLow: true,
            activeMilestone: nil,
            isRouletteWinner: false,
            isActive: false,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .alert)
    }

    func testDangerMilestoneResolves_toAlertTier() {
        let result = VisualPriority.resolve(
            isEliminated: false,
            isGameWinner: false,
            isClockCritical: false,
            isClockLow: false,
            activeMilestone: .danger,
            isRouletteWinner: false,
            isActive: false,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .alert)
    }

    func testActivePlayerResolves_toActiveTier() {
        let result = VisualPriority.resolve(
            isEliminated: false,
            isGameWinner: false,
            isClockCritical: false,
            isClockLow: false,
            activeMilestone: nil,
            isRouletteWinner: false,
            isActive: true,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .active)
    }

    func testIdlePlayerResolves_toAmbientTier() {
        let result = VisualPriority.resolve(
            isEliminated: false,
            isGameWinner: false,
            isClockCritical: false,
            isClockLow: false,
            activeMilestone: nil,
            isRouletteWinner: false,
            isActive: false,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .ambient)
    }

    // MARK: - Highest tier wins

    func testClockCriticalAndActive_resolvesToUrgent() {
        let result = VisualPriority.resolve(
            isEliminated: false,
            isGameWinner: false,
            isClockCritical: true,
            isClockLow: false,
            activeMilestone: nil,
            isRouletteWinner: false,
            isActive: true,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .urgent)
    }

    func testEliminatedOverridesEverything() {
        let result = VisualPriority.resolve(
            isEliminated: true,
            isGameWinner: false,
            isClockCritical: true,
            isClockLow: true,
            activeMilestone: .danger,
            isRouletteWinner: true,
            isActive: true,
            hasPriority: true,
            isRouletteHighlighted: true
        )
        XCTAssertEqual(result, .critical)
    }

    // MARK: - Shader intensity mapping

    func testShaderIntensity_ambientIsLow() {
        XCTAssertEqual(VisualPriority.ambient.shaderIntensity, 0.15, accuracy: 0.01)
    }

    func testShaderIntensity_criticalIsMax() {
        XCTAssertEqual(VisualPriority.critical.shaderIntensity, 1.0, accuracy: 0.01)
    }

    func testShaderIntensity_increasesWithTier() {
        let tiers: [VisualPriority] = [.ambient, .active, .alert, .urgent, .critical]
        for i in 0..<tiers.count - 1 {
            XCTAssertLessThan(
                tiers[i].shaderIntensity,
                tiers[i + 1].shaderIntensity,
                "\(tiers[i]) should have lower intensity than \(tiers[i + 1])"
            )
        }
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `xcodebuild test -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' -only-testing:CommanderTimerTests/VisualPriorityTests 2>&1 | tail -20`

Expected: Build failure — `VisualPriority` type not found.

- [ ] **Step 3: Implement VisualPriority**

```swift
// CommanderTimer/Models/VisualPriority.swift
import Foundation

enum VisualPriority: Int, Comparable, Equatable {
    case ambient  = 1
    case active   = 2
    case alert    = 3
    case urgent   = 4
    case critical = 5

    static func < (lhs: VisualPriority, rhs: VisualPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// Maps tier to Metal shader intensity uniform (0.0–1.0).
    var shaderIntensity: Float {
        switch self {
        case .ambient:  return 0.15
        case .active:   return 0.4
        case .alert:    return 0.6
        case .urgent:   return 0.8
        case .critical: return 1.0
        }
    }

    /// Resolves the highest-priority visual tier from current tile state.
    static func resolve(
        isEliminated: Bool,
        isGameWinner: Bool,
        isClockCritical: Bool,
        isClockLow: Bool,
        activeMilestone: MilestoneType?,
        isRouletteWinner: Bool,
        isActive: Bool,
        hasPriority: Bool,
        isRouletteHighlighted: Bool
    ) -> VisualPriority {
        // Tier 5: Critical
        if isEliminated || isGameWinner {
            return .critical
        }

        // Tier 4: Urgent
        if isClockCritical {
            return .urgent
        }

        // Tier 3: Alert
        if isClockLow || activeMilestone != nil || isRouletteWinner {
            return .alert
        }

        // Tier 2: Active
        if isActive || hasPriority || isRouletteHighlighted {
            return .active
        }

        // Tier 1: Ambient
        return .ambient
    }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `xcodebuild test -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' -only-testing:CommanderTimerTests/VisualPriorityTests 2>&1 | tail -20`

Expected: All 11 tests pass.

- [ ] **Step 5: Commit**

```bash
git add CommanderTimer/Models/VisualPriority.swift CommanderTimerTests/VisualPriorityTests.swift
git commit -m "feat: add VisualPriority tier system for battlefield tile effects"
```

---

## Task 2: Battlefield Environment (Tension, Ripples, Gravity)

**Files:**
- Create: `CommanderTimer/Models/BattlefieldEnvironment.swift`
- Create: `CommanderTimerTests/BattlefieldEnvironmentTests.swift`

Observable object that computes global battlefield state. Injected as EnvironmentObject at the board level.

- [ ] **Step 1: Write failing tests**

```swift
// CommanderTimerTests/BattlefieldEnvironmentTests.swift
import XCTest
@testable import CommanderTimer

final class BattlefieldEnvironmentTests: XCTestCase {

    // MARK: - Tension computation

    func testTension_allPlayersHealthy_isLow() {
        let tension = BattlefieldTension.compute(
            lives: [40, 40, 40, 40],
            turnNumber: 1,
            aliveCount: 4,
            totalCount: 4
        )
        XCTAssertLessThanOrEqual(tension, 0.2)
    }

    func testTension_onePlayerBelow20_isMid() {
        let tension = BattlefieldTension.compute(
            lives: [40, 40, 40, 15],
            turnNumber: 5,
            aliveCount: 4,
            totalCount: 4
        )
        XCTAssertGreaterThan(tension, 0.2)
        XCTAssertLessThanOrEqual(tension, 0.6)
    }

    func testTension_onePlayerBelow10_isHigh() {
        let tension = BattlefieldTension.compute(
            lives: [40, 30, 25, 7],
            turnNumber: 10,
            aliveCount: 4,
            totalCount: 4
        )
        XCTAssertGreaterThan(tension, 0.5)
    }

    func testTension_twoPlayersRemaining_isVeryHigh() {
        let tension = BattlefieldTension.compute(
            lives: [12, 14],
            turnNumber: 15,
            aliveCount: 2,
            totalCount: 4
        )
        XCTAssertGreaterThanOrEqual(tension, 0.8)
    }

    func testTension_finalShowdown_isMax() {
        let tension = BattlefieldTension.compute(
            lives: [8, 5],
            turnNumber: 20,
            aliveCount: 2,
            totalCount: 4
        )
        XCTAssertGreaterThanOrEqual(tension, 0.9)
    }

    func testTension_clampedToUnitRange() {
        let tension = BattlefieldTension.compute(
            lives: [1, 1],
            turnNumber: 100,
            aliveCount: 2,
            totalCount: 4
        )
        XCTAssertLessThanOrEqual(tension, 1.0)
        XCTAssertGreaterThanOrEqual(tension, 0.0)
    }

    // MARK: - Life gravity

    func testGravity_highestLifeIsPositive() {
        let gravity = LifeGravity.compute(playerLife: 40, allLives: [40, 30, 20, 10])
        XCTAssertGreaterThan(gravity, 0)
    }

    func testGravity_lowestLifeIsNegative() {
        let gravity = LifeGravity.compute(playerLife: 10, allLives: [40, 30, 20, 10])
        XCTAssertLessThan(gravity, 0)
    }

    func testGravity_allEqualIsZero() {
        let gravity = LifeGravity.compute(playerLife: 40, allLives: [40, 40, 40, 40])
        XCTAssertEqual(gravity, 0, accuracy: 0.01)
    }

    func testGravity_clampedToRange() {
        let gravity = LifeGravity.compute(playerLife: 100, allLives: [100, 1, 1, 1])
        XCTAssertLessThanOrEqual(gravity, 1.0)
        XCTAssertGreaterThanOrEqual(gravity, -1.0)
    }

    // MARK: - Damage ripple

    func testRipple_adjacentTileGetsStrongerEffect() {
        let adjacent = DamageRipple.attenuate(damage: 10, distance: 1)
        let diagonal = DamageRipple.attenuate(damage: 10, distance: 2)
        XCTAssertGreaterThan(adjacent, diagonal)
    }

    func testRipple_belowThresholdReturnsZero() {
        let ripple = DamageRipple.attenuate(damage: 3, distance: 1)
        XCTAssertEqual(ripple, 0.0)
    }

    func testRipple_scalesWithDamage() {
        let small = DamageRipple.attenuate(damage: 5, distance: 1)
        let large = DamageRipple.attenuate(damage: 15, distance: 1)
        XCTAssertGreaterThan(large, small)
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `xcodebuild test -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' -only-testing:CommanderTimerTests/BattlefieldEnvironmentTests 2>&1 | tail -20`

Expected: Build failure — types not found.

- [ ] **Step 3: Implement BattlefieldEnvironment**

```swift
// CommanderTimer/Models/BattlefieldEnvironment.swift
import SwiftUI
import Combine

// MARK: - BattlefieldTension

enum BattlefieldTension {
    /// Computes battlefield tension (0.0–1.0) from current game state.
    /// Factors: lowest life total, turn count, how many players eliminated.
    static func compute(
        lives: [Int],
        turnNumber: Int,
        aliveCount: Int,
        totalCount: Int
    ) -> Float {
        guard !lives.isEmpty else { return 0 }

        let lowestLife = Float(lives.min() ?? 40)
        let startingLife: Float = 40.0

        // Life pressure: 0 when all at 40, approaches 1 as lowest life nears 0
        let lifePressure = max(0, 1.0 - (lowestLife / startingLife))

        // Turn pressure: slow ramp, reaches 0.3 around turn 10
        let turnPressure = min(0.3, Float(turnNumber) / 33.0)

        // Elimination pressure: huge jump when players start dying
        let eliminatedCount = totalCount - aliveCount
        let eliminationPressure: Float
        if totalCount <= 2 {
            eliminationPressure = 0
        } else {
            eliminationPressure = Float(eliminatedCount) / Float(totalCount - 1) * 0.5
        }

        // Final showdown bonus: 2 players left, both below 15
        let showdownBonus: Float
        if aliveCount == 2 && totalCount > 2 && lowestLife < 15 {
            showdownBonus = 0.2
        } else {
            showdownBonus = 0
        }

        let raw = lifePressure * 0.4 + turnPressure + eliminationPressure + showdownBonus
        return min(1.0, max(0.0, raw))
    }
}

// MARK: - LifeGravity

enum LifeGravity {
    /// Computes gravity for a single player (-1.0 to 1.0).
    /// Positive = dominant (particles pull inward). Negative = threatened (particles leak outward).
    static func compute(playerLife: Int, allLives: [Int]) -> Float {
        guard allLives.count > 1 else { return 0 }
        let avg = Float(allLives.reduce(0, +)) / Float(allLives.count)
        guard avg > 0 else { return 0 }
        let deviation = (Float(playerLife) - avg) / avg
        return min(1.0, max(-1.0, deviation))
    }
}

// MARK: - DamageRipple

struct DamageRippleEvent: Identifiable {
    let id = UUID()
    let originSeat: Int
    let damage: Int
    let timestamp: Date
}

enum DamageRipple {
    static let damageThreshold = 5

    /// Returns ripple strength (0.0–1.0) for a tile at given distance from damage source.
    /// Distance 1 = adjacent, 2 = diagonal. Returns 0 if damage below threshold.
    static func attenuate(damage: Int, distance: Int) -> Float {
        guard damage >= damageThreshold else { return 0 }
        let baseMagnitude = min(1.0, Float(damage) / 20.0)
        let distanceFalloff: Float = distance <= 1 ? 1.0 : 0.4
        return baseMagnitude * distanceFalloff
    }
}

// MARK: - BattlefieldEnvironment

@MainActor
final class BattlefieldEnvironment: ObservableObject {
    @Published var tension: Float = 0
    @Published var ripples: [DamageRippleEvent] = []

    func update(players: [PlayerState], turnNumber: Int) {
        let alivePlayers = players.filter { !$0.isEliminated }
        tension = BattlefieldTension.compute(
            lives: alivePlayers.map(\.life),
            turnNumber: turnNumber,
            aliveCount: alivePlayers.count,
            totalCount: players.count
        )
    }

    func emitRipple(fromSeat seat: Int, damage: Int) {
        guard damage >= DamageRipple.damageThreshold else { return }
        let event = DamageRippleEvent(originSeat: seat, damage: damage, timestamp: Date())
        ripples.append(event)

        // Auto-cleanup after animation duration
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.8))
            ripples.removeAll { $0.id == event.id }
        }
    }

    func gravity(for playerLife: Int, allLives: [Int]) -> Float {
        LifeGravity.compute(playerLife: playerLife, allLives: allLives)
    }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `xcodebuild test -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' -only-testing:CommanderTimerTests/BattlefieldEnvironmentTests 2>&1 | tail -20`

Expected: All 11 tests pass.

- [ ] **Step 5: Commit**

```bash
git add CommanderTimer/Models/BattlefieldEnvironment.swift CommanderTimerTests/BattlefieldEnvironmentTests.swift
git commit -m "feat: add BattlefieldEnvironment with tension, gravity, and ripple computation"
```

---

## Task 3: Metal Shader — Energy Field

**Files:**
- Create: `CommanderTimer/Shaders/EnergyField.metal`

The core visual shader. Uses simplex noise for the nebula and Voronoi edges for energy veins. Takes uniforms for time, intensity, colors, temperament, tension, touch position, and ripple.

**Important:** After creating this file, it must be added to the Xcode project's Compile Sources build phase. The engineer should open the project in Xcode and add the `.metal` file to the CommanderTimer target.

- [ ] **Step 1: Create the Metal shader file**

```metal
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

// MARK: - Main Shader

[[ stitchable ]]
half4 energyField(
    float2 position,
    half4 currentColor,
    float2 size,
    float time,
    float intensity,        // 0.0–1.0 from VisualPriority
    float tension,          // 0.0–1.0 from BattlefieldTension
    half4 color1,           // primaryHex
    half4 color2,           // secondaryHex
    float temperament,      // 0.0–1.0 derived from color relationship
    float gravity,          // -1.0–1.0 from LifeGravity
    float breathPhase,      // per-tile phase offset for breathing
    float2 touchPos,        // normalized touch position (-1 = no touch)
    float2 rippleOrigin,    // normalized ripple source (-1 = no ripple)
    float rippleStrength,   // 0.0–1.0
    float rippleTime        // 0.0–1.0 animation progress
) {
    float2 uv = position / size;

    // Breathing modulation: slow sine wave with per-tile phase offset
    float breathCycle = 8.0 + temperament * 4.0; // 8-12s depending on temperament
    float breath = sin(time / breathCycle * 2.0 * M_PI_F + breathPhase) * 0.5 + 0.5;
    float breathIntensity = mix(0.85, 1.0, breath);

    // Speed modulation from tension
    float speedMult = 1.0 + tension * 0.4;
    float animTime = time * speedMult;

    // Touch attraction: warp UV toward touch point
    if (touchPos.x >= 0.0) {
        float2 toTouch = touchPos - uv;
        float touchDist = length(toTouch);
        float touchPull = exp(-touchDist * 4.0) * 0.08;
        uv += normalize(toTouch) * touchPull;
    }

    // Gravity warp: positive pulls inward, negative pushes outward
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

    // Scale UV for noise sampling
    float2 noiseUV = uv * 3.0;

    // Nebula layer: multi-octave noise
    float nebula = fbm(noiseUV, animTime) * 0.5 + 0.5;

    // Vein layer: Voronoi edges
    float veinScale = 4.0 + temperament * 2.0; // denser veins for high-temperament
    float edge = voronoiEdge(uv * veinScale, animTime);
    float vein = smoothstep(0.0, 0.08 + (1.0 - intensity) * 0.1, edge);
    vein = 1.0 - vein; // invert so veins are bright

    // Color mixing: blend between primary and secondary based on nebula
    half4 baseColor = mix(color1, color2, half(nebula));

    // Vein brightness scales with intensity
    float veinBrightness = vein * (0.15 + intensity * 0.5) * breathIntensity;

    // Compose: dark base + colored nebula + bright veins
    half4 darkBase = half4(0.04h, 0.04h, 0.06h, 1.0h);
    half nebulaStrength = half(0.25 + intensity * 0.25) * half(breathIntensity);
    half4 result = mix(darkBase, baseColor, nebulaStrength);
    result += baseColor * half(veinBrightness);

    // Inner glow: radial brightness from center, modulated by breath
    float centerDist = distance(uv, float2(0.4, 0.3));
    float innerGlow = exp(-centerDist * 3.0) * (0.05 + intensity * 0.15) * breathIntensity;
    result += half4(half3(baseColor.rgb * half(innerGlow)), 0.0h);

    // Ripple flash overlay
    if (rippleOrigin.x >= 0.0 && rippleStrength > 0.0) {
        float rFlash = rippleWave(uv, rippleOrigin, rippleTime, rippleStrength);
        result += half4(half3(1.0h), 0.0h) * half(rFlash * 0.3);
    }

    result.a = 1.0h;
    return result;
}
```

- [ ] **Step 2: Verify the shader compiles**

Open the Xcode project, add `EnergyField.metal` to the CommanderTimer target's Compile Sources, and build:

Run: `xcodebuild build -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -10`

Expected: Build succeeds with no shader compilation errors.

- [ ] **Step 3: Commit**

```bash
git add CommanderTimer/Shaders/EnergyField.metal
git commit -m "feat: add Metal energy field shader with noise, veins, breathing, ripples"
```

---

## Task 4: ShaderBackgroundView — SwiftUI Wrapper

**Files:**
- Create: `CommanderTimer/Views/Battlefield/ShaderBackgroundView.swift`

Wraps the Metal shader into a SwiftUI view using `.colorEffect()` modifier from ShaderLibrary (iOS 17+).

- [ ] **Step 1: Create ShaderBackgroundView**

```swift
// CommanderTimer/Views/Battlefield/ShaderBackgroundView.swift
import SwiftUI

struct ShaderBackgroundView: View {
    let primaryHex: String
    let secondaryHex: String
    let time: Double
    let intensity: Float
    let tension: Float
    let gravity: Float
    let breathPhase: Float
    let touchPosition: CGPoint? // nil = no touch
    let rippleOrigin: CGPoint?  // nil = no ripple
    let rippleStrength: Float
    let rippleTime: Float

    private var temperament: Float {
        ThemeTemperament.compute(primaryHex: primaryHex, secondaryHex: secondaryHex)
    }

    private var color1: Color { Color(hex: primaryHex) }
    private var color2: Color { Color(hex: secondaryHex) }

    private var touchArg: SIMD2<Float> {
        guard let tp = touchPosition else { return SIMD2<Float>(-1, -1) }
        return SIMD2<Float>(Float(tp.x), Float(tp.y))
    }

    private var rippleOriginArg: SIMD2<Float> {
        guard let ro = rippleOrigin else { return SIMD2<Float>(-1, -1) }
        return SIMD2<Float>(Float(ro.x), Float(ro.y))
    }

    var body: some View {
        TimelineView(.animation) { timeline in
            let elapsed = time + timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10000)
            Rectangle()
                .fill(Color(hex: primaryHex).opacity(0.3))
                .colorEffect(
                    ShaderLibrary.energyField(
                        .float2(0, 0), // size — filled by modifier
                        .float(Float(elapsed)),
                        .float(intensity),
                        .float(tension),
                        .color(color1),
                        .color(color2),
                        .float(temperament),
                        .float(gravity),
                        .float(breathPhase),
                        .float2(touchArg.x, touchArg.y),
                        .float2(rippleOriginArg.x, rippleOriginArg.y),
                        .float(rippleStrength),
                        .float(rippleTime)
                    )
                )
        }
    }
}

// MARK: - ThemeTemperament

enum ThemeTemperament {
    /// Computes temperament (0.0–1.0) from the hue/saturation distance between two hex colors.
    /// High value = high contrast (complementary). Low value = analogous.
    static func compute(primaryHex: String, secondaryHex: String) -> Float {
        let c1 = UIColor(Color(hex: primaryHex))
        let c2 = UIColor(Color(hex: secondaryHex))

        var h1: CGFloat = 0, s1: CGFloat = 0, b1: CGFloat = 0
        var h2: CGFloat = 0, s2: CGFloat = 0, b2: CGFloat = 0
        c1.getHue(&h1, saturation: &s1, brightness: &b1, alpha: nil)
        c2.getHue(&h2, saturation: &s2, brightness: &b2, alpha: nil)

        // Hue distance on circular scale (0-0.5)
        var hueDist = abs(Float(h1 - h2))
        if hueDist > 0.5 { hueDist = 1.0 - hueDist }
        let normalizedHueDist = hueDist / 0.5 // 0-1

        // Saturation difference
        let satDist = abs(Float(s1 - s2))

        // Weighted combination
        return min(1.0, normalizedHueDist * 0.7 + satDist * 0.3)
    }
}
```

- [ ] **Step 2: Verify it builds**

Run: `xcodebuild build -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -10`

Expected: Build succeeds. The `.colorEffect` modifier requires that the Metal shader's `[[ stitchable ]]` function signature matches SwiftUI's expectations. If the build fails on the shader call, check that the argument count and types match (the `position` and `currentColor` params are provided automatically by `.colorEffect`).

- [ ] **Step 3: Commit**

```bash
git add CommanderTimer/Views/Battlefield/ShaderBackgroundView.swift
git commit -m "feat: add ShaderBackgroundView wrapping Metal energy field for SwiftUI"
```

---

## Task 5: Replace Tile Background with Shader

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileBackgroundView.swift`

Replace the static gradient backgrounds with the new shader view. Keep the custom-image path but overlay the shader on top.

- [ ] **Step 1: Read the current file**

Read: `CommanderTimer/Views/Battlefield/BattlefieldTileBackgroundView.swift` (already known — 42 lines)

- [ ] **Step 2: Replace the implementation**

```swift
// CommanderTimer/Views/Battlefield/BattlefieldTileBackgroundView.swift
import SwiftUI

struct BattlefieldTileBackgroundView: View {
    let player: PlayerState
    var intensity: Float = 0.15
    var tension: Float = 0
    var gravity: Float = 0
    var breathPhase: Float = 0
    var touchPosition: CGPoint? = nil
    var rippleOrigin: CGPoint? = nil
    var rippleStrength: Float = 0
    var rippleTime: Float = 0

    var body: some View {
        if let uiImage = ThemeImageStore.shared.uiImage(for: player.theme.imageAssetID) {
            ZStack {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()

                ShaderBackgroundView(
                    primaryHex: player.theme.primaryHex,
                    secondaryHex: player.theme.secondaryHex,
                    time: 0,
                    intensity: intensity,
                    tension: tension,
                    gravity: gravity,
                    breathPhase: breathPhase,
                    touchPosition: touchPosition,
                    rippleOrigin: rippleOrigin,
                    rippleStrength: rippleStrength,
                    rippleTime: rippleTime
                )
                .opacity(0.6) // let the custom image show through
            }
        } else {
            ShaderBackgroundView(
                primaryHex: player.theme.primaryHex,
                secondaryHex: player.theme.secondaryHex,
                time: 0,
                intensity: intensity,
                tension: tension,
                gravity: gravity,
                breathPhase: breathPhase,
                touchPosition: touchPosition,
                rippleOrigin: rippleOrigin,
                rippleStrength: rippleStrength,
                rippleTime: rippleTime
            )
        }
    }
}
```

- [ ] **Step 3: Verify it builds and the shader renders**

Run: `xcodebuild build -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -10`

Expected: Build succeeds. Launch on simulator to visually confirm tiles show animated energy fields instead of flat gradients.

- [ ] **Step 4: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldTileBackgroundView.swift
git commit -m "feat: replace static gradient tile backgrounds with Metal energy field shader"
```

---

## Task 6: Edge Glow & Depth

**Files:**
- Create: `CommanderTimer/Views/Battlefield/TileEdgeGlowView.swift`
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift`

Replace the single `.stroke` border with layered inner edge + mid glow + outer shadow.

- [ ] **Step 1: Create TileEdgeGlowView**

```swift
// CommanderTimer/Views/Battlefield/TileEdgeGlowView.swift
import SwiftUI

struct TileEdgeGlowView: View {
    let primaryColor: Color
    let intensity: Float
    let breathValue: CGFloat // 0-1 breathing animation value

    private var glowOpacity: Double {
        Double(0.1 + intensity * 0.5) * (0.8 + breathValue * 0.2)
    }

    var body: some View {
        ZStack {
            // Inner edge: crisp 1px boundary
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(primaryColor.opacity(0.3), lineWidth: 1)

            // Mid edge: soft glow
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(primaryColor.opacity(glowOpacity), lineWidth: 4)
                .blur(radius: 3)

            // Additional bloom for high intensity
            if intensity > 0.5 {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(primaryColor.opacity(Double(intensity - 0.5) * 0.3), lineWidth: 8)
                    .blur(radius: 8)
            }
        }
        .allowsHitTesting(false)
    }
}
```

- [ ] **Step 2: Integrate into BattlefieldTile**

In `BattlefieldTileViews.swift`, replace the existing `.overlay(RoundedRectangle(...).stroke(...))` block (lines 245-265) with:

Find the existing overlay block that starts with:
```swift
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(
                        isRouletteWinner
```

Replace it with:
```swift
            .overlay(
                TileEdgeGlowView(
                    primaryColor: edgeColor,
                    intensity: currentPriority.shaderIntensity,
                    breathValue: activePulse ? 1.0 : 0.0
                )
            )
```

Add a computed property for `edgeColor` and `currentPriority` to the tile (above `body`):

```swift
    private var currentPriority: VisualPriority {
        VisualPriority.resolve(
            isEliminated: player.isEliminated,
            isGameWinner: isGameWinner,
            isClockCritical: isClockCritical,
            isClockLow: isClockLow,
            activeMilestone: activeMilestone,
            isRouletteWinner: isRouletteWinner,
            isActive: isActive,
            hasPriority: store.state.priorityPlayerID == player.id,
            isRouletteHighlighted: isRouletteHighlighted
        )
    }

    private var edgeColor: Color {
        switch currentPriority {
        case .critical:
            return player.isEliminated ? Arcane.bloodRose : Arcane.relicGold
        case .urgent:
            return Arcane.bloodRose
        case .alert:
            if isClockLow { return Arcane.relicGold }
            if isRouletteWinner { return Arcane.relicGold }
            return Arcane.violet
        case .active:
            return Arcane.violet
        case .ambient:
            return Color(hex: player.theme.primaryHex)
        }
    }
```

- [ ] **Step 3: Remove the old `.shadow()` modifier**

Also replace the `.shadow(...)` block (lines 266-275) with:

```swift
            .shadow(
                color: edgeColor.opacity(Double(currentPriority.shaderIntensity) * 0.4),
                radius: CGFloat(8 + currentPriority.shaderIntensity * 12)
            )
```

- [ ] **Step 4: Verify it builds**

Run: `xcodebuild build -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -10`

Expected: Build succeeds.

- [ ] **Step 5: Commit**

```bash
git add CommanderTimer/Views/Battlefield/TileEdgeGlowView.swift CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: replace flat tile border with layered edge glow driven by VisualPriority"
```

---

## Task 7: Dynamic Divider System

**Files:**
- Create: `CommanderTimer/Shaders/DividerEnergy.metal`
- Create: `CommanderTimer/Views/Battlefield/DividerView.swift`
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldBoardViews.swift`

Replace the plain gap between tiles with an energy-line divider that responds to game state.

- [ ] **Step 1: Create the divider shader**

```metal
// CommanderTimer/Shaders/DividerEnergy.metal
#include <metal_stdlib>
using namespace metal;

// Simplified noise for divider lines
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
    float tension,      // 0.0–1.0
    half4 baseColor,    // neutral divider color
    float flowProgress, // -1 = no flow, 0-1 = energy flowing along divider
    half4 flowColor,    // color of the energy flow
    float pulseStrength // 0-1 for event pulses (elimination, priority)
) {
    float2 uv = position / size;

    // Base energy line: noise-modulated brightness along the divider
    float lineNoise = noise2d(float2(uv.x * 8.0 + time * 0.3, uv.y * 8.0 + time * 0.2));
    float baseBrightness = 0.03 + tension * 0.12;
    float noisyLine = baseBrightness * (0.7 + lineNoise * 0.6);

    half4 result = half4(0.0h, 0.0h, 0.0h, 1.0h);
    result += baseColor * half(noisyLine);

    // Tension crackle: at high tension, occasional bright sparks
    if (tension > 0.6) {
        float sparkNoise = noise2d(float2(uv.x * 20.0 + time * 2.0, uv.y * 20.0));
        float sparkThreshold = 1.0 - (tension - 0.6) * 0.5;
        if (sparkNoise > sparkThreshold) {
            result += baseColor * half((sparkNoise - sparkThreshold) * 3.0);
        }
    }

    // Flow animation: energy traveling along the divider
    if (flowProgress >= 0.0) {
        // Determine flow axis (longer dimension = flow direction)
        float flowAxis = size.x > size.y ? uv.x : uv.y;
        float flowWidth = 0.2;
        float flowEdge = smoothstep(flowProgress - flowWidth, flowProgress, flowAxis)
                       * smoothstep(flowProgress + flowWidth, flowProgress, flowAxis);
        result += flowColor * half(flowEdge * 0.6);
    }

    // Pulse overlay (for events like elimination, priority)
    if (pulseStrength > 0.0) {
        result += flowColor * half(pulseStrength * 0.4);
    }

    return result;
}
```

- [ ] **Step 2: Create DividerView**

```swift
// CommanderTimer/Views/Battlefield/DividerView.swift
import SwiftUI

enum DividerAxis {
    case horizontal
    case vertical
}

struct DividerView: View {
    let axis: DividerAxis
    let tension: Float
    var flowProgress: Float = -1  // -1 = no flow, 0-1 = flowing
    var flowColor: Color = Arcane.violet
    var pulseStrength: Float = 0
    var pulseColor: Color = Arcane.bloodRose

    static let thickness: CGFloat = 8

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = Float(timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10000))
            Rectangle()
                .fill(Color.black)
                .colorEffect(
                    ShaderLibrary.dividerEnergy(
                        .float2(0, 0),
                        .float(time),
                        .float(tension),
                        .color(Arcane.lavender),
                        .float(flowProgress),
                        .color(flowColor),
                        .float(pulseStrength)
                    )
                )
        }
        .frame(
            width: axis == .vertical ? DividerView.thickness : nil,
            height: axis == .horizontal ? DividerView.thickness : nil
        )
    }
}
```

- [ ] **Step 3: Integrate dividers into BattlefieldBoard**

In `BattlefieldBoardViews.swift`, change `private let divider: CGFloat = 4` to:

```swift
    private let divider: CGFloat = DividerView.thickness
```

Replace the `HStack(spacing: divider)` and `VStack(spacing: divider)` patterns with explicit divider views. For the 4-player layout (lines 55-64), replace:

```swift
                case 4:
                    VStack(spacing: divider) {
                        HStack(spacing: divider) {
                            tile(for: 0, edge: .top, size: size)
                            tile(for: 1, edge: .top, size: size)
                        }
                        HStack(spacing: divider) {
                            tile(for: 3, edge: .bottom, size: size)
                            tile(for: 2, edge: .bottom, size: size)
                        }
                    }
```

with:

```swift
                case 4:
                    VStack(spacing: 0) {
                        HStack(spacing: 0) {
                            tile(for: 0, edge: .top, size: size)
                            DividerView(axis: .vertical, tension: tension)
                            tile(for: 1, edge: .top, size: size)
                        }
                        DividerView(axis: .horizontal, tension: tension)
                        HStack(spacing: 0) {
                            tile(for: 3, edge: .bottom, size: size)
                            DividerView(axis: .vertical, tension: tension)
                            tile(for: 2, edge: .bottom, size: size)
                        }
                    }
```

Apply the same pattern to the 2-player layout (lines 41-51) and the 3-player `ghostAwareFourGrid` (lines 147-162).

Add a `tension` property to `BattlefieldBoard`:

```swift
    var tension: Float = 0
```

- [ ] **Step 4: Verify it builds**

Run: `xcodebuild build -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -10`

Expected: Build succeeds. Add `DividerEnergy.metal` to the Xcode target if not auto-discovered.

- [ ] **Step 5: Commit**

```bash
git add CommanderTimer/Shaders/DividerEnergy.metal CommanderTimer/Views/Battlefield/DividerView.swift CommanderTimer/Views/Battlefield/BattlefieldBoardViews.swift
git commit -m "feat: add dynamic energy dividers between battlefield tiles"
```

---

## Task 8: Inject BattlefieldEnvironment into View Hierarchy

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldViews.swift`
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldBoardViews.swift`
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift`

Wire up the BattlefieldEnvironment as an EnvironmentObject so tiles can read tension, emit ripples, and compute gravity.

- [ ] **Step 1: Create and inject BattlefieldEnvironment in BattlefieldScreen**

In `BattlefieldViews.swift`, add a `@StateObject`:

```swift
    @StateObject private var battlefieldEnv = BattlefieldEnvironment()
```

After the `.statusBarHidden(true)` modifier, add:

```swift
        .environmentObject(battlefieldEnv)
        .onChange(of: store.state.players.map(\.life)) { _, _ in
            battlefieldEnv.update(
                players: store.state.players,
                turnNumber: store.state.turnNumber
            )
        }
        .onChange(of: store.state.turnNumber) { _, _ in
            battlefieldEnv.update(
                players: store.state.players,
                turnNumber: store.state.turnNumber
            )
        }
        .onAppear {
            battlefieldEnv.update(
                players: store.state.players,
                turnNumber: store.state.turnNumber
            )
        }
```

- [ ] **Step 2: Read tension in BattlefieldBoard**

In `BattlefieldBoardViews.swift`, replace the `var tension: Float = 0` property added in Task 7 with:

```swift
    @EnvironmentObject private var battlefieldEnv: BattlefieldEnvironment

    private var tension: Float { battlefieldEnv.tension }
```

- [ ] **Step 3: Read environment in BattlefieldTile**

In `BattlefieldTileViews.swift`, add:

```swift
    @EnvironmentObject private var battlefieldEnv: BattlefieldEnvironment
```

Add a computed property for gravity:

```swift
    private var gravity: Float {
        let allLives = store.state.players.filter { !$0.isEliminated }.map(\.life)
        return battlefieldEnv.gravity(for: player.life, allLives: allLives)
    }
```

Pass `intensity`, `tension`, `gravity`, and `breathPhase` to `BattlefieldTileBackgroundView`. Add a `@State private var breathPhase: Float` initialized randomly in `.onAppear`:

```swift
    @State private var breathPhase: Float = Float.random(in: 0...(2 * .pi))
```

Update the `BattlefieldTileBackgroundView` call in the ZStack body:

```swift
                BattlefieldTileBackgroundView(
                    player: player,
                    intensity: currentPriority.shaderIntensity,
                    tension: battlefieldEnv.tension,
                    gravity: gravity,
                    breathPhase: breathPhase
                )
```

- [ ] **Step 4: Emit damage ripples on life loss**

In the `.onChange(of: player.life)` handler in `BattlefieldTileViews.swift`, after the `guard delta != 0` line, add:

```swift
                if delta < 0 {
                    battlefieldEnv.emitRipple(fromSeat: player.seat, damage: abs(delta))
                }
```

- [ ] **Step 5: Verify it builds and run existing tests**

Run: `xcodebuild build -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -10`

Then run all tests to ensure no regressions:

Run: `xcodebuild test -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -30`

Expected: Build succeeds, all existing tests pass.

- [ ] **Step 6: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldViews.swift CommanderTimer/Views/Battlefield/BattlefieldBoardViews.swift CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: inject BattlefieldEnvironment for tension, gravity, and ripple data flow"
```

---

## Task 9: Breathing Rhythm & Player Energy Signature

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift`

The breathing rhythm and energy signature are already structurally in place (breathPhase feeds the shader, temperament is computed in ShaderBackgroundView). This task adds the SwiftUI-side breathing animation that modulates the edge glow and particle spawn rate.

- [ ] **Step 1: Add breathing state and animation**

In `BattlefieldTileViews.swift`, add a state variable:

```swift
    @State private var breathValue: CGFloat = 0
```

In the `.onAppear` block (around line 373), add:

```swift
                if !reduceMotion {
                    let breathDuration = isActive ? 4.5 : Double.random(in: 8...12)
                    withAnimation(.easeInOut(duration: breathDuration).repeatForever(autoreverses: true)) {
                        breathValue = 1.0
                    }
                }
```

In the `.onChange(of: isActive)` handler, update the breathing speed when becoming active:

After `activePulse = true` inside the active branch, add:

```swift
                    withAnimation(.easeInOut(duration: 4.5).repeatForever(autoreverses: true)) {
                        breathValue = 1.0
                    }
```

- [ ] **Step 2: Wire breathValue to TileEdgeGlowView**

Update the `TileEdgeGlowView` overlay to pass `breathValue`:

```swift
                TileEdgeGlowView(
                    primaryColor: edgeColor,
                    intensity: currentPriority.shaderIntensity,
                    breathValue: breathValue
                )
```

- [ ] **Step 3: Modulate ambient particle spawn rate with breath**

In the `spawnAmbientParticles()` async function, replace the fixed sleep interval:

```swift
            try? await Task.sleep(for: .seconds(Double.random(in: 0.5...1.0)))
```

with a breath-modulated interval:

```swift
            let baseInterval = Double.random(in: 0.5...1.0)
            let breathMod = 1.0 - Double(breathValue) * 0.3 // faster at peak breath
            try? await Task.sleep(for: .seconds(baseInterval * breathMod))
```

- [ ] **Step 4: Verify it builds**

Run: `xcodebuild build -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -10`

Expected: Build succeeds.

- [ ] **Step 5: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: add desynchronized breathing rhythm modulating edge glow and particles"
```

---

## Task 10: Graduated Life Change Choreography

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift`

Replace the uniform life-change reaction with graduated minor/moderate/massive sequences.

- [ ] **Step 1: Refactor the life change handler**

In `BattlefieldTileViews.swift`, replace the entire `.onChange(of: player.life)` handler (lines 305-372) with:

```swift
            .onChange(of: player.life) { oldValue, newValue in
                let delta = newValue - oldValue
                guard delta != 0 else { return }
                lifeDelta = delta
                let magnitude = abs(delta)

                // Emit ripple for damage
                if delta < 0 {
                    battlefieldEnv.emitRipple(fromSeat: player.seat, damage: magnitude)
                }

                // Show delta overlay
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) {
                    lifeFlash = true
                    showDelta = true
                }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.4).delay(0.15)) {
                    lifeFlash = false
                }

                guard !reduceMotion else {
                    withAnimation(.easeOut(duration: 0.3).delay(1.2)) { showDelta = false }
                    return
                }

                let isGain = delta > 0
                let now = Date()

                if magnitude <= 2 {
                    // MINOR: small particle puff, subtle bounce
                    for _ in 0..<5 {
                        let angle = CGFloat.random(in: 0...(2 * .pi))
                        particles.append(Particle(
                            x: 0.5 + CGFloat.random(in: -0.03...0.03),
                            y: 0.5 + CGFloat.random(in: -0.03...0.03),
                            vx: cos(angle) * 0.1,
                            vy: sin(angle) * 0.1 + (isGain ? -0.05 : 0.05),
                            birth: now,
                            lifetime: 0.5,
                            size: CGFloat.random(in: 2...4),
                            color: isGain ? Arcane.etherBlue : Arcane.bloodRose,
                            startOpacity: CGFloat.random(in: 0.4...0.7)
                        ))
                    }
                } else if magnitude <= 9 {
                    // MODERATE: directional burst, edge glow flare
                    let count = min(magnitude, 10) + 5
                    for _ in 0..<count {
                        let angle = CGFloat.random(in: 0...(2 * .pi))
                        let speed = CGFloat.random(in: 0.15...0.4)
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
                    }
                } else {
                    // MASSIVE (10+): explosion, varied sizes, crack flash, heavy shake
                    let count = min(magnitude, 20) + 10
                    for _ in 0..<count {
                        let angle = CGFloat.random(in: 0...(2 * .pi))
                        let speed = CGFloat.random(in: 0.2...0.6)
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
                    }

                    // Heavy shake for massive damage
                    if !isGain {
                        let shakeIntensity = CGFloat(min(magnitude, 25)) / 25.0 * 12.0
                        let angle = CGFloat.random(in: 0...(2 * .pi))
                        shakeOffset = CGSize(
                            width: cos(angle) * shakeIntensity,
                            height: sin(angle) * shakeIntensity
                        )
                        withAnimation(.spring(duration: 0.5, bounce: 0.35)) {
                            shakeOffset = .zero
                        }
                    }
                }

                // Shake for moderate+ damage (existing behavior, but only for 5-9 range)
                if !isGain && magnitude >= 5 && magnitude <= 9 {
                    let intensity = CGFloat(magnitude) / 20.0 * 8.0
                    let angle = CGFloat.random(in: 0...(2 * .pi))
                    shakeOffset = CGSize(
                        width: cos(angle) * intensity,
                        height: sin(angle) * intensity
                    )
                    withAnimation(.spring(duration: 0.4, bounce: 0.3)) {
                        shakeOffset = .zero
                    }
                }

                // Milestones (unchanged)
                let newMilestone: MilestoneType? = {
                    if newValue > 40 && oldValue <= 40 { return .golden }
                    if newValue < 10 && oldValue >= 10 { return .danger }
                    if newValue == 1 { return .critical }
                    return nil
                }()
                if let milestone = newMilestone {
                    withAnimation(.spring(duration: 0.4, bounce: 0.3)) {
                        activeMilestone = milestone
                    }
                    switch milestone {
                    case .golden: store.playFeedback(.success)
                    case .danger: store.playFeedback(.warning)
                    case .critical: store.playFeedback(.error)
                    }
                    Task { @MainActor in
                        try? await Task.sleep(for: .seconds(milestone == .critical ? 1.5 : 1.0))
                        withAnimation(.easeOut(duration: 0.3)) {
                            activeMilestone = nil
                        }
                    }
                }

                withAnimation(.easeOut(duration: 0.3).delay(1.2)) {
                    showDelta = false
                }
            }
```

- [ ] **Step 2: Verify it builds**

Run: `xcodebuild build -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -10`

Expected: Build succeeds.

- [ ] **Step 3: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: graduated life change choreography — minor/moderate/massive sequences"
```

---

## Task 11: Visual Priority Overlay Suppression

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileOverlayViews.swift`
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift`

Make the overlay system respect VisualPriority so effects don't stack.

- [ ] **Step 1: Add priority parameter to BattlefieldTileNormalModeOverlays**

In `BattlefieldTileOverlayViews.swift`, add a property:

```swift
    let priority: VisualPriority
```

Wrap the clock warning overlays (lines 98-106) in a priority check:

```swift
        if priority < .urgent {
            if isClockCritical {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Arcane.bloodRose.opacity(clockPulse ? 0.12 : 0.04))
                    .allowsHitTesting(false)
            } else if isClockLow {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Arcane.relicGold.opacity(0.06))
                    .allowsHitTesting(false)
            }
        }
```

Wrap the roulette overlay (lines 108-127) similarly:

```swift
        if priority < .alert {
            if isRouletteHighlighted {
                // existing roulette overlay code
            }
        }
```

- [ ] **Step 2: Pass priority at the call site**

In `BattlefieldTileViews.swift`, update the `BattlefieldTileNormalModeOverlays` call to include:

```swift
                    BattlefieldTileNormalModeOverlays(
                        showDelta: showDelta,
                        lifeDelta: lifeDelta,
                        edge: edge,
                        hasMonarch: store.state.tokens.monarchID == player.id,
                        hasInitiative: store.state.tokens.initiativeID == player.id,
                        counters: nonZeroCounters,
                        lifeFlash: lifeFlash,
                        isClockCritical: isClockCritical,
                        isClockLow: isClockLow,
                        clockPulse: clockPulse,
                        isRouletteHighlighted: isRouletteHighlighted,
                        isRouletteWinner: isRouletteWinner,
                        milestone: activeMilestone,
                        priority: currentPriority
                    )
```

- [ ] **Step 3: Verify it builds**

Run: `xcodebuild build -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -10`

Expected: Build succeeds.

- [ ] **Step 4: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldTileOverlayViews.swift CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: overlay system respects VisualPriority tier suppression"
```

---

## Task 12: Turn Passage Choreography

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift`

Replace the simple sweep gradient with a two-part energy transfer animation.

- [ ] **Step 1: Add outgoing/incoming state**

Add state variables:

```swift
    @State private var turnTransitionPhase: TurnTransitionPhase = .idle

    private enum TurnTransitionPhase {
        case idle
        case outgoing  // this tile is losing active status
        case incoming  // this tile is gaining active status
    }
```

- [ ] **Step 2: Replace the isActive onChange handler**

Replace the `.onChange(of: isActive)` handler (lines 283-304) with:

```swift
            .onChange(of: isActive) { wasActive, nowActive in
                if nowActive {
                    // Incoming: energy wave arrival
                    turnTransitionPhase = .incoming
                    store.playFeedback(.tick)

                    if reduceMotion {
                        activePulse = true
                        turnTransitionPhase = .idle
                    } else {
                        // Sweep shader intensity up
                        sweepProgress = -0.3
                        withAnimation(.easeInOut(duration: 0.5)) {
                            sweepProgress = 1.3
                        }
                        // Stir ambient particles briefly
                        let now = Date()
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
                        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                            activePulse = true
                        }
                        // Settle transition phase
                        Task { @MainActor in
                            try? await Task.sleep(for: .seconds(0.6))
                            turnTransitionPhase = .idle
                        }
                    }
                } else if wasActive {
                    // Outgoing: energy exhale
                    turnTransitionPhase = .outgoing

                    if !reduceMotion {
                        // Particles drift outward as if released
                        let now = Date()
                        for _ in 0..<6 {
                            let angle = CGFloat.random(in: 0...(2 * .pi))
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
                        }
                    }

                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.4)) {
                        activePulse = false
                    }
                    Task { @MainActor in
                        try? await Task.sleep(for: .seconds(0.5))
                        turnTransitionPhase = .idle
                    }
                }
            }
```

- [ ] **Step 3: Verify it builds**

Run: `xcodebuild build -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -10`

Expected: Build succeeds.

- [ ] **Step 4: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: two-part turn passage choreography with energy exhale and arrival"
```

---

## Task 13: Elimination Fracture Sequence

**Files:**
- Create: `CommanderTimer/Views/Battlefield/EliminationFractureView.swift`
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift`

Replace the simple dark overlay with a shader-driven fracture effect.

- [ ] **Step 1: Create EliminationFractureView**

```swift
// CommanderTimer/Views/Battlefield/EliminationFractureView.swift
import SwiftUI

struct EliminationFractureView: View {
    let progress: CGFloat // 0 = intact, 1 = fully fractured
    let playerColor: Color

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = Float(timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10000))
            Canvas { context, size in
                // Draw fracture lines that expand with progress
                let lineCount = Int(progress * 12) + 2
                let center = CGPoint(x: size.width / 2, y: size.height / 2)

                for i in 0..<lineCount {
                    let angle = (Double(i) / Double(lineCount)) * .pi * 2
                        + Double(time) * 0.1
                    let length = progress * max(size.width, size.height) * 0.6
                        + CGFloat.random(in: -20...20)
                    let end = CGPoint(
                        x: center.x + cos(angle) * length,
                        y: center.y + sin(angle) * length
                    )

                    var path = Path()
                    path.move(to: center)

                    // Jagged line with random offsets
                    let segments = 5
                    for s in 1...segments {
                        let t = CGFloat(s) / CGFloat(segments)
                        let mid = CGPoint(
                            x: center.x + (end.x - center.x) * t + CGFloat.random(in: -8...8),
                            y: center.y + (end.y - center.y) * t + CGFloat.random(in: -8...8)
                        )
                        path.addLine(to: mid)
                    }

                    context.stroke(
                        path,
                        with: .color(playerColor.opacity(Double(progress) * 0.6)),
                        lineWidth: 1.5 + progress * 2
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }
}
```

- [ ] **Step 2: Integrate fracture into elimination overlay**

In `BattlefieldTileViews.swift`, find the elimination overlay block (the `if player.isEliminated` section, around lines 171-214). Add the fracture view before the dark overlay:

```swift
                if player.isEliminated {
                    // Fracture lines expanding from center
                    EliminationFractureView(
                        progress: defeatedAppear ? 1.0 : 0.0,
                        playerColor: Arcane.bloodRose
                    )

                    Arcane.void.opacity(defeatedAppear ? 0.8 : 0)
```

- [ ] **Step 3: Add cross-tile tremor on elimination**

In the `.onChange(of: player.isEliminated)` handler (lines 399-420), after the existing particle burst, add a ripple that affects other tiles:

```swift
                // Battlefield tremor: all tiles feel the elimination
                battlefieldEnv.emitRipple(fromSeat: player.seat, damage: 21)
```

(Using 21 to exceed the threshold and create a strong ripple effect.)

- [ ] **Step 4: Make elimination particles drain downward**

Replace the existing elimination particle spawn (lines 407-419) with downward-draining particles:

```swift
                guard !reduceMotion else { return }
                let now = Date()
                for _ in 0..<30 {
                    particles.append(Particle(
                        x: CGFloat.random(in: 0.1...0.9),
                        y: CGFloat.random(in: 0.2...0.6),
                        vx: CGFloat.random(in: -0.05...0.05),
                        vy: CGFloat.random(in: 0.1...0.35), // downward drain
                        birth: now,
                        lifetime: Double.random(in: 1.5...3.0),
                        size: CGFloat.random(in: 2...6),
                        color: [Arcane.bloodRose, Arcane.void, Color(hex: "#3A0A18")].randomElement()!,
                        startOpacity: CGFloat.random(in: 0.4...0.8)
                    ))
                }
```

- [ ] **Step 5: Verify it builds**

Run: `xcodebuild build -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -10`

Expected: Build succeeds.

- [ ] **Step 6: Commit**

```bash
git add CommanderTimer/Views/Battlefield/EliminationFractureView.swift CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: elimination fracture sequence with draining particles and battlefield tremor"
```

---

## Task 14: Victory Light Burst

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift`

Enhance the victory overlay with a radial light burst and cross-tile dimming.

- [ ] **Step 1: Add victory animation state**

Add state:

```swift
    @State private var victoryBurst = false
```

- [ ] **Step 2: Enhance the victory overlay**

Replace the existing `if isGameWinner` block (lines 216-241) with:

```swift
                if isGameWinner {
                    // Golden energy flood
                    Arcane.void.opacity(victoryBurst ? 0.6 : 0)

                    // Radial light burst
                    RadialGradient(
                        colors: [
                            Arcane.relicGold.opacity(victoryBurst ? 0.4 : 0),
                            Arcane.relicGold.opacity(victoryBurst ? 0.15 : 0),
                            .clear
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: victoryBurst ? 300 : 50
                    )

                    VStack(spacing: 6) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(Arcane.relicGold)
                            .shadow(color: Arcane.relicGold.opacity(0.8), radius: 16)
                        Text("VICTORY")
                            .font(Font.georgia(22, bold: true))
                            .tracking(3)
                            .foregroundStyle(Arcane.relicGold)
                            .shadow(color: Arcane.relicGold.opacity(0.8), radius: 16)
                        Text(player.victoryMessage)
                            .font(.palatino(13, italic: true))
                            .foregroundStyle(Arcane.cream.opacity(0.6))
                    }
                    .padding(20)
                    .multilineTextAlignment(.center)
                    .scaleEffect(victoryBurst ? 1.0 : 0.3)
                    .opacity(victoryBurst ? 1 : 0)
                    .onAppear {
                        if reduceMotion {
                            victoryBurst = true
                        } else {
                            // Golden particle explosion
                            let now = Date()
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
                            withAnimation(.spring(duration: 0.8, bounce: 0.25)) {
                                victoryBurst = true
                            }
                        }
                    }
                }
```

- [ ] **Step 3: Verify it builds**

Run: `xcodebuild build -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -10`

Expected: Build succeeds.

- [ ] **Step 4: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: victory light burst with radial expansion and golden particles"
```

---

## Task 15: Touch-Reactive Idle

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift`

Add a gesture overlay that tracks finger position and feeds it to the shader.

- [ ] **Step 1: Add touch tracking state**

Add state:

```swift
    @State private var touchPosition: CGPoint? = nil
```

- [ ] **Step 2: Add drag gesture overlay**

After the `.contentShape` modifier (around line 278), add a simultaneous gesture that doesn't interfere with existing tap/long-press:

```swift
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        // Normalize to 0-1 within the tile
                        guard let size = tileSizeForTouch else { return }
                        touchPosition = CGPoint(
                            x: value.location.x / size.width,
                            y: value.location.y / size.height
                        )
                    }
                    .onEnded { _ in
                        withAnimation(.easeOut(duration: 0.5)) {
                            touchPosition = nil
                        }
                    }
            )
```

Add a state to capture tile size:

```swift
    @State private var tileSizeForTouch: CGSize? = nil
```

At the start of the `GeometryReader` closure, add:

```swift
            .onAppear { tileSizeForTouch = geometry.size }
            .onChange(of: geometry.size) { _, newSize in tileSizeForTouch = newSize }
```

- [ ] **Step 3: Pass touchPosition to background view**

Update the `BattlefieldTileBackgroundView` call:

```swift
                BattlefieldTileBackgroundView(
                    player: player,
                    intensity: currentPriority.shaderIntensity,
                    tension: battlefieldEnv.tension,
                    gravity: gravity,
                    breathPhase: breathPhase,
                    touchPosition: touchPosition
                )
```

- [ ] **Step 4: Verify it builds**

Run: `xcodebuild build -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -10`

Expected: Build succeeds.

- [ ] **Step 5: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: touch-reactive idle state feeding finger position to shader"
```

---

## Task 16: Extended Sound Design

**Files:**
- Modify: `CommanderTimer/Services/FeedbackServices.swift`
- Modify: `CommanderTimer/Theme/ArcaneTheme.swift`

Add new procedural sounds for the choreographed events.

- [ ] **Step 1: Add new FeedbackEvent cases**

In `ArcaneTheme.swift`, update the `FeedbackEvent` enum:

```swift
enum FeedbackEvent {
    case success, tap, lightTap, impact, roll, warning, error, tick, doom
    case turnSweep      // harmonic handoff between tiles
    case heavyImpact    // massive damage (10+)
    case priorityGrab   // sharp percussive hit
    case victoryChord   // rising harmonic
}
```

- [ ] **Step 2: Add sound synthesis for new events**

In `FeedbackServices.swift`, in the `SoundManager` init where buffers are synthesized (around line 100-115), add:

```swift
            buffers["turnSweep"] = sweep(fmt: fmt)
            buffers["heavyImpact"] = impact(fmt: fmt)
            buffers["priorityGrab"] = snap(fmt: fmt)
            buffers["victoryChord"] = chord(fmt: fmt)
```

Add the synthesis methods after the existing `rattle` method:

```swift
    /// Frequency sweep: descending then ascending tone for turn handoff.
    private func sweep(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.35
        let frames = Int(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        let data = buf.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let progress = t / dur
            // Descend from 600Hz to 300Hz, then ascend to 900Hz
            let freq: Double
            if progress < 0.4 {
                freq = 600 - 300 * (progress / 0.4)
            } else {
                freq = 300 + 600 * ((progress - 0.4) / 0.6)
            }
            let envelope = Float(min(t / 0.005, max(0, 1 - (t - dur + 0.02) / 0.02)))
            data[i] = sin(Float(2.0 * .pi * freq * t)) * 0.12 * envelope
        }
        return buf
    }

    /// Low-frequency impact with resonance for massive damage.
    private func impact(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.25
        let frames = Int(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        let data = buf.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let freq = 80.0 + 40.0 * exp(-t * 8.0) // starts at 120Hz, drops to 80Hz
            let envelope = Float(exp(-t * 6.0))
            data[i] = sin(Float(2.0 * .pi * freq * t)) * 0.22 * envelope
        }
        return buf
    }

    /// Sharp percussive snap for priority grab.
    private func snap(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.08
        let frames = Int(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        let data = buf.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let freq = 1800.0 * exp(-t * 20.0) // sharp descending chirp
            let envelope = Float(exp(-t * 30.0))
            data[i] = sin(Float(2.0 * .pi * freq * t)) * 0.18 * envelope
        }
        return buf
    }

    /// Rising harmonic chord for victory.
    private func chord(fmt: AVAudioFormat) -> AVAudioPCMBuffer {
        let dur = 0.6
        let frames = Int(rate * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        let data = buf.floatChannelData![0]
        for i in 0..<frames {
            let t = Double(i) / rate
            let progress = t / dur
            // Three harmonics rising in pitch
            let base = 440.0 + 220.0 * progress
            let third = base * 1.25
            let fifth = base * 1.5
            let attack = Float(min(t / 0.01, 1.0))
            let release = Float(max(0, 1.0 - (t - dur + 0.1) / 0.1))
            let envelope = attack * release
            let sample = sin(Float(2.0 * .pi * base * t)) * 0.08
                       + sin(Float(2.0 * .pi * third * t)) * 0.06
                       + sin(Float(2.0 * .pi * fifth * t)) * 0.05
            data[i] = sample * envelope
        }
        return buf
    }
```

- [ ] **Step 3: Map new events to feedback**

In `ArcaneTheme.swift`, in the `playFeedback` method, add cases:

```swift
        case .turnSweep:
            haptics.light()
            soundPlayer.play("turnSweep")
        case .heavyImpact:
            haptics.heavy()
            soundPlayer.play("heavyImpact")
        case .priorityGrab:
            haptics.medium()
            soundPlayer.play("priorityGrab")
        case .victoryChord:
            haptics.success()
            soundPlayer.play("victoryChord")
```

- [ ] **Step 4: Wire new sounds to choreography**

In `BattlefieldTileViews.swift`:

- In the turn passage incoming handler, replace `store.playFeedback(.tick)` with `store.playFeedback(.turnSweep)`
- In the massive life change handler (magnitude >= 10, damage), add `store.playFeedback(.heavyImpact)` after the shake code
- In the victory `.onAppear`, add `store.playFeedback(.victoryChord)` before the animation

- [ ] **Step 5: Verify it builds and run tests**

Run: `xcodebuild build -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -10`

Run: `xcodebuild test -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -30`

Expected: Build succeeds, all tests pass.

- [ ] **Step 6: Commit**

```bash
git add CommanderTimer/Services/FeedbackServices.swift CommanderTimer/Theme/ArcaneTheme.swift CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: extended procedural sound design for turn sweep, impact, priority, victory"
```

---

## Task 17: Final Integration Pass & Cleanup

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift`
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileBackgroundView.swift`

Wire up any remaining disconnected pieces: ripple display on receiving tiles, priority grab shockwave, commander damage focus mode dimming.

- [ ] **Step 1: Handle incoming ripples from other tiles**

In `BattlefieldTileViews.swift`, add a computed property that checks for active ripples targeting this tile:

```swift
    private var incomingRipple: (origin: CGPoint, strength: Float, time: Float)? {
        guard let latestRipple = battlefieldEnv.ripples.last,
              latestRipple.originSeat != player.seat else { return nil }

        let distance = abs(latestRipple.originSeat - player.seat)
        let strength = DamageRipple.attenuate(damage: latestRipple.damage, distance: distance)
        guard strength > 0 else { return nil }

        let elapsed = Float(Date().timeIntervalSince(latestRipple.timestamp))
        let duration: Float = 0.8
        guard elapsed < duration else { return nil }

        // Map origin seat to a UV direction
        let originUV: CGPoint = latestRipple.originSeat < player.seat
            ? CGPoint(x: 0.0, y: 0.5)
            : CGPoint(x: 1.0, y: 0.5)

        return (origin: originUV, strength: strength, time: elapsed / duration)
    }
```

Pass this to the background view:

```swift
                BattlefieldTileBackgroundView(
                    player: player,
                    intensity: currentPriority.shaderIntensity,
                    tension: battlefieldEnv.tension,
                    gravity: gravity,
                    breathPhase: breathPhase,
                    touchPosition: touchPosition,
                    rippleOrigin: incomingRipple?.origin,
                    rippleStrength: incomingRipple?.strength ?? 0,
                    rippleTime: incomingRipple?.time ?? 0
                )
```

- [ ] **Step 2: Add commander damage focus mode dimming**

In `BattlefieldTileViews.swift`, when `isInCommanderDamageMode` is true and this tile is NOT the tracker, dim the shader intensity. Update the `currentPriority` computed property to account for this, or simply override intensity when in commander damage mode:

Add a computed property:

```swift
    private var effectiveShaderIntensity: Float {
        if isInCommanderDamageMode {
            if commanderDamageTrackerID == player.id {
                return max(currentPriority.shaderIntensity, 0.6) // tracker is vivid
            } else {
                return 0.08 // other tiles dim
            }
        }
        return currentPriority.shaderIntensity
    }
```

Use `effectiveShaderIntensity` instead of `currentPriority.shaderIntensity` in the background and edge glow calls.

- [ ] **Step 3: Wire priority grab shockwave**

In `BattlefieldTileViews.swift`, find where `onTakePriority` is called in `RotatedLifeFace` (via `BattlefieldLifeFaceViews.swift`). The priority state change is handled by the store. Add a reaction in `BattlefieldTileViews.swift` by observing `store.state.priorityPlayerID`:

```swift
            .onChange(of: store.state.priorityPlayerID) { oldValue, newValue in
                guard let newValue, newValue == player.id else { return }
                // This player just grabbed priority — shockwave
                store.playFeedback(.priorityGrab)
                battlefieldEnv.emitRipple(fromSeat: player.seat, damage: 10)
            }
```

- [ ] **Step 4: Remove the old radial gradient highlight**

In `BattlefieldTileViews.swift`, remove the static RadialGradient overlay that was part of the original design (lines 89-95):

```swift
                RadialGradient(
                    colors: [Color.white.opacity(0.08), Color.clear],
                    center: UnitPoint(x: 0.4, y: 0.3),
                    startRadius: 0,
                    endRadius: geometry.size.width * 0.6
                )
```

This is now handled by the shader's inner glow.

- [ ] **Step 5: Run full test suite**

Run: `xcodebuild test -project CommanderTimer.xcodeproj -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' 2>&1 | tail -30`

Expected: All tests pass.

- [ ] **Step 6: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift CommanderTimer/Views/Battlefield/BattlefieldTileBackgroundView.swift
git commit -m "feat: wire up cross-tile ripples, priority shockwave, commander damage dimming, remove legacy gradient"
```

---

## Summary

| Task | What it builds | Key files |
|------|---------------|-----------|
| 1 | VisualPriority tier system | VisualPriority.swift |
| 2 | BattlefieldEnvironment (tension, gravity, ripples) | BattlefieldEnvironment.swift |
| 3 | Metal energy field shader | EnergyField.metal |
| 4 | SwiftUI shader wrapper | ShaderBackgroundView.swift |
| 5 | Replace tile backgrounds with shader | BattlefieldTileBackgroundView.swift |
| 6 | Layered edge glow & depth | TileEdgeGlowView.swift |
| 7 | Dynamic energy dividers | DividerEnergy.metal, DividerView.swift |
| 8 | Environment injection into view tree | BattlefieldViews.swift, BattlefieldBoardViews.swift |
| 9 | Breathing rhythm & energy signature | BattlefieldTileViews.swift |
| 10 | Graduated life change choreography | BattlefieldTileViews.swift |
| 11 | Overlay priority suppression | BattlefieldTileOverlayViews.swift |
| 12 | Turn passage choreography | BattlefieldTileViews.swift |
| 13 | Elimination fracture sequence | EliminationFractureView.swift |
| 14 | Victory light burst | BattlefieldTileViews.swift |
| 15 | Touch-reactive idle | BattlefieldTileViews.swift |
| 16 | Extended procedural sound design | FeedbackServices.swift |
| 17 | Final integration & cleanup | BattlefieldTileViews.swift |
