import SwiftUI

struct BattlefieldTileBackgroundView: View {
    let player: PlayerState
    var intensity: Float = 0.15
    var tension: Float = 0
    var gravity: Float = 0
    var breathPhase: Float = 0
    var touchPosition: CGPoint? = nil
    var rippleOrigin: CGPoint? = nil
    var rippleStrength: Float = 0
    var rippleTime: Float = 0

    var body: some View {
        if let uiImage = ThemeImageStore.shared.uiImage(for: player.theme.imageAssetID) {
            ZStack {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()

                ShaderBackgroundView(
                    primaryHex: player.theme.primaryHex,
                    secondaryHex: player.theme.secondaryHex,
                    time: 0,
                    intensity: intensity,
                    tension: tension,
                    gravity: gravity,
                    breathPhase: breathPhase,
                    touchPosition: touchPosition,
                    rippleOrigin: rippleOrigin,
                    rippleStrength: rippleStrength,
                    rippleTime: rippleTime
                )
                .opacity(0.6)
            }
        } else {
            ShaderBackgroundView(
                primaryHex: player.theme.primaryHex,
                secondaryHex: player.theme.secondaryHex,
                time: 0,
                intensity: intensity,
                tension: tension,
                gravity: gravity,
                breathPhase: breathPhase,
                touchPosition: touchPosition,
                rippleOrigin: rippleOrigin,
                rippleStrength: rippleStrength,
                rippleTime: rippleTime
            )
        }
    }
}
