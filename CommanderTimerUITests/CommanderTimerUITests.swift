import XCTest

final class CommanderTimerUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["COMMANDER_TIMER_USE_STUB_SCRYFALL"] = "1"
        app.launchEnvironment["COMMANDER_TIMER_RESET_STATE"] = "1"
        app.launch()
    }

    func testNewGameAndPlayerEditingFlow() {
        XCTAssertTrue(app.buttons["start-game-button-1"].waitForExistence(timeout: 5))

        app.buttons["start-game-button-1"].tap()
        openCommandCenter()
        app.buttons["game-new-game-button"].tap()

        XCTAssertTrue(app.buttons["start-game-button-1"].waitForExistence(timeout: 5))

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
        XCTAssertTrue(lifeButton.label.contains("42"))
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
        XCTAssertTrue(app.otherElements["card-detail-sheet"].waitForExistence(timeout: 5))
        app.swipeDown()

        app.buttons["command-center-tab-modes"].tap()
        let planechaseButton = app.buttons["mode-primary-action-planechase"]
        XCTAssertTrue(planechaseButton.waitForExistence(timeout: 5))
        planechaseButton.tap()

        XCTAssertTrue(app.staticTexts["The Eternities Map"].waitForExistence(timeout: 5))
    }

    private func openCommandCenter() {
        if !app.otherElements["command-center-sheet"].exists {
            app.buttons["command-center-button"].tap()
        }
        XCTAssertTrue(app.otherElements["command-center-sheet"].waitForExistence(timeout: 5))
    }

    private func replaceText(in element: XCUIElement, with text: String) {
        element.tap()
        if let current = element.value as? String {
            element.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        }
        element.typeText(text)
    }
}
