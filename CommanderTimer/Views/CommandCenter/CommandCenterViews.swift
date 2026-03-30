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
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Binding var selection: CommandCenterTab
    let onEditPlayer: (PlayerState) -> Void

    private var centersContent: Bool {
        horizontalSizeClass == .regular
    }

    var body: some View {
        ZStack {
            Arcane.voidToObsidian.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Text(UXCopy.commandCenterTitle.uppercased())
                        .font(.georgia(18))
                        .foregroundStyle(Arcane.cream)

                    Spacer()

                    Button(UXCopy.close.uppercased()) {
                        dismiss()
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Arcane.relicGold)
                    .accessibilityIdentifier("command-center-close")
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 14)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 0) {
                        ForEach(CommandCenterTab.allTabs, id: \.self) { tab in
                            Button {
                                selection = tab
                            } label: {
                                VStack(spacing: 6) {
                                    Image(systemName: tab.icon)
                                        .font(.system(size: 16))
                                    Text(tab.label)
                                        .font(.system(size: 10, weight: .medium))
                                }
                                .foregroundStyle(selection == tab ? Arcane.lavender : Arcane.faded)
                                .frame(width: centersContent ? 110 : 84)
                                .padding(.vertical, 10)
                                .overlay(alignment: .bottom) {
                                    if selection == tab {
                                        Rectangle()
                                            .fill(Arcane.violet)
                                            .frame(height: 2)
                                            .padding(.horizontal, 12)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("command-center-tab-\(tab.automationID)")
                        }
                    }
                    .padding(.horizontal, 10)
                }
                .background(Arcane.obsidian)
                .overlay(alignment: .bottom) {
                    Divider()
                        .background(Color.white.opacity(0.08))
                }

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
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: centersContent ? 1180 : .infinity, maxHeight: .infinity, alignment: .top)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .accessibilityIdentifier("command-center-sheet")
    }
}
