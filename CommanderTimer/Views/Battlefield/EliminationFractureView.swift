import SwiftUI

struct EliminationFractureView: View {
    let progress: CGFloat // 0 = intact, 1 = fully fractured
    let playerColor: Color

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = Float(timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10000))
            Canvas { context, size in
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
