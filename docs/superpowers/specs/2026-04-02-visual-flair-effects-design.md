# Visual Flair Effects

## Context

The app's current animations are functional but minimal — a static delta badge, background flash, numeric text transition, and pulsing active border. The goal is to add satisfying visual feedback that makes the app feel alive and game-like, without crossing into distracting territory. All effects respect the existing `reduceMotion` pattern (system accessibility + app preference).

## Shared Foundation: Particle Engine

Effects B (particle bursts), D (elimination), and H (ambient) all need particles. A single reusable `ParticleCanvasView` avoids triple the code.

### New file: `CommanderTimer/Views/Effects/ParticleCanvasView.swift`

**Model:**
```swift
struct Particle: Identifiable {
    let id = UUID()
    var x, y: CGFloat           // current position (0-1 normalized to canvas)
    var vx, vy: CGFloat         // velocity per second (normalized)
    var birth: Date
    var lifetime: TimeInterval  // seconds until removal
    var size: CGFloat           // radius in points
    var color: Color
    var opacity: CGFloat        // starting opacity
}
```

**View:**
- Uses `TimelineView(.animation)` driving a `Canvas` renderer
- Each frame: iterate particles, compute `age = now - birth`, derive `progress = age / lifetime`
- Position: `x += vx * dt`, `y += vy * dt`
- Opacity: fades from `particle.opacity` to 0 over lifetime (ease-out curve)
- Scale: shrinks from `particle.size` to `particle.size * 0.3`
- Particles with `age > lifetime` are removed
- Canvas renders filled circles with resolved color

**Interface:**
```swift
struct ParticleCanvasView: View {
    @Binding var particles: [Particle]
    // TimelineView + Canvas rendering
}
```

The parent view owns the `[Particle]` array and appends particles when events occur. The canvas handles rendering and cleanup.

**Performance:** Canvas renders all particles in one draw pass — no SwiftUI view hierarchy per particle. With 4 tiles x ~15 particles max each = ~60 circles total, well within budget.

**File:** `CommanderTimer/Views/Effects/ParticleCanvasView.swift`

---

## Effect 1: Particle Bursts on Life Change (B)

**Trigger:** `onChange(of: player.life)` in `BattlefieldTileViews.swift`

**Behavior:**
- On any life change, spawn 8-12 particles from tile center
- Gains: `Arcane.etherBlue` particles with upward bias, radial spread
- Losses: `Arcane.bloodRose` particles with downward bias, radial spread
- Particle config: size 3-6pt, lifetime 0.6-1.0s, random velocity spread
- Larger deltas (10+) spawn more particles (up to 15) with higher velocity

**Integration:**
- Add `@State private var particles: [Particle] = []` to `BattlefieldTile`
- Add `ParticleCanvasView(particles: $particles)` to the tile's ZStack, above background but below content
- Spawn logic lives in the existing `onChange(of: player.life)` handler

**Haptic/Sound:** Uses existing feedback — no changes needed.

**Files modified:**
- `BattlefieldTileViews.swift` — add state, particle spawn in onChange, add canvas to ZStack

---

## Effect 2: Tile Shake (C)

**Trigger:** `onChange(of: player.life)` when `delta <= -5`

**Behavior:**
- Apply a brief offset to the tile that decays via damped spring
- Intensity: `min(abs(delta), 20)` mapped to 2-8pt offset range
- Random angle per shake so it doesn't always go the same direction
- Duration: ~0.4s total with spring damping
- Only triggers on loss >= 5 to avoid shake fatigue on small taps

**Implementation:**
- `@State private var shakeOffset: CGSize = .zero` on `BattlefieldTile`
- In onChange: set offset to random direction, then animate back to zero with `.spring(duration: 0.4, bounce: 0.3)`
- Apply `.offset(shakeOffset)` to the tile's main content ZStack

**Files modified:**
- `BattlefieldTileViews.swift` — add state, shake logic in onChange, offset modifier

---

## Effect 3: Dramatic Elimination (D)

**Trigger:** `onChange(of: player.isEliminated)` transitioning to `true`

**Behavior:**
- Burst of 20-30 dark red/crimson particles rising upward from tile center (like embers/ash)
- Particles drift upward with slight horizontal wander, lifetime 1.5-2.5s
- Existing DEFEATED overlay entrance enhanced:
  - Scale from 0.5 (not 0.8) with spring bounce
  - Add blur that clears (blur 8 -> 0 over 0.5s)
- Heavy haptic + new "doom" sound (low 150Hz tone, 200ms)

**Integration:**
- Uses same `particles` array and `ParticleCanvasView` from Effect 1
- Spawn elimination particles in a new `onChange(of: player.isEliminated)` handler
- Modify existing defeated overlay animation parameters (lines 135-169)

**New sound:** Add `"doom"` buffer to `SoundManager` — 150Hz, 0.2s duration, 0.22 volume

**Files modified:**
- `BattlefieldTileViews.swift` — add onChange handler, modify defeated overlay animation
- `FeedbackServices.swift` — add "doom" sound buffer

---

## Effect 4: Turn Transitions (E)

**Trigger:** `onChange(of: isActive)` transitioning to `true`

**Behavior:**
- Light sweep: a narrow vertical gradient band that slides left-to-right across the tile over 0.5s
  - Color: white at 8% opacity, width ~20% of tile
  - Implemented via `.mask` with animated offset or an overlay with clipped gradient
- Border flash: the existing pulse border gets a brief bright burst (opacity 1.0) that fades into the normal pulse cycle
- Subtle "power up" chime — use existing `"chime"` sound

**Implementation:**
- `@State private var sweepProgress: CGFloat = -0.3` on `BattlefieldTile`
- On active transition: set to -0.3, animate to 1.3 with `.easeInOut(duration: 0.5)`
- Overlay: `LinearGradient` (clear -> white 8% -> clear) positioned at `sweepProgress` offset
- Border flash: momentarily set `activePulse` with a bright animation before starting the repeating pulse

**Files modified:**
- `BattlefieldTileViews.swift` — add sweep state, sweep overlay, modify active border logic

---

## Effect 5: Life Milestones (F)

**Trigger:** `onChange(of: player.life)` with threshold checks

**Thresholds:**
1. **Above 40 life** (crossing upward): Golden shimmer overlay — `Arcane.relicGold` at 12% opacity, fades over 1s. Success haptic.
2. **Below 10 life** (crossing downward): Intensified red pulse — `Arcane.bloodRose` at 15% opacity, pulses twice then fades. Warning haptic.
3. **Exactly 1 life**: Skull icon flash — `"exclamationmark.triangle.fill"` SF Symbol appears center-tile at 60% opacity, scales 1.2 -> 1.0 with spring, fades over 1.5s. Error haptic.

**Implementation:**
- Threshold detection in existing `onChange(of: player.life)` by comparing old/new values against thresholds
- `@State private var milestoneOverlay: MilestoneType? = nil` enum (golden, danger, critical)
- Overlay view reads the milestone type and renders appropriate effect
- Auto-clears via `Task.sleep`

**Files modified:**
- `BattlefieldTileViews.swift` — add milestone state, threshold logic in onChange
- `BattlefieldTileOverlayViews.swift` — add `MilestoneOverlayView`

---

## Effect 6: Animated Counter Badges (G)

**Trigger:** Counter value changes (observed via `player.counters`)

**Behavior:**
- Counter values get `.contentTransition(.numericText())` for smooth number transitions
- On value increase: badge scales 1.0 -> 1.15 -> 1.0 with spring (pop effect)
- Poison counter icon: subtle repeating drip animation — the badge shifts down 1pt and back up over 2s, repeating (only when value > 0)
- Energy counter: subtle glow pulse on the badge's shadow (0.3 -> 0.6 opacity cycle, 1.5s)

**Implementation:**
- `SmallCounterBadge` gets a `@State private var popScale: CGFloat = 1.0` and an `onChange(of: counter.value)` trigger
- Poison/energy ambient animations via conditional `.animation(.easeInOut(...).repeatForever())` modifiers
- All conditional on `reduceMotion` (passed via environment or parameter)

**Files modified:**
- `CounterBadges.swift` — add animations to `SmallCounterBadge`

---

## Effect 7: Ambient Tile Particles (H)

**Trigger:** Continuous, while tile is visible and not eliminated

**Behavior:**
- 5-8 slow particles drifting upward per tile
- Color: player's theme primary color at 15-25% opacity
- Size: 2-4pt circles
- Lifetime: 3-5s per particle
- Velocity: very slow upward drift (0.05-0.1 normalized units/s) with slight horizontal wander
- New particles spawned at random intervals (every 0.4-0.8s) at random x positions along the bottom 20% of the tile

**Implementation:**
- Uses same `ParticleCanvasView` and `particles` array from Effect 1
- Spawning via a `TimelineView(.periodic(every: 0.5))` or a recurring `Task` that appends ambient particles
- Paused when `player.isEliminated` or `reduceMotion`
- Ambient particles coexist with burst particles in the same array — they just have different configs

**Files modified:**
- `BattlefieldTileViews.swift` — add ambient particle spawning logic

---

## New Files

| File | Purpose |
|------|---------|
| `CommanderTimer/Views/Effects/ParticleCanvasView.swift` | Shared particle rendering engine |

## Modified Files

| File | Effects |
|------|---------|
| `BattlefieldTileViews.swift` | 1, 2, 3, 4, 5, 7 — state, onChange handlers, overlays |
| `BattlefieldTileOverlayViews.swift` | 5 — milestone overlay view |
| `CounterBadges.swift` | 6 — counter animations |
| `FeedbackServices.swift` | 3 — "doom" sound |

## ReduceMotion Handling

All effects check the existing `reduceMotion` computed property (combines system accessibility + app setting). When true:
- Particle spawning is skipped entirely (no Canvas overhead)
- Shake offset is not applied
- Sweep/milestone overlays appear/disappear instantly (no animation)
- Counter badges skip pop and ambient animations
- Elimination uses existing simple fade (current behavior)

## Build & Implementation Order

1. Particle engine (foundation)
2. Particle bursts on life change
3. Tile shake on big damage
4. Dramatic elimination
5. Turn transitions
6. Life milestones
7. Counter animations
8. Ambient particles

Each step committed independently after verification.

## Verification

For each effect:
1. Build and run the app
2. Trigger the effect (life change, elimination, turn pass, etc.)
3. Verify animation plays correctly
4. Verify `reduceMotion` disables it
5. Test with 3-4 players simultaneously for performance
6. Run existing test suite to ensure no regressions
