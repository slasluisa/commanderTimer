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
