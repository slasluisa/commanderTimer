// CommanderTimer/Views/Effects/ParticleCanvasView.swift
import SwiftUI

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

struct ParticleCanvasView: View {
    @Binding var particles: [Particle]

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
                    let growEnd = max(particle.growDuration, 0.01)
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
                        if let cgPath = ellipsePath.cgPath.copy(using: &transform) {
                            context.fill(Path(cgPath), with: .color(particle.color))
                        } else {
                            let rect = CGRect(x: px - radius, y: py - radius, width: radius * 2, height: radius * 2)
                            context.fill(Circle().path(in: rect), with: .color(particle.color))
                        }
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
}
