import Foundation

// MARK: - Persistence Internals

@MainActor
extension GameStore {
    func mutateChessClock(_ mutate: (inout ChessClockState) -> Void) {
        mutate(&state.chessClock)
    }

    func appendPersistenceRecoveryMessage(_ message: String) {
        guard !message.isEmpty else { return }
        guard persistenceRecoveryMessages.contains(message) == false else { return }
        persistenceRecoveryMessages.append(message)
    }
}
