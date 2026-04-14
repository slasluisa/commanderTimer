import SwiftUI

enum ArcaneGlyphKind: Hashable {
    case commandCenter
    case monarch
    case initiative
    case day
    case night
    case turnPass
    case priority
    case priorityRelease
    case commanderDamage
    case lifeTotals
    case lifeGain
    case lifeLoss
    case game
    case log
    case tools
    case cards
    case modes
    case history
    case settings
    case victory
    case defeat
}

struct ArcaneGlyph: View {
    let kind: ArcaneGlyphKind
    var primary: Color = Arcane.relicGold
    var secondary: Color = Arcane.violet
    var lineWidth: CGFloat = 1.8
    var ornamentOpacity: Double = 0.16

    var body: some View {
        GeometryReader { geometry in
            let rect = CGRect(origin: .zero, size: geometry.size)

            ZStack {
                ornamentRing(in: rect)
                glyph(in: rect)
            }
            .frame(width: rect.width, height: rect.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .drawingGroup()
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func glyph(in rect: CGRect) -> some View {
        switch kind {
        case .commandCenter:
            commandCenterGlyph(in: rect)
        case .monarch:
            monarchGlyph(in: rect)
        case .initiative:
            initiativeGlyph(in: rect)
        case .day:
            dayGlyph(in: rect)
        case .night:
            nightGlyph(in: rect)
        case .turnPass:
            turnPassGlyph(in: rect)
        case .priority:
            priorityGlyph(in: rect)
        case .priorityRelease:
            priorityReleaseGlyph(in: rect)
        case .commanderDamage:
            commanderDamageGlyph(in: rect)
        case .lifeTotals:
            lifeTotalsGlyph(in: rect)
        case .lifeGain:
            plusMinusGlyph(in: rect, isPlus: true)
        case .lifeLoss:
            plusMinusGlyph(in: rect, isPlus: false)
        case .game:
            gameGlyph(in: rect)
        case .log:
            logGlyph(in: rect)
        case .tools:
            toolsGlyph(in: rect)
        case .cards:
            cardsGlyph(in: rect)
        case .modes:
            modesGlyph(in: rect)
        case .history:
            historyGlyph(in: rect)
        case .settings:
            settingsGlyph(in: rect)
        case .victory:
            victoryGlyph(in: rect)
        case .defeat:
            defeatGlyph(in: rect)
        }
    }

    private func ornamentRing(in rect: CGRect) -> some View {
        ZStack {
            Circle()
                .strokeBorder(primary.opacity(ornamentOpacity * 0.8), lineWidth: lineWidth * 0.75)
                .padding(rect.width * 0.08)

            Circle()
                .strokeBorder(secondary.opacity(ornamentOpacity), lineWidth: lineWidth * 0.5)
                .padding(rect.width * 0.18)

            ForEach(0..<4, id: \.self) { index in
                Capsule()
                    .fill(primary.opacity(ornamentOpacity))
                    .frame(width: rect.width * 0.12, height: lineWidth)
                    .offset(y: -rect.height * 0.37)
                    .rotationEffect(.degrees(Double(index) * 90))
            }
        }
    }
}
