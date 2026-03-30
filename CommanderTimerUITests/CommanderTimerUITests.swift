import XCTest

final class CommanderTimerUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        let runID = UUID().uuidString
        let persistenceDirectory = (NSTemporaryDirectory() as NSString)
            .appendingPathComponent("CommanderTimerUITests-\(runID)")
        app.launchEnvironment["COMMANDER_TIMER_USE_STUB_SCRYFALL"] = "1"
        app.launchEnvironment["COMMANDER_TIMER_RESET_STATE"] = "1"
        app.launchEnvironment["COMMANDER_TIMER_SKIP_ONBOARDING"] = "1"
        app.launchEnvironment["COMMANDER_TIMER_PERSISTENCE_DIR"] = persistenceDirectory
        app.launchEnvironment["COMMANDER_TIMER_USERDEFAULTS_SUITE"] = "CommanderTimerUITests.\(runID)"
        app.launch()
    }

    func testNewGameAndPlayerEditingFlow() {
        let startButton = battlefieldStartButton()
        XCTAssertTrue(startButton.waitForExistence(timeout: 5))

        startButton.tap()
        openCommandCenter()
        app.buttons["game-new-game-button"].tap()

        XCTAssertTrue(battlefieldStartButton().waitForExistence(timeout: 5))

        openCommandCenter()
        let playerRow = app.buttons["player-row-1"]
        XCTAssertTrue(playerRow.waitForExistence(timeout: 5))
        playerRow.tap()

        let nameField = app.textFields["player-name-field"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        replaceText(in: nameField, with: "Alela")
        app.buttons["player-detail-save"].tap()

        XCTAssertTrue(playerRow.waitForExistence(timeout: 5))
        XCTAssertTrue(playerRow.label.contains("Alela"))
    }

    func testManualLifeEntryFlow() {
        let lifeButton = app.buttons["life-total-button-1"]
        XCTAssertTrue(lifeButton.waitForExistence(timeout: 5))

        lifeButton.tap()
        XCTAssertTrue(app.otherElements["manual-life-sheet"].waitForExistence(timeout: 5))

        for _ in 0..<4 {
            app.buttons["manual-life-key-delete"].tap()
        }
        app.buttons["manual-life-key-4"].tap()
        app.buttons["manual-life-key-2"].tap()
        app.buttons["manual-life-key-set"].tap()

        XCTAssertTrue(lifeButton.waitForExistence(timeout: 5))
        XCTAssertEqual(lifeButton.value as? String, "42")
    }

    func testCardSearchAndModesFlow() {
        openCommandCenter()

        app.buttons["command-center-tab-cards"].tap()
        let searchField = app.textFields["card-search-field"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 5))
        searchField.tap()
        searchField.typeText("sol ring\n")

        let result = app.buttons["card-result-stub-sol-ring"]
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        result.tap()
        let detailSheet = app.otherElements["card-detail-sheet"]
        XCTAssertTrue(detailSheet.waitForExistence(timeout: 5))
        detailSheet.swipeDown()

        app.buttons["command-center-tab-modes"].tap()
        let planechaseButton = app.buttons["mode-primary-action-planechase"]
        XCTAssertTrue(planechaseButton.waitForExistence(timeout: 5))
        planechaseButton.tap()

        XCTAssertTrue(app.staticTexts["The Eternities Map"].waitForExistence(timeout: 5))
    }

    func testClockControlsFlow() {
        let startButton = battlefieldStartButton()
        XCTAssertTrue(startButton.waitForExistence(timeout: 5))
        startButton.tap()

        openCommandCenter()

        let clockButton = app.buttons["game-clock-toggle"]
        XCTAssertTrue(clockButton.waitForExistence(timeout: 5))
        XCTAssertTrue(clockButton.label.contains("Pause"))

        clockButton.tap()
        XCTAssertTrue(clockButton.label.contains("Resume"))

        clockButton.tap()
        XCTAssertTrue(clockButton.label.contains("Pause"))
    }

    func testTokenManagementFlow() {
        openCommandCenter()

        let monarchButton = app.buttons["token-monarch-player-2"]
        XCTAssertTrue(monarchButton.waitForExistence(timeout: 5))
        monarchButton.tap()
        XCTAssertEqual(app.staticTexts["token-monarch-current"].label, "Player 2")

        let initiativeButton = app.buttons["token-initiative-player-3"]
        XCTAssertTrue(initiativeButton.waitForExistence(timeout: 5))
        initiativeButton.tap()
        XCTAssertEqual(app.staticTexts["token-initiative-current"].label, "Player 3")

        let dayNightToggle = app.buttons["token-day-night-toggle"]
        XCTAssertTrue(dayNightToggle.waitForExistence(timeout: 5))
        dayNightToggle.tap()

        let dayNightState = app.staticTexts["token-day-night-state"]
        XCTAssertTrue(dayNightState.waitForExistence(timeout: 5))
        XCTAssertEqual(dayNightState.label, "Day")

        dayNightToggle.tap()
        XCTAssertEqual(dayNightState.label, "Night")

        let clearButton = app.buttons["token-day-night-clear"]
        XCTAssertTrue(clearButton.waitForExistence(timeout: 5))
        clearButton.tap()
        XCTAssertFalse(dayNightState.exists)
    }

    private func openCommandCenter() {
        let closeButton = app.buttons["command-center-close"]
        if !closeButton.exists {
            let commandCenterButton = app.otherElements["command-center-button"]
            XCTAssertTrue(commandCenterButton.waitForExistence(timeout: 5))
            commandCenterButton.tap()
        }
        XCTAssertTrue(closeButton.waitForExistence(timeout: 5))
    }

    private func battlefieldStartButton() -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "start-game-button-")).firstMatch
    }

    private func replaceText(in element: XCUIElement, with text: String) {
        element.tap()
        if let current = element.value as? String {
            element.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        }
        element.typeText(text)
    }
}
