# Visual Flair Effects Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add 7 visual effects (particle bursts, tile shake, dramatic elimination, turn transitions, life milestones, counter animations, ambient particles) to make the battlefield feel alive and game-like.

**Architecture:** A shared `ParticleCanvasView` using `TimelineView` + `Canvas` handles all particle rendering (bursts, elimination, ambient). Non-particle effects (shake, sweep, milestones, counter pop) use standard SwiftUI animation modifiers. All effects gate on the existing `reduceMotion` pattern.

**Tech Stack:** SwiftUI (Canvas, TimelineView), Core Graphics, AVFoundation (new sound buffer)

---

## File Structure

| File | Responsibility |
|------|---------------|
| `CommanderTimer/Views/Effects/ParticleCanvasView.swift` | **Create.** Particle model + Canvas renderer. Owns rendering loop. Parent owns particle array. |
| `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift` | **Modify.** Add particle state, shake state, sweep state, milestone state. Add spawn logic in onChange handlers. Add ParticleCanvasView + sweep overlay to ZStack. |
| `CommanderTimer/Views/Battlefield/BattlefieldTileOverlayViews.swift` | **Modify.** Add MilestoneOverlayView for life threshold effects. |
| `CommanderTimer/Views/Shared/CounterBadges.swift` | **Modify.** Add pop animation and ambient effects to SmallCounterBadge. |
| `CommanderTimer/Services/FeedbackServices.swift` | **Modify.** Add "doom" sound buffer to SoundManager. |
| `CommanderTimer/Theme/ArcaneTheme.swift` | **Modify.** Add `doom` case to FeedbackEvent. |

---

### Task 1: Particle Engine

**Files:**
- Create: `CommanderTimer/Views/Effects/ParticleCanvasView.swift`

- [ ] **Step 1: Create the Effects directory and Particle model + view**

```swift
// CommanderTimer/Views/Effects/ParticleCanvasView.swift
import SwiftUI

struct Particle: Identifiable {
    let id = UUID()
    var x: CGFloat        // 0-1 normalized position
    var y: CGFloat
    var vx: CGFloat       // velocity in normalized units per second
    var vy: CGFloat
    let birth: Date
    let lifetime: TimeInterval
    let size: CGFloat     // radius in points
    let color: Color
    let startOpacity: CGFloat
}

struct ParticleCanvasView: View {
    @Binding var particles: [Particle]

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let now = timeline.date
                var expired: Set<UUID> = []

                for particle in particles {
                    let age = now.timeIntervalSince(particle.birth)
                    if age > particle.lifetime {
                        expired.insert(particle.id)
                        continue
                    }

                    let progress = age / particle.lifetime
                    let easeOut = 1 - (1 - progress) * (1 - progress)

                    let x = (particle.x + particle.vx * age) * size.width
                    let y = (particle.y + particle.vy * age) * size.height
                    let opacity = particle.startOpacity * (1 - easeOut)
                    let radius = particle.size * (1 - easeOut * 0.7)

                    let rect = CGRect(
                        x: x - radius,
                        y: y - radius,
                        width: radius * 2,
                        height: radius * 2
                    )

                    context.opacity = opacity
                    context.fill(
                        Circle().path(in: rect),
                        with: .color(particle.color)
                    )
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
}
```

- [ ] **Step 2: Build the project to verify it compiles**

Run: `xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 3: Commit**

```bash
git add CommanderTimer/Views/Effects/ParticleCanvasView.swift
git commit -m "feat: add particle engine (TimelineView + Canvas)"
```

---

### Task 2: Particle Bursts on Life Change

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift:9-14` (state declarations)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift:75-76` (ZStack body, add canvas)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift:225-238` (onChange handler)

- [ ] **Step 1: Add particle state to BattlefieldTile**

In `BattlefieldTileViews.swift`, add after line 14 (`@State private var defeatedAppear = false`):

```swift
@State private var particles: [Particle] = []
```

- [ ] **Step 2: Add ParticleCanvasView to the tile's ZStack**

In `BattlefieldTileViews.swift`, after the `RadialGradient` block (after line 83, before the `if let trackerID` block), add:

```swift
if !reduceMotion {
    ParticleCanvasView(particles: $particles)
}
```

- [ ] **Step 3: Add burst spawn logic to the onChange(of: player.life) handler**

In `BattlefieldTileViews.swift`, inside the `onChange(of: player.life)` handler (line 225-238), add after the `lifeFlash = false` animation block (after line 234) and before the `showDelta = false` animation block:

```swift
if !reduceMotion {
    let isGain = delta > 0
    let count = min(abs(delta), 10) + 5
    let now = Date()
    for _ in 0..<count {
        let angle = CGFloat.random(in: 0...(2 * .pi))
        let speed = CGFloat.random(in: 0.15...0.4)
        particles.append(Particle(
            x: 0.5 + CGFloat.random(in: -0.05...0.05),
            y: 0.5 + CGFloat.random(in: -0.05...0.05),
            vx: cos(angle) * speed,
            vy: sin(angle) * speed + (isGain ? -0.1 : 0.1),
            birth: now,
            lifetime: Double.random(in: 0.6...1.0),
            size: CGFloat.random(in: 3...6),
            color: isGain ? Arcane.etherBlue : Arcane.bloodRose,
            startOpacity: CGFloat.random(in: 0.6...0.9)
        ))
    }
}
```

- [ ] **Step 4: Build and verify**

Run: `xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 5: Run existing tests to check for regressions**

Run: `xcodebuild test -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' -resultBundlePath /tmp/CommanderTimer-unit.xcresult 2>&1 | grep -E '(Test Suite|Tests? (passed|failed)|BUILD)'`
Expected: All tests pass

- [ ] **Step 6: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: add particle burst effects on life change"
```

---

### Task 3: Tile Shake on Big Damage

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift:9-15` (state)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift:170` (offset modifier on ZStack)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift:225-238` (onChange handler)

- [ ] **Step 1: Add shake state**

In `BattlefieldTileViews.swift`, add after the `particles` state declaration:

```swift
@State private var shakeOffset: CGSize = .zero
```

- [ ] **Step 2: Apply offset modifier to the tile ZStack**

In `BattlefieldTileViews.swift`, add `.offset(shakeOffset)` right before the existing `.clipShape(RoundedRectangle(...))` on line 171:

```swift
.offset(shakeOffset)
```

- [ ] **Step 3: Add shake trigger in onChange(of: player.life)**

In the `onChange(of: player.life)` handler, add after the particle burst block (added in Task 2):

```swift
if !reduceMotion && delta <= -5 {
    let intensity = CGFloat(min(abs(delta), 20)) / 20.0 * 8.0
    let angle = CGFloat.random(in: 0...(2 * .pi))
    shakeOffset = CGSize(
        width: cos(angle) * intensity,
        height: sin(angle) * intensity
    )
    withAnimation(.spring(duration: 0.4, bounce: 0.3)) {
        shakeOffset = .zero
    }
}
```

- [ ] **Step 4: Build and run tests**

Run: `xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 5: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: add tile shake effect on large damage"
```

---

### Task 4: Dramatic Elimination Effects

**Files:**
- Modify: `CommanderTimer/Services/FeedbackServices.swift:107-113` (add doom sound)
- Modify: `CommanderTimer/Theme/ArcaneTheme.swift:129-138` (add doom FeedbackEvent)
- Modify: `CommanderTimer/Theme/ArcaneTheme.swift:141-169` (add doom case to playFeedback)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift:135-169` (enhance defeated overlay)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift` (add onChange for elimination)

- [ ] **Step 1: Add "doom" sound to SoundManager**

In `FeedbackServices.swift`, add after line 113 (`buffers["warning"] = tone(...)`):

```swift
buffers["doom"] = tone(freq: 150, dur: 0.20, vol: 0.22, fmt: fmt)
```

- [ ] **Step 2: Add doom case to FeedbackEvent and playFeedback**

In `ArcaneTheme.swift`, add `case doom` after `case tick` (line 138):

```swift
case doom
```

In the `playFeedback` switch in the same file, add after the `.tick` case (before the closing brace at line 169):

```swift
case .doom:
    haptics.heavy()
    soundPlayer.play("doom")
```

- [ ] **Step 3: Add elimination state and enhanced defeated overlay**

In `BattlefieldTileViews.swift`, add state after `shakeOffset`:

```swift
@State private var defeatedBlur: CGFloat = 8
```

- [ ] **Step 4: Add elimination particle burst and enhanced animation**

In `BattlefieldTileViews.swift`, modify the defeated overlay section (lines 135-169). Replace the `.scaleEffect(defeatedAppear ? 1 : 0.8)` and the `.onAppear` block:

Replace:
```swift
.scaleEffect(defeatedAppear ? 1 : 0.8)
.opacity(defeatedAppear ? 1 : 0)
.onAppear {
    withAnimation(.easeOut(duration: 0.4)) {
        defeatedAppear = true
    }
}
```

With:
```swift
.scaleEffect(defeatedAppear ? 1 : 0.5)
.opacity(defeatedAppear ? 1 : 0)
.blur(radius: defeatedBlur)
.onAppear {
    if reduceMotion {
        defeatedAppear = true
        defeatedBlur = 0
    } else {
        withAnimation(.spring(duration: 0.6, bounce: 0.2)) {
            defeatedAppear = true
        }
        withAnimation(.easeOut(duration: 0.5)) {
            defeatedBlur = 0
        }
    }
}
```

- [ ] **Step 5: Add onChange handler for elimination to spawn particles and play feedback**

In `BattlefieldTileViews.swift`, add a new `onChange` handler after the existing `onChange(of: isClockCritical)` block (after line 265):

```swift
.onChange(of: player.isEliminated) { _, eliminated in
    guard eliminated else {
        defeatedBlur = 8
        return
    }
    store.playFeedback(.doom)
    guard !reduceMotion else { return }
    let now = Date()
    for _ in 0..<25 {
        particles.append(Particle(
            x: CGFloat.random(in: 0.1...0.9),
            y: CGFloat.random(in: 0.4...0.8),
            vx: CGFloat.random(in: -0.08...0.08),
            vy: CGFloat.random(in: -0.25 ... -0.08),
            birth: now,
            lifetime: Double.random(in: 1.5...2.5),
            size: CGFloat.random(in: 2...5),
            color: [Arcane.bloodRose, Arcane.void, Color(hex: "#3A0A18")].randomElement()!,
            startOpacity: CGFloat.random(in: 0.4...0.8)
        ))
    }
}
```

- [ ] **Step 6: Build and run tests**

Run: `xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

Run: `xcodebuild test -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' -resultBundlePath /tmp/CommanderTimer-unit.xcresult 2>&1 | grep -E '(Test Suite|Tests? (passed|failed)|BUILD)'`
Expected: All tests pass

- [ ] **Step 7: Commit**

```bash
git add CommanderTimer/Services/FeedbackServices.swift CommanderTimer/Theme/ArcaneTheme.swift CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: add dramatic elimination effects with particles and doom sound"
```

---

### Task 5: Turn Transition Effects

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift` (state, overlay, onChange)

- [ ] **Step 1: Add sweep state**

In `BattlefieldTileViews.swift`, add state after `defeatedBlur`:

```swift
@State private var sweepProgress: CGFloat = -0.3
```

- [ ] **Step 2: Add sweep overlay to ZStack**

In `BattlefieldTileViews.swift`, add after the `ParticleCanvasView` (added in Task 2) and before the `if let trackerID` block:

```swift
if !reduceMotion {
    GeometryReader { geo in
        LinearGradient(
            stops: [
                .init(color: .clear, location: 0),
                .init(color: .white.opacity(0.08), location: 0.4),
                .init(color: .white.opacity(0.12), location: 0.5),
                .init(color: .white.opacity(0.08), location: 0.6),
                .init(color: .clear, location: 1),
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
        .frame(width: geo.size.width * 0.4)
        .offset(x: geo.size.width * (sweepProgress - 0.2))
        .allowsHitTesting(false)
    }
    .clipped()
}
```

- [ ] **Step 3: Modify onChange(of: isActive) to trigger sweep and chime**

In `BattlefieldTileViews.swift`, modify the existing `onChange(of: isActive)` handler (lines 210-223). Inside the `if active` branch, add sweep trigger and chime before the existing pulse logic:

Replace the entire handler:
```swift
.onChange(of: isActive) { _, active in
    if active {
        if !reduceMotion {
            sweepProgress = -0.3
            withAnimation(.easeInOut(duration: 0.5)) {
                sweepProgress = 1.3
            }
        }
        store.playFeedback(.tick)
        if reduceMotion {
            activePulse = true
        } else {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                activePulse = true
            }
        }
    } else {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.3)) {
            activePulse = false
        }
    }
}
```

- [ ] **Step 4: Build and run tests**

Run: `xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

Run: `xcodebuild test -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' -resultBundlePath /tmp/CommanderTimer-unit.xcresult 2>&1 | grep -E '(Test Suite|Tests? (passed|failed)|BUILD)'`
Expected: All tests pass

- [ ] **Step 5: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: add turn transition sweep and activation effects"
```

---

### Task 6: Life Milestone Effects

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileOverlayViews.swift` (add MilestoneOverlayView)
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift` (state, onChange, overlay params)

- [ ] **Step 1: Define MilestoneType and MilestoneOverlayView**

In `BattlefieldTileOverlayViews.swift`, add before the `BattlefieldTileNormalModeOverlays` struct (before line 5):

```swift
enum MilestoneType {
    case golden    // crossed above 40
    case danger    // crossed below 10
    case critical  // exactly 1 life
}

struct MilestoneOverlayView: View {
    let milestone: MilestoneType
    let edge: TableEdge
    @State private var appear = false

    var body: some View {
        ZStack {
            switch milestone {
            case .golden:
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Arcane.relicGold.opacity(appear ? 0.12 : 0))
                    .allowsHitTesting(false)
            case .danger:
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Arcane.bloodRose.opacity(appear ? 0.15 : 0))
                    .allowsHitTesting(false)
            case .critical:
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(Arcane.bloodRose)
                    .shadow(color: Arcane.bloodRose.opacity(0.6), radius: 16)
                    .scaleEffect(appear ? 1.0 : 1.3)
                    .opacity(appear ? 0.7 : 0)
                    .rotationEffect(.degrees(edge.rotation))
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.3)) {
                appear = true
            }
        }
    }
}
```

- [ ] **Step 2: Add milestone parameters to BattlefieldTileNormalModeOverlays**

In `BattlefieldTileOverlayViews.swift`, add to the `BattlefieldTileNormalModeOverlays` struct's stored properties (after `isRouletteWinner`):

```swift
let milestone: MilestoneType?
```

Add the milestone view in the body, after the roulette section (after line 91, before the closing brace):

```swift
if let milestone {
    MilestoneOverlayView(milestone: milestone, edge: edge)
}
```

- [ ] **Step 3: Add milestone state and detection logic to BattlefieldTile**

In `BattlefieldTileViews.swift`, add state after `sweepProgress`:

```swift
@State private var activeMilestone: MilestoneType? = nil
```

In the `onChange(of: player.life)` handler, add after the shake block (added in Task 3):

```swift
// Milestone detection
let newMilestone: MilestoneType? = {
    if newValue > 40 && oldValue <= 40 { return .golden }
    if newValue < 10 && oldValue >= 10 { return .danger }
    if newValue == 1 { return .critical }
    return nil
}()
if let milestone = newMilestone {
    activeMilestone = milestone
    switch milestone {
    case .golden: store.playFeedback(.success)
    case .danger: store.playFeedback(.warning)
    case .critical: store.playFeedback(.error)
    }
    Task { @MainActor in
        try? await Task.sleep(for: .seconds(milestone == .critical ? 1.5 : 1.0))
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.3)) {
            activeMilestone = nil
        }
    }
}
```

- [ ] **Step 4: Update overlay call site to pass milestone**

In `BattlefieldTileViews.swift`, update the `BattlefieldTileNormalModeOverlays` call site (around line 119-132) to add the `milestone` parameter:

Add after `isRouletteWinner: isRouletteWinner`:
```swift
milestone: activeMilestone
```

- [ ] **Step 5: Build and run tests**

Run: `xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

Run: `xcodebuild test -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' -resultBundlePath /tmp/CommanderTimer-unit.xcresult 2>&1 | grep -E '(Test Suite|Tests? (passed|failed)|BUILD)'`
Expected: All tests pass

- [ ] **Step 6: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift CommanderTimer/Views/Battlefield/BattlefieldTileOverlayViews.swift
git commit -m "feat: add life milestone celebration effects"
```

---

### Task 7: Animated Counter Badges

**Files:**
- Modify: `CommanderTimer/Views/Shared/CounterBadges.swift`

- [ ] **Step 1: Add animation state and reduce motion environment**

In `CounterBadges.swift`, modify `SmallCounterBadge` to add state and environment. Add before the `private var tint` computed property (before line 6):

```swift
@Environment(\.accessibilityReduceMotion) private var reduceMotion
@State private var popScale: CGFloat = 1.0
@State private var poisonDrip: CGFloat = 0
@State private var energyGlow: CGFloat = 0.3
```

- [ ] **Step 2: Add animations to the badge body**

In `CounterBadges.swift`, modify the body. After the `.overlay(RoundedRectangle...)` block (line 42) and before `.accessibilityElement`, add:

```swift
.scaleEffect(popScale)
.offset(y: counter.name.lowercased() == "poison" && counter.value > 0 && !reduceMotion ? poisonDrip : 0)
.shadow(
    color: counter.name.lowercased() == "energy" && counter.value > 0
        ? Arcane.etherBlue.opacity(energyGlow) : .clear,
    radius: 6
)
.onChange(of: counter.value) { _, _ in
    guard !reduceMotion else { return }
    popScale = 1.15
    withAnimation(.spring(duration: 0.3, bounce: 0.4)) {
        popScale = 1.0
    }
}
.onAppear {
    guard !reduceMotion else { return }
    if counter.name.lowercased() == "poison" && counter.value > 0 {
        withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
            poisonDrip = 1.0
        }
    }
    if counter.name.lowercased() == "energy" && counter.value > 0 {
        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
            energyGlow = 0.6
        }
    }
}
```

- [ ] **Step 3: Add numericText transition to the counter value**

In `CounterBadges.swift`, modify the counter value `Text` on line 32. Replace:

```swift
Text("\(counter.value)")
    .font(.caption.monospacedDigit().weight(.bold))
```

With:

```swift
Text("\(counter.value)")
    .font(.caption.monospacedDigit().weight(.bold))
    .contentTransition(reduceMotion ? .identity : .numericText())
    .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: counter.value)
```

- [ ] **Step 4: Build and run tests**

Run: `xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 5: Commit**

```bash
git add CommanderTimer/Views/Shared/CounterBadges.swift
git commit -m "feat: add animated counter badges with pop, drip, and glow effects"
```

---

### Task 8: Ambient Tile Particles

**Files:**
- Modify: `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift` (ambient spawn logic)

- [ ] **Step 1: Add ambient particle spawning**

In `BattlefieldTileViews.swift`, add a new `onAppear` block after the existing `.onAppear` (line 240-249), or merge into it. Add an `onAppear` that starts the ambient particle loop. Add after the `onChange(of: player.isEliminated)` handler (added in Task 4):

```swift
.task {
    guard !reduceMotion else { return }
    while !Task.isCancelled {
        guard !player.isEliminated else {
            try? await Task.sleep(for: .seconds(1))
            continue
        }
        let now = Date()
        let themeColor = Color(hex: player.theme.primaryHex)
        particles.append(Particle(
            x: CGFloat.random(in: 0.1...0.9),
            y: CGFloat.random(in: 0.7...0.95),
            vx: CGFloat.random(in: -0.02...0.02),
            vy: CGFloat.random(in: -0.08 ... -0.03),
            birth: now,
            lifetime: Double.random(in: 3...5),
            size: CGFloat.random(in: 2...4),
            color: themeColor,
            startOpacity: CGFloat.random(in: 0.12...0.22)
        ))
        try? await Task.sleep(for: .seconds(Double.random(in: 0.5...1.0)))
    }
}
```

- [ ] **Step 2: Build and run tests**

Run: `xcodebuild -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

Run: `xcodebuild test -scheme CommanderTimer -destination 'platform=iOS Simulator,name=iPhone 16' -resultBundlePath /tmp/CommanderTimer-unit.xcresult 2>&1 | grep -E '(Test Suite|Tests? (passed|failed)|BUILD)'`
Expected: All tests pass

- [ ] **Step 3: Commit**

```bash
git add CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift
git commit -m "feat: add ambient floating particles using player theme colors"
```
