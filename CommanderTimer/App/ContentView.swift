import SwiftUI

struct ContentView: View {
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @State private var showBootVeil = true
    @State private var bootVeilEnergized = false
    @State private var didStartBootSequence = false

    var body: some View {
        ZStack {
            BattlefieldScreen()
                .scaleEffect(showBootVeil ? 1.015 : 1)
                .blur(radius: showBootVeil ? 8 : 0)
                .opacity(showBootVeil ? 0.82 : 1)
                .allowsHitTesting(!showBootVeil)

            if showBootVeil {
                BootVeilView(energized: bootVeilEnergized)
                    .transition(.opacity)
            }
        }
        .task {
            guard !didStartBootSequence else { return }
            didStartBootSequence = true

            if accessibilityReduceMotion {
                try? await Task.sleep(for: .milliseconds(650))
                showBootVeil = false
                return
            }

            withAnimation(.easeOut(duration: 0.32)) {
                bootVeilEnergized = true
            }

            try? await Task.sleep(for: .milliseconds(950))

            withAnimation(.easeInOut(duration: 0.45)) {
                showBootVeil = false
            }
        }
    }
}

private struct BootVeilView: View {
    let energized: Bool

    var body: some View {
        ZStack {
            Arcane.voidToObsidian
                .ignoresSafeArea()

            RadialGradient(
                colors: [
                    Arcane.violet.opacity(energized ? 0.22 : 0.08),
                    Arcane.relicGold.opacity(energized ? 0.08 : 0.02),
                    .clear
                ],
                center: .center,
                startRadius: 8,
                endRadius: energized ? 320 : 210
            )
            .ignoresSafeArea()
            .blur(radius: energized ? 18 : 10)

            VStack(spacing: 24) {
                ZStack {
                    Circle()
                        .stroke(Arcane.violet.opacity(energized ? 0.34 : 0.12), lineWidth: 1)
                        .frame(width: 132, height: 132)
                        .blur(radius: energized ? 0.4 : 0)

                    Circle()
                        .stroke(Arcane.relicGold.opacity(energized ? 0.72 : 0.28), lineWidth: 2)
                        .frame(width: energized ? 84 : 72, height: energized ? 84 : 72)
                        .shadow(color: Arcane.relicGold.opacity(energized ? 0.35 : 0.08), radius: energized ? 16 : 4)

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Arcane.dusk.opacity(0.94),
                                    Arcane.obsidian.opacity(0.98)
                                ],
                                center: .center,
                                startRadius: 4,
                                endRadius: 48
                            )
                        )
                        .frame(width: 58, height: 58)
                        .overlay(
                            Image(systemName: "sparkles")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(Arcane.relicGold.opacity(0.95))
                        )

                    ForEach(0..<4, id: \.self) { index in
                        Capsule()
                            .fill(Arcane.relicGold.opacity(energized ? 0.55 : 0.18))
                            .frame(width: energized ? 32 : 22, height: 2.5)
                            .offset(y: energized ? -46 : -40)
                            .rotationEffect(.degrees(Double(index) * 90))
                    }
                }
                .scaleEffect(energized ? 1 : 0.92)

                VStack(spacing: 8) {
                    Text("COMMANDER TIMER")
                        .font(.chrome(24, weight: .black))
                        .tracking(4)
                        .foregroundStyle(Arcane.cream)

                    Text("Preparing battlefield")
                        .font(.palatino(15, italic: true))
                        .foregroundStyle(Arcane.lavender.opacity(0.78))
                }

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                Arcane.violet.opacity(0.14),
                                Arcane.relicGold.opacity(0.5),
                                Arcane.violet.opacity(0.14)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: energized ? 156 : 84, height: 4)
                    .blur(radius: energized ? 0.5 : 1.2)
            }
            .padding(.horizontal, 28)
            .opacity(energized ? 1 : 0.78)
        }
    }
}
