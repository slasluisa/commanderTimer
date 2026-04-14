import XCTest
@testable import SpeedCommander

final class VisualPriorityTests: XCTestCase {

    // MARK: - Single state resolution

    func testEliminatedPlayerResolves_toCriticalTier() {
        let result = VisualPriority.resolve(
            isEliminated: true,
            isGameWinner: false,
            isClockCritical: false,
            isClockLow: false,
            activeMilestone: nil,
            isRouletteWinner: false,
            isActive: false,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .critical)
    }

    func testVictoryResolves_toCriticalTier() {
        let result = VisualPriority.resolve(
            isEliminated: false,
            isGameWinner: true,
            isClockCritical: false,
            isClockLow: false,
            activeMilestone: nil,
            isRouletteWinner: false,
            isActive: false,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .critical)
    }

    func testClockCriticalResolves_toUrgentTier() {
        let result = VisualPriority.resolve(
            isEliminated: false,
            isGameWinner: false,
            isClockCritical: true,
            isClockLow: false,
            activeMilestone: nil,
            isRouletteWinner: false,
            isActive: false,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .urgent)
    }

    func testClockLowResolves_toAlertTier() {
        let result = VisualPriority.resolve(
            isEliminated: false,
            isGameWinner: false,
            isClockCritical: false,
            isClockLow: true,
            activeMilestone: nil,
            isRouletteWinner: false,
            isActive: false,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .alert)
    }

    func testDangerMilestoneResolves_toAlertTier() {
        let result = VisualPriority.resolve(
            isEliminated: false,
            isGameWinner: false,
            isClockCritical: false,
            isClockLow: false,
            activeMilestone: .danger,
            isRouletteWinner: false,
            isActive: false,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .alert)
    }

    func testActivePlayerResolves_toActiveTier() {
        let result = VisualPriority.resolve(
            isEliminated: false,
            isGameWinner: false,
            isClockCritical: false,
            isClockLow: false,
            activeMilestone: nil,
            isRouletteWinner: false,
            isActive: true,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .active)
    }

    func testIdlePlayerResolves_toAmbientTier() {
        let result = VisualPriority.resolve(
            isEliminated: false,
            isGameWinner: false,
            isClockCritical: false,
            isClockLow: false,
            activeMilestone: nil,
            isRouletteWinner: false,
            isActive: false,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .ambient)
    }

    // MARK: - Highest tier wins

    func testClockCriticalAndActive_resolvesToUrgent() {
        let result = VisualPriority.resolve(
            isEliminated: false,
            isGameWinner: false,
            isClockCritical: true,
            isClockLow: false,
            activeMilestone: nil,
            isRouletteWinner: false,
            isActive: true,
            hasPriority: false,
            isRouletteHighlighted: false
        )
        XCTAssertEqual(result, .urgent)
    }

    func testEliminatedOverridesEverything() {
        let result = VisualPriority.resolve(
            isEliminated: true,
            isGameWinner: false,
            isClockCritical: true,
            isClockLow: true,
            activeMilestone: .danger,
            isRouletteWinner: true,
            isActive: true,
            hasPriority: true,
            isRouletteHighlighted: true
        )
        XCTAssertEqual(result, .critical)
    }

    // MARK: - Shader intensity mapping

    func testShaderIntensity_ambientIsLow() {
        XCTAssertEqual(VisualPriority.ambient.shaderIntensity, 0.15, accuracy: 0.01)
    }

    func testShaderIntensity_criticalIsMax() {
        XCTAssertEqual(VisualPriority.critical.shaderIntensity, 1.0, accuracy: 0.01)
    }

    func testShaderIntensity_increasesWithTier() {
        let tiers: [VisualPriority] = [.ambient, .active, .alert, .urgent, .critical]
        for i in 0..<tiers.count - 1 {
            XCTAssertLessThan(
                tiers[i].shaderIntensity,
                tiers[i + 1].shaderIntensity,
                "\(tiers[i]) should have lower intensity than \(tiers[i + 1])"
            )
        }
    }
}
