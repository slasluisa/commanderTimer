import SwiftUI

struct NewGameSheet: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var playerCount: Int = 4
    @State private var ghostSeatIndex: Int = 0
    @State private var selectedDetent: PresentationDetent = .medium
    @State private var seatPickerVisible = false
    @State private var didLoadInitialSelection = false

    private var detents: Set<PresentationDetent> {
        playerCount == 3 ? [.medium, .large] : [.medium]
    }

    private var expandAnimation: Animation {
        .spring(response: 0.45, dampingFraction: 0.85)
    }

    private var playerCountOptions: [Int] {
        Array(AppSettings.supportedPlayerCounts)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Arcane.voidToObsidian.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        SectionCard(title: "Players", subtitle: "How many players this game?") {
                            LazyVGrid(
                                columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3),
                                spacing: 12
                            ) {
                                ForEach(playerCountOptions, id: \.self) { count in
                                    Button {
                                        selectPlayerCount(count, animated: true)
                                    } label: {
                                        Text("\(count)")
                                            .font(.georgia(24, bold: true))
                                            .foregroundStyle(playerCount == count ? Arcane.cream : Arcane.faded)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 56)
                                            .background(
                                                playerCount == count ? Arcane.violet.opacity(0.3) : Arcane.dusk,
                                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .stroke(
                                                        playerCount == count
                                                            ? Arcane.violet.opacity(0.6)
                                                            : Color.white.opacity(0.06),
                                                        lineWidth: playerCount == count ? 2 : 1
                                                    )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        if playerCount == 3 {
                            SectionCard(title: "Empty Seat", subtitle: "Tap where no one is sitting") {
                                GhostSeatPicker(selectedIndex: $ghostSeatIndex)
                            }
                            .opacity(seatPickerVisible ? 1 : 0)
                            .offset(y: seatPickerVisible ? 0 : 12)
                            .transition(.opacity)
                        }

                        Button {
                            let ghost = playerCount == 3 ? ghostSeatIndex : nil
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                store.resetGame(playerCount: playerCount, ghostSeatIndex: ghost)
                            }
                        } label: {
                            Text("Start Game")
                                .font(.georgia(18, bold: true))
                                .foregroundStyle(Arcane.cream)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(Arcane.violet, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("new-game-start-button")
                    }
                    .padding(16)
                }
            }
            .navigationTitle("New Game")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Arcane.lavender)
                }
            }
        }
        .presentationDetents(detents, selection: $selectedDetent)
        .onAppear {
            guard didLoadInitialSelection == false else { return }
            didLoadInitialSelection = true
            ghostSeatIndex = min(3, max(0, store.state.ghostSeatIndex ?? 0))
            selectPlayerCount(store.state.players.count, animated: false)
        }
    }

    private func selectPlayerCount(_ count: Int, animated: Bool) {
        let clampedCount = AppSettings.clampedPlayerCount(count)
        let updateSelection = {
            playerCount = clampedCount
            selectedDetent = clampedCount == 3 ? .large : .medium
        }

        if animated {
            withAnimation(expandAnimation) {
                updateSelection()
            }
        } else {
            updateSelection()
        }

        let showSeatPicker = clampedCount == 3
        if animated {
            withAnimation(showSeatPicker ? expandAnimation.delay(0.15) : .easeOut(duration: 0.2)) {
                seatPickerVisible = showSeatPicker
            }
        } else {
            seatPickerVisible = showSeatPicker
        }
    }
}

// MARK: - GhostSeatPicker

struct GhostSeatPicker: View {
    @Binding var selectedIndex: Int

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                seatButton(index: 0, label: "Top Left", edge: .top)
                seatButton(index: 1, label: "Top Right", edge: .top)
            }
            HStack(spacing: 6) {
                seatButton(index: 3, label: "Bottom Left", edge: .bottom)
                seatButton(index: 2, label: "Bottom Right", edge: .bottom)
            }
        }
    }

    @ViewBuilder
    private func seatButton(index: Int, label: String, edge: TableEdge) -> some View {
        let isSelected = selectedIndex == index
        Button {
            selectedIndex = index
        } label: {
            VStack(spacing: 4) {
                if isSelected {
                    Image(systemName: "xmark")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Arcane.faded)
                    Text("Empty")
                        .font(.georgia(12))
                        .foregroundStyle(Arcane.faded)
                } else {
                    Image(systemName: "person.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Arcane.cream)
                    Text("Player")
                        .font(.georgia(12))
                        .foregroundStyle(Arcane.cream.opacity(0.7))
                }
            }
            .rotationEffect(.degrees(edge.rotation))
            .frame(maxWidth: .infinity)
            .frame(height: 80)
            .background(
                isSelected ? Color.black : Arcane.dusk,
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(
                        isSelected ? Color.white.opacity(0.15) : Arcane.violet.opacity(0.3),
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isSelected ? "Empty seat, \(label)" : "Player seat, \(label)")
    }
}
