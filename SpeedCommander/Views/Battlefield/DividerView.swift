// SpeedCommander/Views/Battlefield/DividerView.swift
import SwiftUI

enum DividerAxis {
    case horizontal
    case vertical
}

struct DividerView: View {
    let axis: DividerAxis
    let tension: Float
    var flowProgress: Float = -1
    var flowColor: Color = Arcane.violet
    var pulseStrength: Float = 0
    var pulseColor: Color = Arcane.bloodRose

    static let thickness: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation) { timeline in
                let time = Float(timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10000))
                Rectangle()
                    .fill(Color.black)
                    .colorEffect(
                        ShaderLibrary.dividerEnergy(
                            .float2(Float(geo.size.width), Float(geo.size.height)),
                            .float(time),
                            .float(tension),
                            .color(Arcane.lavender),
                            .float(flowProgress),
                            .color(flowColor),
                            .float(pulseStrength)
                        )
                    )
            }
        }
        .frame(
            width: axis == .vertical ? DividerView.thickness : nil,
            height: axis == .horizontal ? DividerView.thickness : nil
        )
    }
}
