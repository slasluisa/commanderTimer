# Living Battlefield Tile Redesign

**Goal:** Transform the battlefield tiles from flat utility surfaces into living, reactive, interconnected game spaces. Target 9/10 on aesthetics, engagement, and novelty — calibrated against MTG Arena.

**Scope:** Battlefield tiles during active gameplay only. Does not cover sheets, command center, or other screens.

**Constraints:** Target latest iPad hardware. Metal shaders, complex particle systems, and layered animations are all in budget. Existing interactions (tap +/-, life total tap, long-press edit, pass turn, priority, commander damage) are unchanged — this work is purely visual/feedback.

**Existing infrastructure:** SwiftUI Canvas particle system, procedural sound via AVAudioEngine, haptic feedback layer, Arcane color palette, per-player theme with primaryHex/secondaryHex.

---

## Section 1: Tile Material System (Base Layer)

### 1a. Metal Shader Backgrounds

Replace the static LinearGradient/RadialGradient background in `BattlefieldTileBackgroundView` with a custom Metal shader rendering a slow-moving energy field. Each player's tile gets a shader driven by their theme colors, producing:

- Slow-drifting color nebula (lava lamp at 0.1x speed) using 2-3 octaves of simplex noise
- Subtle vein-like energy lines crawling across the surface (Voronoi edge detection)
- A dim inner glow pulsing on a long cycle (~8-10 seconds), giving the tile a breathing quality at rest

**Shader uniforms:**
- `time` — continuous animation driver
- `intensity` (0.0-1.0) — driven by the visual priority system (Section 2)
- `color1`, `color2` — from player's primaryHex/secondaryHex
- `temperament` — derived from hue/saturation distance between primary and secondary (Section 5a)
- `tension` — global battlefield tension value (Section 4b)
- `touchPosition` — normalized touch point for reactive idle (Section 5c), ignored when no touch active
- `rippleOrigin`, `rippleStrength` — for cross-tile damage ripples (Section 4a)

When the player has a custom image (`imageAssetID`), the shader composites over the image as an overlay, giving static art a living quality.

### 1b. Edge Glow & Depth

Replace the current single-stroke border with a layered edge treatment:

- **Inner edge:** 1px bright line at ~30% opacity of player's primary color
- **Mid edge:** 3-4px soft glow using player's color, animated with the shader's breathing cycle
- **Outer shadow:** Directional shadow suggesting a light source from center-screen, giving tiles a "raised from the table" feel

Active player's edge glow intensifies via the shader's `intensity` uniform ramping up.

### 1c. Tile Divider Treatment

Replace the 4px gap with an 8px gap that has visual identity — a faint energy line running between tiles, like spaces between flagstones on a magical floor. Implemented as a shader or styled separator view on the background ZStack behind the board. The divider is part of the battlefield, not dead space.

---

## Section 2: Visual State Priority System

### 2a. Priority Tiers

Every visual state is assigned to one tier. Only the highest active tier renders tile-wide effects. Lower tiers are suppressed (indicators can remain in compact form, but full overlays don't fire).

| Tier | States | What Renders |
|------|--------|-------------|
| 5 (Critical) | Eliminated, Victory | Full overlay, all other effects suppressed |
| 4 (Urgent) | Clock critical (<=15s), Life at 1 | Border treatment + shader intensity spike, suppresses tier 1-3 overlays |
| 3 (Alert) | Clock low (<=60s), Milestone (golden/danger), Roulette winner | Tile color wash + border, suppresses ambient enhancements |
| 2 (Active) | Active turn, Priority held, Roulette cycling | Border glow + sweep, coexists with tier 1 |
| 1 (Ambient) | Idle with ambient particles, base shader breathing | Always present unless suppressed |

The shader's `intensity` uniform is driven by the highest active tier. A tier 4 state makes the energy field agitated; tier 1 keeps it calm.

### 2b. Transition Choreography

Tier transitions are animated, not snapped:

- Outgoing tier's visuals fade over ~0.2s while incoming tier animates in
- When a high-priority state ends (e.g., clock no longer critical), the tile settles — shader intensity eases down over ~1s, border glow relaxes
- The player feels the tension release

### 2c. Implementation Shape

A `VisualPriority` enum and a computed property on the tile resolving the highest active tier from game state. The shader's `intensity`, border treatment, and overlay layer all read from this single source of truth instead of independent booleans.

---

## Section 3: Event Reactions & Choreography

### 3a. Life Change Sequences

Graduated sequences based on magnitude:

**Minor (+-1-2):**
- Life total animates with subtle elastic bounce
- Small ripple emanates from the number
- Faint particle puff
- ~0.3s total

**Moderate (+-3-9):**
- Life total scales up briefly then settles
- Shader intensity spikes and recovers over ~0.8s
- Directional particle burst (upward for gain, downward for loss)
- Edge glow flares in etherBlue (gain) or bloodRose (loss)

**Massive (+-10+):**
- Shader distortion wave ripples outward from center (stone dropped in water)
- Intensified screen shake
- Particle explosion with varied sizes
- Edge glow floods entire border in color for ~0.5s before settling
- For damage: brief crack/fracture pattern flashes across tile surface

### 3b. Turn Passage

Two-part choreography replacing the current sweep gradient:

**Outgoing tile (~0.4s):**
- Shader intensity dims
- Edge glow fades
- Subtle energy exhale — particles drift outward as if released

**Incoming tile (~0.5s, slightly overlapping):**
- Energy wave sweeps across tile surface (shader-driven, not gradient overlay)
- Shader intensity ramps up, edge glow ignites
- Ambient particles briefly accelerate as if stirred by wind
- Brief flash of player's theme color through energy veins

Net effect: turn passage feels like a transfer of power across the table.

### 3c. Priority Grab

- Grabbing player's tile shader spikes to high intensity instantly (not eased — sudden)
- Concentric ring expands outward from tile, crossing divider gaps, briefly visible on adjacent tiles (shockwave)
- Active player's tile dims slightly (energy contested)
- On release: shockwave reverses — energy flows back to active tile

### 3d. Commander Damage Mode

- Requesting tile's shader shifts to aggressive profile — sharper veins, faster movement
- Other tiles dim, shader intensity drops (narrowed visual attention)
- Divider lines between tiles pulse briefly in bloodRose
- On dismiss: decompression — tiles breathe back to normal over ~0.6s

### 3e. Elimination

- Tile shader fractures — energy field splits into pieces drifting apart, revealing void beneath
- Edge glow dies in a cascade (top-left sweeping to bottom-right, not simultaneous)
- Ambient particles drain downward as if gravity suddenly affects them
- Other players' tiles briefly react: faint shader tremor, particles stutter — the battlefield felt the loss
- DEFEATED overlay fades in over the fractured surface

### 3f. Victory

- Winning tile's shader shifts to golden-white palette, energy veins become brilliant
- Radial light burst from tile center briefly illuminates adjacent tiles through divider gaps
- Other tiles' shaders dim, particles slow — battlefield acknowledges the winner
- Crown and VICTORY text materialize from the light, not just fading in

---

## Section 4: Cross-Tile Environmental Reactions

### 4a. Damage Ripples

When a player takes 5+ damage, a visual ripple propagates from their tile across divider gaps into adjacent tiles. Adjacent tiles get a visible shader flutter; diagonal tiles get a barely-perceptible one. Ripple attenuates with distance.

The board-level ZStack needs a lightweight communication channel — the damaged tile publishes a ripple event with origin position and magnitude, neighboring tiles' shaders respond via `rippleOrigin` and `rippleStrength` uniforms.

### 4b. Battlefield Tension

A single `BattlefieldTension` float (0.0-1.0) computed from game state, read by shaders and particle systems:

| Game State | Tension | Environmental Effect |
|-----------|---------|---------------------|
| Early (all players >30 life) | 0.0-0.2 | Calm shader, slow particles, cool divider color |
| Mid (any player <20, or turn >8) | 0.3-0.5 | Shader speeds up ~20%, more particles, faint warm divider glow |
| Late (any player <10, or 2 players remain) | 0.6-0.8 | Turbulent shader, faster vein pulses, dividers crackle with energy, warmer particle tones |
| Final showdown (2 players, both <15) | 0.9-1.0 | Maximum shader intensity on remaining tiles, bright contested divider between them, particles drift across into each other's space |

### 4c. Life Total Gravity

- Highest life total: tile's ambient particles drift inward, shader energy feels concentrated
- Lowest life total: particles drift outward, shader energy is diffuse and frantic
- Subtle effect — instinctive sense of dominance vs. threat without conscious parsing

### 4d. Divider Lines as Shared Space

The 8px divider gaps respond dynamically:

- **At rest:** Faint energy lines in neutral color
- **Turn passage:** Energy flows along divider from outgoing to incoming tile (lit fuse)
- **Priority grab:** Shockwave ripples through divider network from grabbing tile
- **Elimination:** Adjacent divider segments flare bloodRose, then dim to near-black (connection severed)
- **Late-game tension:** Dividers between surviving players brighten and pulse

---

## Section 5: Ambient Identity & Idle State

### 5a. Player Energy Signature

The shader's `temperament` parameter is derived from the relationship between primaryHex and secondaryHex, producing visually distinct idle personalities:

- **Warm themes** (reds, oranges, golds): ember-like vein movement, flickering particles, plasma/fire nebula texture
- **Cool themes** (blues, greens, purples): water-current vein flow, smooth particle drift, aurora/mist nebula texture
- **High contrast themes** (complementary colors): more visible vein structure, two colors shift dominance in slow waves
- **Low contrast themes** (analogous colors): softer unified field, less distinct veins, reads as single living material

Same shader code for all — the `temperament` parameter naturally produces different visual textures from different color inputs.

### 5b. Breathing Rhythm

- Shader base intensity oscillates on a long cycle (8-12 seconds, randomized per tile so they don't sync)
- Edge glow follows same cycle, slightly phase-shifted
- Ambient particle spawn rate gently increases and decreases with the breath
- Active player breathes faster (~4-5 seconds)
- Randomized phase offset per tile prevents mechanical synchronization

### 5c. Reactive Idle

Tile responds to touch proximity even without triggering actions:

- Finger hovering/resting on tile: shader energy subtly shifts toward touch point (iron filings near a magnet)
- Ambient particles nearest touch point drift toward it
- On finger lift (no action): energy disperses back to natural flow

Implemented via `DragGesture(minimumDistance: 0)` overlay tracking touch position without interfering with existing gestures. Writes normalized position to shader's `touchPosition` uniform.

### 5d. Sound Design Integration

Extend the existing procedural sound system to match visual choreography:

| Event | Sound Design |
|-------|-------------|
| Turn passage | Tonal sweep — descending on outgoing, ascending on incoming, overlapping harmonically |
| Major damage (10+) | Low-frequency impact thud with reverb, scaled to magnitude |
| Priority grab | Sharp percussive hit matching visual shockwave |
| Late-game tension | Barely-audible ambient drone fading in as BattlefieldTension increases (not music, atmospheric) |
| Elimination | Layer descending harmonic under existing "doom" sound, matching shader fracture |
| Victory | Rising harmonic chord building as light burst expands |

All sounds respect master volume and "sound effects only" toggle. Ambient drone gets its own toggle (some playgroups will find it annoying).

---

## Feature Summary

1. Metal shader tile backgrounds with energy fields, veins, breathing
2. Layered edge glow and depth replacing flat border stroke
3. Dynamic divider gaps as shared battlefield space
4. Visual state priority system preventing effect competition
5. Graduated life change choreography scaled to magnitude
6. Cinematic turn passage with energy transfer
7. Priority grab shockwave with cross-tile ripple
8. Commander damage focus mode with environmental dimming
9. Elimination fracture sequence with battlefield tremor
10. Victory light burst with cross-tile acknowledgment
11. Cross-tile damage ripples propagating through dividers
12. Battlefield tension system escalating environmental effects over game progression
13. Life total gravity — dominant players pull, threatened players leak
14. Player energy signatures — theme-derived visual personality per tile
15. Desynchronized breathing rhythms across tiles
16. Touch-reactive idle state — shader responds to finger proximity
17. Extended procedural sound design matching visual choreography
