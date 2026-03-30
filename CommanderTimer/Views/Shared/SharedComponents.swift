import SwiftUI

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
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Arcane.faded)
                    .fixedSize(horizontal: false, vertical: true)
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
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .font(.georgia(20))
                .monospacedDigit()
                .foregroundStyle(Arcane.cream)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Arcane.obsidian, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
        .accessibilityValue(Text(value))
    }
}

// MARK: - Adaptive Stack

struct AdaptiveStack<Content: View>: View {
    let isVertical: Bool
    var horizontalAlignment: HorizontalAlignment = .leading
    var spacing: CGFloat = 12
    @ViewBuilder let content: Content

    var body: some View {
        if isVertical {
            VStack(alignment: horizontalAlignment, spacing: spacing) {
                content
            }
        } else {
            HStack(spacing: spacing) {
                content
            }
        }
    }
}

// MARK: - Slider Row

struct ArcaneSliderRow: View {
    let label: String
    let valueText: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Arcane.cream)
                Spacer()
                Text(valueText)
                    .font(.georgia(16, bold: true))
                    .foregroundStyle(Arcane.lavender)
                    .monospacedDigit()
            }
            Slider(value: $value, in: range, step: step)
                .tint(Arcane.violet)
        }
    }
}

// MARK: - Async State Card

struct AsyncStateCard: View {
    let icon: String
    let title: String
    let message: String
    var showsProgress = false
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 12) {
            if showsProgress {
                ProgressView()
                    .tint(Arcane.violet)
            } else {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(Arcane.relicGold)
            }

            VStack(spacing: 6) {
                Text(title)
                    .font(.georgia(16, bold: true))
                    .foregroundStyle(Arcane.cream)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.palatino(14, italic: true))
                    .foregroundStyle(Arcane.mist)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(ArcaneButtonStyle())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(Arcane.dusk, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}
