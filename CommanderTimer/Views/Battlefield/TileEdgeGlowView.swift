import SwiftUI

struct TileEdgeGlowView: View {
    let primaryColor: Color
    let intensity: Float
    let breathValue: CGFloat // 0-1 breathing animation value

    private var glowOpacity: Double {
        Double(0.1 + intensity * 0.5) * (0.8 + breathValue * 0.2)
    }

    var body: some View {
        ZStack {
            // Inner edge: crisp 1px boundary
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(primaryColor.opacity(0.3), lineWidth: 1)

            // Mid edge: soft glow
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(primaryColor.opacity(glowOpacity), lineWidth: 4)
                .blur(radius: 3)

            // Additional bloom for high intensity
            if intensity > 0.5 {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(primaryColor.opacity(Double(intensity - 0.5) * 0.3), lineWidth: 8)
                    .blur(radius: 8)
            }
        }
        .allowsHitTesting(false)
    }
}
