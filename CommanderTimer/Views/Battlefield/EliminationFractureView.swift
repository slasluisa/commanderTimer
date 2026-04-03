import SwiftUI

struct EliminationFractureView: View {
    let progress: CGFloat // 0 = intact, 1 = fully fractured
    let playerColor: Color

    private let crackCount = 11

    private func seeded(_ seed: CGFloat) -> CGFloat {
        let value = sin(seed * 12.9898 + 78.233) * 43758.5453
        return value - floor(value)
    }

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = Float(timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10000))
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let maxRadius = max(size.width, size.height) * 0.62
                let pulse = 0.92 + CGFloat(sin(Double(time) * 1.2)) * 0.08
                let splitAmount = max(0, progress - 0.55) / 0.45

                let voidRadius = min(size.width, size.height) * (0.05 + progress * 0.13)
                context.fill(
                    Path(ellipseIn: CGRect(
                        x: center.x - voidRadius,
                        y: center.y - voidRadius,
                        width: voidRadius * 2,
                        height: voidRadius * 2
                    )),
                    with: .color(Color.black.opacity(0.35 + progress * 0.3))
                )

                for i in 0..<crackCount {
                    let seed = CGFloat(i) * 17.17
                    let delay = seeded(seed + 0.7) * 0.34
                    let crackProgress = max(0, min(1, (progress - delay) / 0.52))
                    guard crackProgress > 0 else { continue }

                    let angle = (CGFloat(i) / CGFloat(crackCount)) * (.pi * 2)
                        + (seeded(seed + 1.9) - 0.5) * 0.75
                    let direction = CGPoint(x: cos(angle), y: sin(angle))
                    let normal = CGPoint(x: -direction.y, y: direction.x)
                    let length = maxRadius * (0.28 + crackProgress * (0.48 + seeded(seed + 2.3) * 0.18))
                    let originDrift = CGFloat(i % 2 == 0 ? -1 : 1) * splitAmount * (4 + seeded(seed + 3.5) * 12)
                    let start = CGPoint(
                        x: center.x + normal.x * originDrift * 0.35,
                        y: center.y + normal.y * originDrift * 0.35
                    )

                    var path = Path()
                    path.move(to: start)

                    let segments = 6
                    for segment in 1...segments {
                        let t = CGFloat(segment) / CGFloat(segments)
                        let radial = length * t
                        let zig = (seeded(seed + CGFloat(segment) * 4.1) - 0.5) * (10 + (1 - t) * 18)
                        let split = splitAmount * t * (8 + seeded(seed + 7.2) * 18)
                        let point = CGPoint(
                            x: start.x + direction.x * radial + normal.x * (zig + split),
                            y: start.y + direction.y * radial + normal.y * (zig + split)
                        )
                        path.addLine(to: point)
                    }

                    let darkWidth = 1.8 + crackProgress * 2.6
                    context.stroke(
                        path,
                        with: .color(Color.black.opacity(0.28 + crackProgress * 0.32)),
                        lineWidth: darkWidth
                    )
                    context.stroke(
                        path,
                        with: .color(playerColor.opacity((0.15 + crackProgress * 0.42) * pulse)),
                        lineWidth: 0.7 + crackProgress * 1.3
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }
}
