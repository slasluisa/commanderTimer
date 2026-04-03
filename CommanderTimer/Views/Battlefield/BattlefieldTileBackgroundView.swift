import SwiftUI

struct BattlefieldTileBackgroundView: View {
    let player: PlayerState
    var edge: TableEdge = .bottom
    var intensity: Float = 0.15
    var tension: Float = 0
    var gravity: Float = 0
    var breathPhase: Float = 0
    var touchPosition: CGPoint? = nil
    var rippleOrigin: CGPoint? = nil
    var rippleStrength: Float = 0
    var rippleTime: Float = 0

    @StateObject private var artManager: CommanderArtManager = .shared

    private var customThemeImage: UIImage? {
        ThemeImageStore.shared.uiImage(for: player.theme.imageAssetID)
    }

    private var commanderArt: UIImage? {
        guard !player.primaryCommanderName.isEmpty else { return nil }
        return artManager.art(for: player.primaryCommanderName)
    }

    /// The background image to show behind the shader, if any.
    private var underlayImage: UIImage? {
        customThemeImage ?? commanderArt
    }

    /// Shader opacity: lower when compositing over an image, full when shader-only.
    private var shaderOpacity: Double {
        if customThemeImage != nil { return 0.6 }
        if commanderArt != nil { return 0.55 }
        return 1.0
    }

    /// Underlay treatment: custom photos shown crisp, commander art blurred/desaturated.
    private var shouldTreatAsCommanderArt: Bool {
        customThemeImage == nil && commanderArt != nil
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if let image = underlayImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .rotationEffect(.degrees(edge.rotation))
                        .blur(radius: shouldTreatAsCommanderArt ? 16 : 0)
                        .saturation(shouldTreatAsCommanderArt ? 0.4 : 1.0)
                        .opacity(shouldTreatAsCommanderArt ? 0.4 : 1.0)
                        .clipped()
                }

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
                .frame(width: geometry.size.width, height: geometry.size.height)
                .opacity(shaderOpacity)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
        }
        .onAppear {
            artManager.fetchArtIfNeeded(for: player.primaryCommanderName)
        }
        .onChange(of: player.primaryCommanderName) { _, newName in
            artManager.fetchArtIfNeeded(for: newName)
        }
    }
}
