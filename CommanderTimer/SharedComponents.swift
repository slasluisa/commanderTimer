import SwiftUI
import UIKit

// MARK: - Haptics

@MainActor
enum Haptics {
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func heavy() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }

    static func tick() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
}

// MARK: - Section Card

struct SectionCard<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.georgia(15))
                    .foregroundStyle(Arcane.lavender)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Arcane.faded)
            }
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Arcane.obsidian, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Arcane.relicGold.opacity(0.1), lineWidth: 1)
        )
    }
}

// MARK: - Metric Pill

struct MetricPill: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(Arcane.faded)
                .tracking(1)
            Text(value)
                .font(.georgia(20))
                .monospacedDigit()
                .foregroundStyle(Arcane.cream)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Arcane.obsidian, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

// MARK: - Counter Badge

struct SmallCounterBadge: View {
    let counter: CounterValue

    private var tint: Color {
        switch counter.name.lowercased() {
        case "poison": return Arcane.bloodRose
        case "energy": return Arcane.etherBlue
        default: return Arcane.mist
        }
    }

    private var textColor: Color {
        switch counter.name.lowercased() {
        case "poison": return Color(hex: "#FF8AAA")
        case "energy": return Arcane.etherBlue
        default: return Arcane.mist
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
    }
}

// MARK: - Flow Layout

struct FlowLayout<Data, Content>: View where Data: RandomAccessCollection, Data.Element == (key: String, value: String), Content: View {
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

// MARK: - Formatted Duration

extension GameStore {
    func formattedDuration(_ interval: TimeInterval) -> String {
        let totalSeconds = max(0, Int(interval))
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
