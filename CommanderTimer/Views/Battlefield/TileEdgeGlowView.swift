import SwiftUI

struct TileEdgeGlowView: View {
    let primaryColor: Color
    let intensity: Float
    let breathValue: CGFloat // 0-1 breathing animation value

    private var glowOpacity: Double {
        Double(0.15 + intensity * 0.65) * (0.85 + breathValue * 0.15)
    }

    var body: some View {
        ZStack {
            // Inner edge: crisp boundary
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(primaryColor.opacity(Double(0.35 + intensity * 0.35)), lineWidth: 1.5)

            // Mid edge: soft glow
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(primaryColor.opacity(glowOpacity), lineWidth: 5)
                .blur(radius: 4)

            // Bloom for elevated intensity
            if intensity > 0.4 {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(primaryColor.opacity(Double(intensity - 0.3) * 0.45), lineWidth: 10)
                    .blur(radius: 10)
            }

            // Hot bloom for urgent/critical
            if intensity > 0.75 {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(primaryColor.opacity(Double(intensity - 0.7) * 0.35), lineWidth: 16)
                    .blur(radius: 16)
            }
        }
        .allowsHitTesting(false)
    }
}
