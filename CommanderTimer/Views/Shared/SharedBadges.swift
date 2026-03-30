import SwiftUI

struct SmallCounterBadge: View {
    let counter: CounterValue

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

    var body: some View {
        HStack(spacing: 6) {
            Text(counter.name)
                .lineLimit(1)
            Text("\(counter.value)")
                .font(.caption.monospacedDigit().weight(.bold))
        }
        .font(.caption2.weight(.black))
        .foregroundStyle(textColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(tint.opacity(0.25), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(counter.name) counter")
        .accessibilityValue(Text("\(counter.value)"))
    }
}

struct TokenBadge: View {
    let icon: String
    let label: String
    let tint: Color

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption2.weight(.black))
            Text(label)
                .font(.caption2.weight(.black))
                .lineLimit(1)
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(tint.opacity(0.25), lineWidth: 1)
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
