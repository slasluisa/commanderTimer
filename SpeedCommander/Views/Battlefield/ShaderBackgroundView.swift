// SpeedCommander/Views/Battlefield/ShaderBackgroundView.swift
import SwiftUI

struct ShaderBackgroundView: View {
    let primaryHex: String
    let secondaryHex: String
    let time: Double
    let intensity: Float
    let tension: Float
    let gravity: Float
    let breathPhase: Float
    let touchPosition: CGPoint? // nil = no touch
    let rippleOrigin: CGPoint?  // nil = no ripple
    let rippleStrength: Float
    let rippleTime: Float

    private var temperament: Float {
        ThemeTemperament.compute(primaryHex: primaryHex, secondaryHex: secondaryHex)
    }

    private var color1: Color { Color(hex: primaryHex) }
    private var color2: Color { Color(hex: secondaryHex) }

    private var touchArg: SIMD2<Float> {
        guard let tp = touchPosition else { return SIMD2<Float>(-1, -1) }
        return SIMD2<Float>(Float(tp.x), Float(tp.y))
    }

    private var rippleOriginArg: SIMD2<Float> {
        guard let ro = rippleOrigin else { return SIMD2<Float>(-1, -1) }
        return SIMD2<Float>(Float(ro.x), Float(ro.y))
    }

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation) { timeline in
                let elapsed = time + timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10000)
                Rectangle()
                    .fill(Color(hex: primaryHex).opacity(0.3))
                    .colorEffect(
                        ShaderLibrary.energyField(
                            .float2(geo.size.width, geo.size.height),
                            .float(Float(elapsed)),
                            .float(intensity),
                            .float(tension),
                            .color(color1),
                            .color(color2),
                            .float(temperament),
                            .float(gravity),
                            .float(breathPhase),
                            .float2(touchArg.x, touchArg.y),
                            .float2(rippleOriginArg.x, rippleOriginArg.y),
                            .float(rippleStrength),
                            .float(rippleTime)
                        )
                    )
            }
        }
    }
}

// MARK: - ThemeTemperament

enum ThemeTemperament {
    /// Computes temperament (0.0–1.0) from the hue/saturation distance between two hex colors.
    /// High value = high contrast (complementary). Low value = analogous.
    static func compute(primaryHex: String, secondaryHex: String) -> Float {
        let c1 = UIColor(Color(hex: primaryHex))
        let c2 = UIColor(Color(hex: secondaryHex))

        var h1: CGFloat = 0, s1: CGFloat = 0, b1: CGFloat = 0
        var h2: CGFloat = 0, s2: CGFloat = 0, b2: CGFloat = 0
        c1.getHue(&h1, saturation: &s1, brightness: &b1, alpha: nil)
        c2.getHue(&h2, saturation: &s2, brightness: &b2, alpha: nil)

        // Hue distance on circular scale (0-0.5)
        var hueDist = abs(Float(h1 - h2))
        if hueDist > 0.5 { hueDist = 1.0 - hueDist }
        let normalizedHueDist = hueDist / 0.5 // 0-1

        // Saturation difference
        let satDist = abs(Float(s1 - s2))

        // Weighted combination
        return min(1.0, normalizedHueDist * 0.7 + satDist * 0.3)
    }
}
