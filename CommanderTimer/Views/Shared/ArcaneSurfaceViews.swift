import SwiftUI

struct ArcaneNoiseOverlay: View {
    let seed: String
    var tint: Color = Arcane.cream
    var opacity: Double = 0.1
    var density: Int = 140

    private var seedValue: Double {
        Double(seed.unicodeScalars.reduce(0) { partial, scalar in
            partial &* 31 &+ Int(scalar.value)
        })
    }

    var body: some View {
        Canvas { context, size in
            for index in 0..<density {
                let x = noiseValue(index, offset: 11) * size.width
                let y = noiseValue(index, offset: 17) * size.height
                let alpha = opacity * (0.25 + noiseValue(index, offset: 29) * 0.8)
                let width = 0.8 + noiseValue(index, offset: 31) * 2.4
                let height = 0.6 + noiseValue(index, offset: 37) * 1.2

                context.opacity = alpha
                context.fill(
                    Path(CGRect(x: x, y: y, width: width, height: height)),
                    with: .color(tint)
                )
            }

            context.opacity = opacity * 0.55
            for index in 0..<(density / 4) {
                let x = noiseValue(index, offset: 43) * size.width
                let y = noiseValue(index, offset: 47) * size.height
                let length = 6 + noiseValue(index, offset: 53) * 16
                let angle = noiseValue(index, offset: 59) * .pi * 2
                let end = CGPoint(
                    x: x + cos(angle) * length,
                    y: y + sin(angle) * length
                )

                var path = Path()
                path.move(to: CGPoint(x: x, y: y))
                path.addLine(to: end)
                context.stroke(path, with: .color(tint), lineWidth: 0.45)
            }
        }
        .blendMode(.softLight)
        .allowsHitTesting(false)
    }

    private func noiseValue(_ index: Int, offset: Int) -> Double {
        let raw = sin(seedValue + Double(index * 97 + offset * 53)) * 43758.5453
        return raw - floor(raw)
    }
}

struct ArcaneEtchedFrame: View {
    var cornerRadius: CGFloat = 16
    var accent: Color = Arcane.relicGold
    var secondary: Color = Arcane.violet
    var glowOpacity: Double = 0.12

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let outerShape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            let innerShape = RoundedRectangle(cornerRadius: max(8, cornerRadius - 4), style: .continuous)

            ZStack {
                outerShape
                    .stroke(
                        LinearGradient(
                            colors: [
                                accent.opacity(0.36),
                                secondary.opacity(0.14),
                                Color.white.opacity(0.05),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )

                innerShape
                    .inset(by: 4)
                    .stroke(accent.opacity(0.12), lineWidth: 0.8)

                innerShape
                    .inset(by: 8)
                    .stroke(secondary.opacity(0.08), lineWidth: 0.5)

                ForEach(0..<4, id: \.self) { index in
                    cornerFiligree(size: size)
                        .rotationEffect(.degrees(Double(index) * 90))
                }

                Capsule()
                    .fill(accent.opacity(0.2))
                    .frame(width: min(size.width * 0.22, 46), height: 1.2)
                    .offset(y: -size.height * 0.44)

                Capsule()
                    .fill(secondary.opacity(0.16))
                    .frame(width: min(size.width * 0.18, 38), height: 1.2)
                    .offset(y: size.height * 0.44)

                outerShape
                    .stroke(accent.opacity(glowOpacity), lineWidth: 3)
                    .blur(radius: 6)
            }
        }
        .allowsHitTesting(false)
    }

    private func cornerFiligree(size: CGSize) -> some View {
        Path { path in
            path.move(to: CGPoint(x: size.width * 0.12, y: size.height * 0.08))
            path.addQuadCurve(
                to: CGPoint(x: size.width * 0.22, y: size.height * 0.08),
                control: CGPoint(x: size.width * 0.18, y: size.height * 0.12)
            )
            path.addQuadCurve(
                to: CGPoint(x: size.width * 0.26, y: size.height * 0.16),
                control: CGPoint(x: size.width * 0.26, y: size.height * 0.08)
            )
        }
        .stroke(accent.opacity(0.2), style: StrokeStyle(lineWidth: 1, lineCap: .round, lineJoin: .round))
    }
}

struct ArcaneInsetLines: View {
    var accent: Color
    var secondary: Color = Arcane.violet

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size

            ZStack {
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [accent.opacity(0.24), .clear, secondary.opacity(0.12)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: size.width * 0.6, height: 1)
                    .offset(y: -size.height * 0.18)

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [secondary.opacity(0.1), .clear, accent.opacity(0.18)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: size.width * 0.44, height: 1)
                    .offset(y: size.height * 0.2)
            }
        }
        .allowsHitTesting(false)
    }
}
