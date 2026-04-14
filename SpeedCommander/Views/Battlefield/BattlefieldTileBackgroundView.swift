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
    var isEliminated: Bool = false
    var isLeading: Bool = false
    var isInPeril: Bool = false

    @StateObject private var artManager: CommanderArtManager = .shared
    @State private var artVisible = false

    private var customThemeImage: UIImage? {
        ThemeImageStore.shared.uiImage(for: player.theme.imageAssetID)
    }

    private var commanderArt: UIImage? {
        guard !player.primaryCommanderName.isEmpty else { return nil }
        return artManager.art(for: player.primaryCommanderName)
    }

    /// Shader opacity: lower when compositing over an image, full when shader-only.
    private var shaderOpacity: Double {
        if customThemeImage != nil { return 0.55 }
        if commanderArt != nil { return 0.5 }
        return 1.0
    }

    /// Underlay treatment: custom photos shown crisp, commander art composited with vignette.
    private var shouldTreatAsCommanderArt: Bool {
        customThemeImage == nil && commanderArt != nil
    }

    /// Active players get more vivid art.
    private var artOpacity: Double {
        isActive ? 0.72 : 0.6
    }

    private var artSaturation: Double {
        if isEliminated { return 0.0 }
        return isActive ? 0.85 : 0.72
    }

    /// Frame accent color based on game state
    private var frameColor: Color {
        if isEliminated { return Arcane.bloodRose }
        if isLeading { return Arcane.relicGold }
        if isInPeril { return Arcane.bloodRose }
        if isActive { return Arcane.violet }
        return Color(hex: player.theme.secondaryHex)
    }

    private var frameOpacity: Double {
        if isEliminated || isLeading || isInPeril { return 0.6 }
        if isActive { return 0.4 }
        return 0.2
    }

    private var watermarkGlyph: ArcaneGlyphKind {
        if isEliminated { return .defeat }
        if isLeading { return .victory }
        if isInPeril { return .commanderDamage }
        if isActive { return .turnPass }
        return .commandCenter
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

                // Commander art: portrait zone + ambient background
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

                // Directional arcane light gives the tile a stronger focal plane.
                LinearGradient(
                    colors: [
                        Color.white.opacity(isActive ? 0.06 : 0.035),
                        .clear,
                        Color.black.opacity(isEliminated ? 0.2 : 0.08)
                    ],
                    startPoint: edge == .bottom ? .top : edge == .top ? .bottom : (edge == .left ? .trailing : .leading),
                    endPoint: edge == .bottom ? .bottom : edge == .top ? .top : (edge == .left ? .leading : .trailing)
                )

                ArcaneGlyph(
                    kind: watermarkGlyph,
                    primary: frameColor.opacity(0.3),
                    secondary: Arcane.relicGold.opacity(0.18),
                    lineWidth: 1.4,
                    ornamentOpacity: 0.04
                )
                .frame(width: geometry.size.width * 0.32, height: geometry.size.width * 0.32)
                .rotationEffect(.degrees(edge.rotation))
                .opacity(isEliminated ? 0.12 : 0.16)
                .offset(watermarkOffset(for: geometry.size))
                .blendMode(.screen)

                ArcaneNoiseOverlay(
                    seed: player.id.rawValue.uuidString,
                    tint: Arcane.relicGold,
                    opacity: shouldTreatAsCommanderArt ? 0.05 : 0.07,
                    density: shouldTreatAsCommanderArt ? 100 : 140
                )

                edgeVignette(in: geometry.size)

                ArcaneEtchedFrame(
                    cornerRadius: 16,
                    accent: frameColor.opacity(frameOpacity + 0.18),
                    secondary: Arcane.relicGold.opacity(0.7),
                    glowOpacity: isActive ? 0.12 : 0.05
                )

                ArcaneInsetLines(accent: frameColor.opacity(0.58), secondary: Arcane.relicGold.opacity(0.4))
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

        ZStack {
            // Background ambient layer: blurred art fills the full tile
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size.width, height: size.height)
                .rotationEffect(.degrees(edge.rotation))
                .blur(radius: 12)
                .saturation(artSaturation * 0.6)
                .opacity(0.3)
                .clipped()

            // Portrait zone: crisp art in the upper portion (from player's perspective)
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size.width, height: size.height)
                .rotationEffect(.degrees(edge.rotation))
                .blur(radius: 1.5)
                .saturation(artSaturation)
                .opacity(artOpacity)
                .overlay(
                    themeColor.opacity(0.12)
                        .blendMode(.overlay)
                )
                .mask(
                    // Portrait mask: visible in upper 40%, fading to shader below
                    LinearGradient(
                        stops: [
                            .init(color: .white, location: 0.0),
                            .init(color: .white.opacity(0.85), location: 0.2),
                            .init(color: .white.opacity(0.5), location: 0.35),
                            .init(color: .clear, location: 0.5)
                        ],
                        startPoint: portraitGradientStart,
                        endPoint: portraitGradientEnd
                    )
                )
                .clipped()

            // Portrait frame accent line
            portraitFrameLine(in: size)

            ArcaneGlyph(
                kind: .commandCenter,
                primary: frameColor.opacity(frameOpacity + 0.12),
                secondary: Arcane.relicGold.opacity(0.42),
                lineWidth: 1.2,
                ornamentOpacity: 0.05
            )
            .frame(width: size.width * 0.18, height: size.width * 0.18)
            .rotationEffect(.degrees(edge.rotation))
            .offset(portraitGlyphOffset(in: size))
            .blendMode(.screen)

            // State-reactive overlay on the art
            if isEliminated {
                // Desaturated + crack tint
                Color.black.opacity(0.3)
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .white, location: 0.0),
                                .init(color: .clear, location: 0.4)
                            ],
                            startPoint: portraitGradientStart,
                            endPoint: portraitGradientEnd
                        )
                    )
            }

            if isInPeril && !isEliminated {
                // Red vignette over art when in danger
                Arcane.bloodRose.opacity(0.08)
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .white, location: 0.0),
                                .init(color: .clear, location: 0.35)
                            ],
                            startPoint: portraitGradientStart,
                            endPoint: portraitGradientEnd
                        )
                    )
                    .blendMode(.overlay)
            }

            if isLeading && !isEliminated {
                // Golden halo over art when leading
                Arcane.relicGold.opacity(0.06)
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .white, location: 0.0),
                                .init(color: .clear, location: 0.3)
                            ],
                            startPoint: portraitGradientStart,
                            endPoint: portraitGradientEnd
                        )
                    )
                    .blendMode(.screen)
            }
        }
    }

    // MARK: - Portrait Orientation Helpers

    /// Gradient start/end points based on edge rotation
    /// so the portrait zone is always at the "top" from the player's perspective
    private var portraitGradientStart: UnitPoint {
        switch edge {
        case .bottom: return .top
        case .top:    return .bottom
        case .left:   return .trailing
        case .right:  return .leading
        }
    }

    private var portraitGradientEnd: UnitPoint {
        switch edge {
        case .bottom: return .bottom
        case .top:    return .top
        case .left:   return .leading
        case .right:  return .trailing
        }
    }

    @ViewBuilder
    private func portraitFrameLine(in size: CGSize) -> some View {
        let linePosition: CGFloat = 0.38

        GeometryReader { _ in
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [
                            .clear,
                            frameColor.opacity(frameOpacity),
                            frameColor.opacity(frameOpacity * 0.8),
                            .clear
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(
                    width: isHorizontalEdge ? size.width * 0.7 : 2.5,
                    height: isHorizontalEdge ? 2.5 : size.height * 0.7
                )
                .blur(radius: 2)
                .position(
                    x: isHorizontalEdge
                        ? size.width / 2
                        : (edge == .left ? size.width * (1 - linePosition) : size.width * linePosition),
                    y: isHorizontalEdge
                        ? (edge == .bottom ? size.height * linePosition : size.height * (1 - linePosition))
                        : size.height / 2
                )
        }
        .allowsHitTesting(false)
    }

    private var isHorizontalEdge: Bool {
        edge == .top || edge == .bottom
    }

    private func watermarkOffset(for size: CGSize) -> CGSize {
        switch edge {
        case .bottom:
            return CGSize(width: 0, height: size.height * 0.22)
        case .top:
            return CGSize(width: 0, height: -size.height * 0.22)
        case .left:
            return CGSize(width: -size.width * 0.22, height: 0)
        case .right:
            return CGSize(width: size.width * 0.22, height: 0)
        }
    }

    private func edgeVignette(in size: CGSize) -> some View {
        let start: UnitPoint = switch edge {
        case .bottom: .top
        case .top: .bottom
        case .left: .trailing
        case .right: .leading
        }
        let end: UnitPoint = switch edge {
        case .bottom: .bottom
        case .top: .top
        case .left: .leading
        case .right: .trailing
        }

        return LinearGradient(
            colors: [
                Color.black.opacity(0.26),
                .clear,
                Color.black.opacity(0.12)
            ],
            startPoint: start,
            endPoint: end
        )
        .frame(width: size.width, height: size.height)
    }

    private func portraitGlyphOffset(in size: CGSize) -> CGSize {
        switch edge {
        case .bottom:
            return CGSize(width: 0, height: -size.height * 0.2)
        case .top:
            return CGSize(width: 0, height: size.height * 0.2)
        case .left:
            return CGSize(width: size.width * 0.2, height: 0)
        case .right:
            return CGSize(width: -size.width * 0.2, height: 0)
        }
    }
}
