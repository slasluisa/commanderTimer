import SwiftUI

// MARK: - Section Card

struct SectionCard<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 10) {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Arcane.relicGold.opacity(0.9), Arcane.violet.opacity(0.4)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 4, height: 20)

                    Text(title.uppercased())
                        .font(.chrome(13, weight: .black))
                        .tracking(1.8)
                        .foregroundStyle(Arcane.cream)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(subtitle)
                    .font(.palatino(14, italic: true))
                    .foregroundStyle(Arcane.mist)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Arcane.relicGold.opacity(0.18),
                            Arcane.violet.opacity(0.08),
                            .clear
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)

            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Arcane.obsidian.opacity(0.96),
                                Arcane.void.opacity(0.94)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                RadialGradient(
                    colors: [
                        Arcane.violet.opacity(0.06),
                        .clear
                    ],
                    center: UnitPoint(x: 0.12, y: 0.08),
                    startRadius: 6,
                    endRadius: 180
                )
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            Arcane.relicGold.opacity(0.18),
                            Arcane.violet.opacity(0.08),
                            Color.white.opacity(0.04)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: Color.black.opacity(0.18), radius: 16, y: 6)
    }
}

// MARK: - Metric Pill

struct MetricPill: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.chrome(9, weight: .black))
                .foregroundStyle(Arcane.relicGold.opacity(0.75))
                .tracking(1.6)
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .font(.georgia(20))
                .monospacedDigit()
                .foregroundStyle(Arcane.cream)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Arcane.dusk.opacity(0.9),
                            Arcane.obsidian.opacity(0.94)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            Arcane.relicGold.opacity(0.16),
                            Color.white.opacity(0.04)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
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
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Arcane.dusk.opacity(0.92), Arcane.obsidian.opacity(0.96)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Arcane.relicGold.opacity(0.14), lineWidth: 1)
        )
    }
}
