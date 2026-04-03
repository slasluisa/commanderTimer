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
    var isActive: Bool = false

    @StateObject private var artManager: CommanderArtManager = .shared
    @State private var artVisible = false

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
        if commanderArt != nil { return 0.42 }
        return 1.0
    }

    /// Underlay treatment: custom photos shown crisp, commander art composited with vignette.
    private var shouldTreatAsCommanderArt: Bool {
        customThemeImage == nil && commanderArt != nil
    }

    /// Active players get slightly more vivid art.
    private var artOpacity: Double {
        isActive ? 0.62 : 0.52
    }

    private var artSaturation: Double {
        isActive ? 0.8 : 0.65
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Custom theme image: shown crisp, no vignette
                if let customImage = customThemeImage {
                    Image(uiImage: customImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .rotationEffect(.degrees(edge.rotation))
                        .clipped()
                }

                // Commander art: composited with vignette mask and theme tint
                if shouldTreatAsCommanderArt, let artImage = commanderArt {
                    commanderArtLayer(artImage, in: geometry.size)
                        .opacity(artVisible ? 1 : 0)
                        .animation(.easeOut(duration: 0.6), value: artVisible)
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
            if commanderArt != nil { artVisible = true }
        }
        .onChange(of: player.primaryCommanderName) { _, newName in
            artVisible = false
            artManager.fetchArtIfNeeded(for: newName)
        }
        .onChange(of: commanderArt != nil) { _, hasArt in
            if hasArt { artVisible = true }
        }
    }

    // MARK: - Commander Art Layer

    @ViewBuilder
    private func commanderArtLayer(_ image: UIImage, in size: CGSize) -> some View {
        let themeColor = Color(hex: player.theme.secondaryHex)

        Image(uiImage: image)
            .resizable()
            .scaledToFill()
            .frame(width: size.width, height: size.height)
            .rotationEffect(.degrees(edge.rotation))
            .blur(radius: 4)
            .saturation(artSaturation)
            .opacity(artOpacity)
            .overlay(
                // Theme color tint — multiply-style blend for cohesion
                themeColor.opacity(0.18)
                    .blendMode(.overlay)
            )
            .mask(
                // Radial vignette: bright center, dark edges
                RadialGradient(
                    gradient: Gradient(stops: [
                        .init(color: .white, location: 0.0),
                        .init(color: .white.opacity(0.9), location: 0.3),
                        .init(color: .white.opacity(0.5), location: 0.65),
                        .init(color: .clear, location: 1.0)
                    ]),
                    center: .center,
                    startRadius: 0,
                    endRadius: max(size.width, size.height) * 0.7
                )
            )
            .clipped()
    }
}
