// SpeedCommanderTests/BattlefieldEnvironmentTests.swift
import XCTest
@testable import SpeedCommander

final class BattlefieldEnvironmentTests: XCTestCase {

    // MARK: - Tension computation

    func testTension_allPlayersHealthy_isLow() {
        let tension = BattlefieldTension.compute(
            lives: [40, 40, 40, 40],
            turnNumber: 1,
            aliveCount: 4,
            totalCount: 4
        )
        XCTAssertLessThanOrEqual(tension, 0.2)
    }

    func testTension_onePlayerBelow20_isMid() {
        let tension = BattlefieldTension.compute(
            lives: [40, 40, 40, 15],
            turnNumber: 5,
            aliveCount: 4,
            totalCount: 4
        )
        XCTAssertGreaterThan(tension, 0.2)
        XCTAssertLessThanOrEqual(tension, 0.6)
    }

    func testTension_onePlayerBelow10_isHigh() {
        let tension = BattlefieldTension.compute(
            lives: [40, 30, 25, 7],
            turnNumber: 10,
            aliveCount: 4,
            totalCount: 4
        )
        XCTAssertGreaterThan(tension, 0.5)
    }

    func testTension_twoPlayersRemaining_isVeryHigh() {
        let tension = BattlefieldTension.compute(
            lives: [12, 14],
            turnNumber: 15,
            aliveCount: 2,
            totalCount: 4
        )
        XCTAssertGreaterThanOrEqual(tension, 0.8)
    }

    func testTension_finalShowdown_isMax() {
        let tension = BattlefieldTension.compute(
            lives: [8, 5],
            turnNumber: 20,
            aliveCount: 2,
            totalCount: 4
        )
        XCTAssertGreaterThanOrEqual(tension, 0.9)
    }

    func testTension_clampedToUnitRange() {
        let tension = BattlefieldTension.compute(
            lives: [1, 1],
            turnNumber: 100,
            aliveCount: 2,
            totalCount: 4
        )
        XCTAssertLessThanOrEqual(tension, 1.0)
        XCTAssertGreaterThanOrEqual(tension, 0.0)
    }

    // MARK: - Life gravity

    func testGravity_highestLifeIsPositive() {
        let gravity = LifeGravity.compute(playerLife: 40, allLives: [40, 30, 20, 10])
        XCTAssertGreaterThan(gravity, 0)
    }

    func testGravity_lowestLifeIsNegative() {
        let gravity = LifeGravity.compute(playerLife: 10, allLives: [40, 30, 20, 10])
        XCTAssertLessThan(gravity, 0)
    }

    func testGravity_allEqualIsZero() {
        let gravity = LifeGravity.compute(playerLife: 40, allLives: [40, 40, 40, 40])
        XCTAssertEqual(gravity, 0, accuracy: 0.01)
    }

    func testGravity_clampedToRange() {
        let gravity = LifeGravity.compute(playerLife: 100, allLives: [100, 1, 1, 1])
        XCTAssertLessThanOrEqual(gravity, 1.0)
        XCTAssertGreaterThanOrEqual(gravity, -1.0)
    }

    // MARK: - Damage ripple

    func testRipple_adjacentTileGetsStrongerEffect() {
        let adjacent = DamageRipple.attenuate(damage: 10, distance: 1)
        let diagonal = DamageRipple.attenuate(damage: 10, distance: 2)
        XCTAssertGreaterThan(adjacent, diagonal)
    }

    func testRipple_belowThresholdReturnsZero() {
        let ripple = DamageRipple.attenuate(damage: 3, distance: 1)
        XCTAssertEqual(ripple, 0.0)
    }

    func testRipple_scalesWithDamage() {
        let small = DamageRipple.attenuate(damage: 5, distance: 1)
        let large = DamageRipple.attenuate(damage: 15, distance: 1)
        XCTAssertGreaterThan(large, small)
    }
}
