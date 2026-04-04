import SwiftUI

struct SmallCounterBadge: View {
    let counter: CounterValue

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var popScale: CGFloat = 1.0
    @State private var poisonDrip: CGFloat = 0
    @State private var energyGlow: CGFloat = 0.3

    private var tint: Color {
        switch counter.name.lowercased() {
        case "poison":
            return Arcane.bloodRose
        case "energy":
            return Arcane.etherBlue
        default:
            return Arcane.mist
        }
    }

    private var textColor: Color {
        switch counter.name.lowercased() {
        case "poison":
            return Color(hex: "#FF8AAA")
        case "energy":
            return Arcane.etherBlue
        default:
            return Arcane.mist
        }
    }

    private var glyph: ArcaneGlyphKind {
        switch counter.name.lowercased() {
        case "poison":
            return .commanderDamage
        case "energy":
            return .modes
        default:
            return .lifeTotals
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            ArcaneGlyph(
                kind: glyph,
                primary: tint,
                secondary: textColor,
                lineWidth: 1.3,
                ornamentOpacity: 0.08
            )
            .frame(width: 14, height: 14)

            Text(counter.name)
                .lineLimit(1)
            Text("\(counter.value)")
                .font(.chrome(13, weight: .black).monospacedDigit())
                .contentTransition(reduceMotion ? .identity : .numericText())
                .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: counter.value)
        }
        .font(.chrome(11, weight: .black))
        .foregroundStyle(textColor)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(tint.opacity(0.2), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.35), lineWidth: 1)
        )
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
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(counter.name) counter")
        .accessibilityValue(Text("\(counter.value)"))
    }
}

struct TokenBadge: View {
    let glyph: ArcaneGlyphKind
    let label: String
    let tint: Color

    var body: some View {
        HStack(spacing: 6) {
            ArcaneGlyph(
                kind: glyph,
                primary: tint,
                secondary: Arcane.cream,
                lineWidth: 1.3,
                ornamentOpacity: 0.08
            )
            .frame(width: 14, height: 14)

            Text(label)
                .font(.chrome(12, weight: .black))
                .lineLimit(1)
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(tint.opacity(0.2))
                ArcaneNoiseOverlay(seed: label, tint: tint, opacity: 0.04, density: 32)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.35), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(label)
    }
}

struct FlowLayout<Data, Content>: View
where Data: RandomAccessCollection, Data.Element == (key: String, value: String), Content: View {
    let items: Data
    let itemContent: (String, String) -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, pair in
                itemContent(pair.key, pair.value)
            }
        }
    }
}
