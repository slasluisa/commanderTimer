import SwiftUI

struct BattlefieldTileBackgroundView: View {
    let player: PlayerState

    var body: some View {
        if let uiImage = ThemeImageStore.shared.uiImage(for: player.theme.imageAssetID) {
            ZStack {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.4), Color(hex: player.theme.primaryHex).opacity(0.35)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        } else {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(hex: player.theme.secondaryHex).opacity(0.8),
                        Color(hex: player.theme.primaryHex).opacity(0.9),
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .overlay(Arcane.void.opacity(0.45))

                RadialGradient(
                    colors: [
                        Color(hex: player.theme.primaryHex).opacity(0.15),
                        Color.clear,
                    ],
                    center: UnitPoint(x: 0.7, y: 0.8),
                    startRadius: 0,
                    endRadius: 300
                )
            }
        }
    }
}
