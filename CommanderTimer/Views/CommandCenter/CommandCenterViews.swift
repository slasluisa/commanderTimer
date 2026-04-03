import SwiftUI

// MARK: - CommandCenterTab

enum CommandCenterTab: Hashable {
    case game
    case log
    case tools
    case cards
    case modes
    case history
    case settings

    var label: String {
        switch self {
        case .game: return "Game"
        case .log: return "Log"
        case .tools: return "Tools"
        case .cards: return "Cards"
        case .modes: return "Modes"
        case .history: return "History"
        case .settings: return "Settings"
        }
    }

    var icon: String {
        switch self {
        case .game: return "person.3.sequence.fill"
        case .log: return "scroll.fill"
        case .tools: return "dice.fill"
        case .cards: return "magnifyingglass"
        case .modes: return "sparkles.rectangle.stack"
        case .history: return "clock.arrow.circlepath"
        case .settings: return "slider.horizontal.3"
        }
    }

    var automationID: String {
        switch self {
        case .game: return "game"
        case .log: return "log"
        case .tools: return "tools"
        case .cards: return "cards"
        case .modes: return "modes"
        case .history: return "history"
        case .settings: return "settings"
        }
    }

    static let allTabs: [CommandCenterTab] = [.game, .log, .tools, .cards, .modes, .history, .settings]
}

// MARK: - CommandCenterSheet

struct CommandCenterSheet: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Binding var selection: CommandCenterTab
    let onEditPlayer: (PlayerState) -> Void
    @State private var shellVisible = false
    @State private var contentVisible = false

    private var centersContent: Bool {
        horizontalSizeClass == .regular
    }

    private var reduceMotion: Bool {
        accessibilityReduceMotion || store.state.settings.prefersReducedAnimations
    }

    var body: some View {
        ZStack {
            CommandCenterBackdrop()
                .ignoresSafeArea()
                .opacity(shellVisible ? 1 : 0.72)
                .scaleEffect(shellVisible ? 1 : 1.02)

            VStack(spacing: 0) {
                CommandCenterHeader(selection: selection) {
                    dismiss()
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 16)
                .opacity(shellVisible ? 1 : 0)
                .offset(y: shellVisible ? 0 : -18)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(CommandCenterTab.allTabs, id: \.self) { tab in
                            Button {
                                selection = tab
                            } label: {
                                CommandCenterTabLabel(
                                    tab: tab,
                                    isSelected: selection == tab,
                                    isWide: centersContent
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("command-center-tab-\(tab.automationID)")
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }
                .background(CommandCenterRail())
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
                .opacity(shellVisible ? 1 : 0)
                .offset(y: shellVisible ? 0 : -10)

                ZStack {
                    Group {
                        switch selection {
                        case .game:
                            GameCenterView(onEditPlayer: onEditPlayer)
                        case .log:
                            GameLogView()
                        case .tools:
                            ToolsView()
                        case .cards:
                            CardSearchView()
                        case .modes:
                            ModesView()
                        case .history:
                            GameHistoryView()
                        case .settings:
                            SettingsView()
                        }
                    }
                    .id(selection)
                    .transition(
                        reduceMotion
                            ? .opacity
                            : .opacity.combined(with: .offset(y: 18)).combined(with: .scale(scale: 0.985))
                    )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .opacity(contentVisible ? 1 : 0)
                .offset(y: contentVisible ? 0 : 18)
            }
            .frame(maxWidth: centersContent ? 1180 : .infinity, maxHeight: .infinity, alignment: .top)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .animation(reduceMotion ? .easeOut(duration: 0.14) : .easeOut(duration: 0.4), value: shellVisible)
        .animation(reduceMotion ? .easeOut(duration: 0.14) : .easeOut(duration: 0.32), value: contentVisible)
        .animation(reduceMotion ? .easeOut(duration: 0.14) : .easeOut(duration: 0.28), value: selection)
        .onAppear {
            shellVisible = false
            contentVisible = false
            withAnimation(reduceMotion ? .easeOut(duration: 0.14) : .easeOut(duration: 0.34)) {
                shellVisible = true
            }
            withAnimation(reduceMotion ? .easeOut(duration: 0.14) : .easeOut(duration: 0.38).delay(0.06)) {
                contentVisible = true
            }
        }
        .accessibilityIdentifier("command-center-sheet")
    }
}

private struct CommandCenterBackdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Arcane.void,
                    Arcane.obsidian,
                    Color(hex: "#130F1E")
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            RadialGradient(
                colors: [
                    Arcane.violet.opacity(0.12),
                    Arcane.relicGold.opacity(0.05),
                    .clear
                ],
                center: UnitPoint(x: 0.5, y: 0.1),
                startRadius: 8,
                endRadius: 420
            )

            VStack {
                LinearGradient(
                    colors: [
                        Arcane.relicGold.opacity(0.08),
                        Arcane.violet.opacity(0.05),
                        .clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 220)
                Spacer()
            }
        }
    }
}

private struct CommandCenterHeader: View {
    let selection: CommandCenterTab
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(Arcane.relicGold.opacity(0.34), lineWidth: 1.2)
                        .frame(width: 42, height: 42)

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Arcane.dusk.opacity(0.96),
                                    Arcane.obsidian.opacity(0.98)
                                ],
                                center: .center,
                                startRadius: 4,
                                endRadius: 24
                            )
                        )
                        .frame(width: 28, height: 28)

                    Image(systemName: selection.icon)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Arcane.relicGold.opacity(0.95))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(UXCopy.commandCenterTitle.uppercased())
                        .font(.chrome(20, weight: .black))
                        .tracking(3)
                        .foregroundStyle(Arcane.cream)

                    Text(selection.label.uppercased())
                        .font(.chrome(10, weight: .black))
                        .tracking(2)
                        .foregroundStyle(Arcane.relicGold.opacity(0.82))
                }
            }

            Spacer()

            Button(action: onClose) {
                HStack(spacing: 8) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .black))
                    Text(UXCopy.close.uppercased())
                        .font(.chrome(11, weight: .black))
                        .tracking(1.4)
                }
                .foregroundStyle(Arcane.cream.opacity(0.92))
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Arcane.obsidian.opacity(0.9))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Arcane.relicGold.opacity(0.18), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("command-center-close")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Arcane.obsidian.opacity(0.96),
                            Arcane.void.opacity(0.92)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            Arcane.relicGold.opacity(0.18),
                            Arcane.violet.opacity(0.12),
                            Color.white.opacity(0.04)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }
}

private struct CommandCenterRail: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Arcane.obsidian.opacity(0.95),
                        Arcane.void.opacity(0.92)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Arcane.relicGold.opacity(0.12), lineWidth: 1)
            )
    }
}

private struct CommandCenterTabLabel: View {
    let tab: CommandCenterTab
    let isSelected: Bool
    let isWide: Bool

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill((isSelected ? Arcane.relicGold : Arcane.violet).opacity(isSelected ? 0.16 : 0.06))
                    .frame(width: 28, height: 28)

                Image(systemName: tab.icon)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(isSelected ? Arcane.relicGold : Arcane.faded)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(tab.label.uppercased())
                    .font(.chrome(11, weight: .black))
                    .tracking(1.2)
                    .foregroundStyle(isSelected ? Arcane.cream : Arcane.faded)

                Text(isSelected ? "ACTIVE" : "OPEN")
                    .font(.chrome(8, weight: .black))
                    .tracking(1.4)
                    .foregroundStyle(isSelected ? Arcane.relicGold.opacity(0.8) : Arcane.faded.opacity(0.6))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(width: isWide ? 142 : 116)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Arcane.dusk.opacity(isSelected ? 0.9 : 0.5),
                            Arcane.obsidian.opacity(isSelected ? 0.94 : 0.82)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(
                    isSelected ? Arcane.relicGold.opacity(0.28) : Color.white.opacity(0.06),
                    lineWidth: 1
                )
        )
        .shadow(color: isSelected ? Arcane.relicGold.opacity(0.12) : .clear, radius: 10)
    }
}
