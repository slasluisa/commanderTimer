import SwiftUI

extension ArcaneGlyph {
    func commandCenterGlyph(in rect: CGRect) -> some View {
        ZStack {
            Circle()
                .strokeBorder(primary, lineWidth: lineWidth)
                .padding(rect.width * 0.22)

            diamond()
                .stroke(primary, style: StrokeStyle(lineWidth: lineWidth, lineJoin: .round))
                .frame(width: rect.width * 0.34, height: rect.height * 0.34)

            OrbitArc(startAngle: .degrees(215), endAngle: .degrees(330))
                .stroke(secondary, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .frame(width: rect.width * 0.62, height: rect.height * 0.62)

            Circle()
                .fill(secondary)
                .frame(width: rect.width * 0.09, height: rect.width * 0.09)
                .offset(x: rect.width * 0.21, y: -rect.height * 0.16)
        }
    }

    func monarchGlyph(in rect: CGRect) -> some View {
        ZStack {
            Path { path in
                path.move(to: CGPoint(x: rect.width * 0.2, y: rect.height * 0.64))
                path.addLine(to: CGPoint(x: rect.width * 0.28, y: rect.height * 0.36))
                path.addLine(to: CGPoint(x: rect.width * 0.42, y: rect.height * 0.5))
                path.addLine(to: CGPoint(x: rect.width * 0.5, y: rect.height * 0.26))
                path.addLine(to: CGPoint(x: rect.width * 0.58, y: rect.height * 0.5))
                path.addLine(to: CGPoint(x: rect.width * 0.72, y: rect.height * 0.36))
                path.addLine(to: CGPoint(x: rect.width * 0.8, y: rect.height * 0.64))
                path.addLine(to: CGPoint(x: rect.width * 0.2, y: rect.height * 0.64))
            }
            .stroke(primary, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))

            RoundedRectangle(cornerRadius: rect.width * 0.04, style: .continuous)
                .stroke(primary, lineWidth: lineWidth)
                .frame(width: rect.width * 0.54, height: rect.height * 0.11)
                .offset(y: rect.height * 0.12)

            Circle()
                .fill(secondary)
                .frame(width: rect.width * 0.08, height: rect.width * 0.08)
                .offset(y: -rect.height * 0.16)
        }
    }

    func initiativeGlyph(in rect: CGRect) -> some View {
        ZStack {
            Path { path in
                path.move(to: CGPoint(x: rect.width * 0.5, y: rect.height * 0.18))
                path.addLine(to: CGPoint(x: rect.width * 0.76, y: rect.height * 0.3))
                path.addLine(to: CGPoint(x: rect.width * 0.68, y: rect.height * 0.7))
                path.addLine(to: CGPoint(x: rect.width * 0.5, y: rect.height * 0.84))
                path.addLine(to: CGPoint(x: rect.width * 0.32, y: rect.height * 0.7))
                path.addLine(to: CGPoint(x: rect.width * 0.24, y: rect.height * 0.3))
                path.closeSubpath()
            }
            .stroke(primary, style: StrokeStyle(lineWidth: lineWidth, lineJoin: .round))

            Path { path in
                path.move(to: CGPoint(x: rect.width * 0.38, y: rect.height * 0.58))
                path.addLine(to: CGPoint(x: rect.width * 0.47, y: rect.height * 0.42))
                path.addLine(to: CGPoint(x: rect.width * 0.41, y: rect.height * 0.42))
                path.addLine(to: CGPoint(x: rect.width * 0.62, y: rect.height * 0.2))
                path.addLine(to: CGPoint(x: rect.width * 0.54, y: rect.height * 0.42))
                path.addLine(to: CGPoint(x: rect.width * 0.61, y: rect.height * 0.42))
                path.addLine(to: CGPoint(x: rect.width * 0.46, y: rect.height * 0.65))
                path.closeSubpath()
            }
            .fill(secondary)
        }
    }

    func dayGlyph(in rect: CGRect) -> some View {
        ZStack {
            Circle()
                .strokeBorder(primary, lineWidth: lineWidth)
                .frame(width: rect.width * 0.34, height: rect.width * 0.34)

            ForEach(0..<8, id: \.self) { index in
                Capsule()
                    .fill(primary)
                    .frame(width: rect.width * 0.08, height: lineWidth * 1.3)
                    .offset(y: -rect.height * 0.28)
                    .rotationEffect(.degrees(Double(index) * 45))
            }
        }
    }

    func nightGlyph(in rect: CGRect) -> some View {
        ZStack {
            Path { path in
                path.addEllipse(in: CGRect(
                    x: rect.width * 0.24,
                    y: rect.height * 0.22,
                    width: rect.width * 0.28,
                    height: rect.height * 0.42
                ))
                path.addEllipse(in: CGRect(
                    x: rect.width * 0.34,
                    y: rect.height * 0.19,
                    width: rect.width * 0.24,
                    height: rect.height * 0.42
                ))
            }
            .fill(primary, style: FillStyle(eoFill: true))

            DiamondShape()
                .fill(secondary)
                .frame(width: rect.width * 0.11, height: rect.width * 0.11)
                .offset(x: rect.width * 0.2, y: -rect.height * 0.12)
        }
    }

    func turnPassGlyph(in rect: CGRect) -> some View {
        ZStack {
            OrbitArc(startAngle: .degrees(120), endAngle: .degrees(408))
                .stroke(primary, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .frame(width: rect.width * 0.54, height: rect.height * 0.54)

            Path { path in
                path.move(to: CGPoint(x: rect.width * 0.68, y: rect.height * 0.34))
                path.addLine(to: CGPoint(x: rect.width * 0.78, y: rect.height * 0.38))
                path.addLine(to: CGPoint(x: rect.width * 0.71, y: rect.height * 0.46))
            }
            .stroke(primary, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))

            DiamondShape()
                .fill(secondary)
                .frame(width: rect.width * 0.12, height: rect.width * 0.12)
        }
    }

    func priorityGlyph(in rect: CGRect) -> some View {
        ZStack {
            StarburstShape(points: 8, innerScale: 0.58)
                .stroke(primary, style: StrokeStyle(lineWidth: lineWidth, lineJoin: .round))
                .frame(width: rect.width * 0.56, height: rect.height * 0.56)

            DiamondShape()
                .fill(secondary)
                .frame(width: rect.width * 0.16, height: rect.width * 0.16)
        }
    }

    func priorityReleaseGlyph(in rect: CGRect) -> some View {
        ZStack {
            priorityGlyph(in: rect)
            Capsule()
                .fill(primary)
                .frame(width: rect.width * 0.54, height: lineWidth * 1.3)
                .rotationEffect(.degrees(-34))
        }
    }

    func commanderDamageGlyph(in rect: CGRect) -> some View {
        ZStack {
            Path { path in
                path.move(to: CGPoint(x: rect.width * 0.5, y: rect.height * 0.2))
                path.addLine(to: CGPoint(x: rect.width * 0.76, y: rect.height * 0.31))
                path.addLine(to: CGPoint(x: rect.width * 0.69, y: rect.height * 0.74))
                path.addLine(to: CGPoint(x: rect.width * 0.5, y: rect.height * 0.86))
                path.addLine(to: CGPoint(x: rect.width * 0.31, y: rect.height * 0.74))
                path.addLine(to: CGPoint(x: rect.width * 0.24, y: rect.height * 0.31))
                path.closeSubpath()
            }
            .stroke(primary, style: StrokeStyle(lineWidth: lineWidth, lineJoin: .round))

            Path { path in
                path.move(to: CGPoint(x: rect.width * 0.38, y: rect.height * 0.69))
                path.addLine(to: CGPoint(x: rect.width * 0.48, y: rect.height * 0.5))
                path.addLine(to: CGPoint(x: rect.width * 0.44, y: rect.height * 0.5))
                path.addLine(to: CGPoint(x: rect.width * 0.62, y: rect.height * 0.27))
                path.addLine(to: CGPoint(x: rect.width * 0.54, y: rect.height * 0.52))
                path.addLine(to: CGPoint(x: rect.width * 0.59, y: rect.height * 0.52))
                path.addLine(to: CGPoint(x: rect.width * 0.46, y: rect.height * 0.72))
            }
            .stroke(secondary, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
        }
    }

    func lifeTotalsGlyph(in rect: CGRect) -> some View {
        ZStack {
            Capsule()
                .fill(primary.opacity(0.92))
                .frame(width: rect.width * 0.18, height: lineWidth * 1.4)
                .offset(x: -rect.width * 0.19)

            Capsule()
                .fill(primary.opacity(0.92))
                .frame(width: rect.width * 0.18, height: lineWidth * 1.4)
                .offset(x: rect.width * 0.19)

            Capsule()
                .fill(primary.opacity(0.92))
                .frame(width: lineWidth * 1.4, height: rect.height * 0.18)
                .offset(x: rect.width * 0.19)

            Capsule()
                .fill(secondary)
                .frame(width: lineWidth * 1.4, height: rect.height * 0.54)
        }
    }

    func plusMinusGlyph(in rect: CGRect, isPlus: Bool) -> some View {
        ZStack {
            diamond()
                .stroke(primary, style: StrokeStyle(lineWidth: lineWidth, lineJoin: .round))
                .frame(width: rect.width * 0.48, height: rect.width * 0.48)

            Capsule()
                .fill(secondary)
                .frame(width: rect.width * 0.22, height: lineWidth * 1.5)

            if isPlus {
                Capsule()
                    .fill(secondary)
                    .frame(width: lineWidth * 1.5, height: rect.height * 0.22)
            }
        }
    }

    func gameGlyph(in rect: CGRect) -> some View {
        ZStack {
            DiamondShape()
                .stroke(primary, style: StrokeStyle(lineWidth: lineWidth, lineJoin: .round))
                .frame(width: rect.width * 0.22, height: rect.width * 0.22)

            ForEach([(-0.22, 0.1), (0.22, 0.1), (0.0, -0.22)], id: \.0) { x, y in
                Circle()
                    .strokeBorder(primary, lineWidth: lineWidth)
                    .frame(width: rect.width * 0.18, height: rect.width * 0.18)
                    .offset(x: rect.width * x, y: rect.height * y)
            }
        }
    }

    func logGlyph(in rect: CGRect) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: rect.width * 0.12, style: .continuous)
                .stroke(primary, lineWidth: lineWidth)
                .frame(width: rect.width * 0.46, height: rect.height * 0.58)
                .offset(x: rect.width * 0.04)

            Capsule()
                .fill(primary)
                .frame(width: lineWidth * 1.3, height: rect.height * 0.46)
                .offset(x: -rect.width * 0.2)

            ForEach(0..<3, id: \.self) { index in
                Capsule()
                    .fill(secondary.opacity(0.9 - Double(index) * 0.18))
                    .frame(width: rect.width * 0.18, height: lineWidth * 1.1)
                    .offset(x: rect.width * 0.03, y: rect.height * (-0.12 + Double(index) * 0.13))
            }
        }
    }

    func toolsGlyph(in rect: CGRect) -> some View {
        ZStack {
            PolygonShape(sides: 6)
                .stroke(primary, lineWidth: lineWidth)
                .frame(width: rect.width * 0.5, height: rect.width * 0.5)

            ForEach([(-0.1, -0.08), (0.12, -0.12), (0.06, 0.14)], id: \.0) { x, y in
                Circle()
                    .fill(secondary)
                    .frame(width: rect.width * 0.08, height: rect.width * 0.08)
                    .offset(x: rect.width * x, y: rect.height * y)
            }
        }
    }

    func cardsGlyph(in rect: CGRect) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: rect.width * 0.06, style: .continuous)
                .stroke(secondary, lineWidth: lineWidth)
                .frame(width: rect.width * 0.34, height: rect.height * 0.44)
                .offset(x: rect.width * 0.11, y: -rect.height * 0.04)

            RoundedRectangle(cornerRadius: rect.width * 0.06, style: .continuous)
                .stroke(primary, lineWidth: lineWidth)
                .frame(width: rect.width * 0.34, height: rect.height * 0.44)
                .offset(x: -rect.width * 0.08, y: rect.height * 0.08)
        }
    }

    func modesGlyph(in rect: CGRect) -> some View {
        ZStack {
            ForEach([(-0.15, 0.06), (0.0, -0.12), (0.15, 0.06)], id: \.0) { x, y in
                DiamondShape()
                    .stroke(primary.opacity(0.8), lineWidth: lineWidth)
                    .frame(width: rect.width * 0.2, height: rect.width * 0.2)
                    .offset(x: rect.width * x, y: rect.height * y)
            }

            DiamondShape()
                .fill(secondary)
                .frame(width: rect.width * 0.08, height: rect.width * 0.08)
        }
    }

    func historyGlyph(in rect: CGRect) -> some View {
        ZStack {
            Circle()
                .strokeBorder(primary, lineWidth: lineWidth)
                .frame(width: rect.width * 0.46, height: rect.width * 0.46)

            Capsule()
                .fill(secondary)
                .frame(width: lineWidth * 1.3, height: rect.height * 0.14)
                .offset(y: -rect.height * 0.05)

            Capsule()
                .fill(primary)
                .frame(width: rect.width * 0.14, height: lineWidth * 1.3)
                .offset(x: rect.width * 0.06, y: rect.height * 0.07)
        }
    }

    func settingsGlyph(in rect: CGRect) -> some View {
        ZStack {
            ForEach(0..<6, id: \.self) { index in
                Capsule()
                    .fill(primary)
                    .frame(width: rect.width * 0.09, height: lineWidth * 1.3)
                    .offset(y: -rect.height * 0.27)
                    .rotationEffect(.degrees(Double(index) * 60))
            }

            Circle()
                .strokeBorder(primary, lineWidth: lineWidth)
                .frame(width: rect.width * 0.38, height: rect.width * 0.38)

            Circle()
                .fill(secondary)
                .frame(width: rect.width * 0.11, height: rect.width * 0.11)
        }
    }

    func victoryGlyph(in rect: CGRect) -> some View {
        ZStack {
            monarchGlyph(in: rect)

            ForEach(0..<4, id: \.self) { index in
                Capsule()
                    .fill(secondary.opacity(0.72))
                    .frame(width: rect.width * 0.08, height: lineWidth * 1.2)
                    .offset(y: -rect.height * 0.4)
                    .rotationEffect(.degrees(45 + Double(index) * 30))
            }
        }
    }

    func defeatGlyph(in rect: CGRect) -> some View {
        ZStack {
            Circle()
                .strokeBorder(primary, lineWidth: lineWidth)
                .frame(width: rect.width * 0.5, height: rect.width * 0.5)

            Path { path in
                path.move(to: CGPoint(x: rect.width * 0.35, y: rect.height * 0.35))
                path.addLine(to: CGPoint(x: rect.width * 0.65, y: rect.height * 0.65))
                path.move(to: CGPoint(x: rect.width * 0.65, y: rect.height * 0.35))
                path.addLine(to: CGPoint(x: rect.width * 0.35, y: rect.height * 0.65))
            }
            .stroke(secondary, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
        }
    }

    func diamond() -> DiamondShape {
        DiamondShape()
    }
}
