import XCTest

@MainActor
final class CommanderTimerUITests: XCTestCase {
    private var app: XCUIApplication!
    private var persistenceDirectory: String!
    private var userDefaultsSuite: String!
    private static let tokenGameSection = "tokens"

    override func setUpWithError() throws {
        continueAfterFailure = false
        let runID = UUID().uuidString
        persistenceDirectory = (NSTemporaryDirectory() as NSString)
            .appendingPathComponent("CommanderTimerUITests-\(runID)")
        userDefaultsSuite = "CommanderTimerUITests.\(runID)"
    }

    override func tearDownWithError() throws {
        app?.terminate()
        app = nil
    }

    @discardableResult
    private func launchApp(
        resetState: Bool = true,
        useStubScryfall: Bool = true,
        stubMode: String? = nil,
        stubDelayMilliseconds: Int? = nil,
        preferredContentSizeCategory: String? = nil,
        openCommandCenterOnLaunch: Bool = false,
        commandCenterTab: String? = nil,
        commandCenterGameSection: String? = nil,
        startGameOnLaunch: Bool = false
    ) -> XCUIApplication {
        app?.terminate()
        let application = XCUIApplication()
        if useStubScryfall {
            application.launchEnvironment["COMMANDER_TIMER_USE_STUB_SCRYFALL"] = "1"
        }
        if resetState {
            application.launchEnvironment["COMMANDER_TIMER_RESET_STATE"] = "1"
        }
        if let stubMode {
            application.launchEnvironment["COMMANDER_TIMER_STUB_SCRYFALL_MODE"] = stubMode
        }
        if let stubDelayMilliseconds {
            application.launchEnvironment["COMMANDER_TIMER_STUB_SCRYFALL_DELAY_MS"] = "\(stubDelayMilliseconds)"
        }
        if openCommandCenterOnLaunch {
            application.launchEnvironment["COMMANDER_TIMER_UI_TEST_OPEN_COMMAND_CENTER"] = "1"
        }
        if let commandCenterTab {
            application.launchEnvironment["COMMANDER_TIMER_UI_TEST_COMMAND_CENTER_TAB"] = commandCenterTab
        }
        if let commandCenterGameSection {
            application.launchEnvironment["COMMANDER_TIMER_UI_TEST_GAME_SECTION"] = commandCenterGameSection
        }
        if startGameOnLaunch {
            application.launchEnvironment["COMMANDER_TIMER_UI_TEST_START_GAME"] = "1"
        }
        application.launchEnvironment["COMMANDER_TIMER_SKIP_ONBOARDING"] = "1"
        application.launchEnvironment["COMMANDER_TIMER_PERSISTENCE_DIR"] = persistenceDirectory
        application.launchEnvironment["COMMANDER_TIMER_USERDEFAULTS_SUITE"] = userDefaultsSuite
        if let preferredContentSizeCategory {
            application.launchArguments += [
                "-UIPreferredContentSizeCategoryName",
                preferredContentSizeCategory,
            ]
        }
        application.launch()
        app = application
        return application
    }

    func testNewGameAndPlayerEditingFlow() {
        launchApp(openCommandCenterOnLaunch: true, commandCenterTab: "game")
        app.buttons["game-new-game-button"].tap()

        XCTAssertTrue(battlefieldStartButton().waitForExistence(timeout: 12))

        launchApp(resetState: false, openCommandCenterOnLaunch: true, commandCenterTab: "game")
        let playerRow = app.buttons["player-row-1"]
        XCTAssertTrue(playerRow.waitForExistence(timeout: 5))
        playerRow.tap()

        let nameField = app.textFields["player-name-field"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        replaceText(in: nameField, with: "Alela")
        app.buttons["player-detail-save"].tap()

        XCTAssertTrue(battlefieldStartButton().waitForExistence(timeout: 12))

        launchApp(resetState: false, openCommandCenterOnLaunch: true, commandCenterTab: "game")
        let updatedPlayerRow = app.buttons["player-row-1"]
        XCTAssertTrue(updatedPlayerRow.waitForExistence(timeout: 5))
        XCTAssertTrue(updatedPlayerRow.label.contains("Alela"))
    }

    func testManualLifeEntryFlow() {
        launchApp()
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

    func testCardSearchFlow() {
        launchApp(openCommandCenterOnLaunch: true, commandCenterTab: "cards")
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
    }

    func testModesFlow() {
        launchApp(openCommandCenterOnLaunch: true, commandCenterTab: "modes")
        let planechaseButton = app.buttons["mode-primary-action-planechase"]
        XCTAssertTrue(planechaseButton.waitForExistence(timeout: 5))
        planechaseButton.tap()
        if !app.staticTexts["The Eternities Map"].waitForExistence(timeout: 5) {
            planechaseButton.tap()
        }
        XCTAssertTrue(app.staticTexts["The Eternities Map"].waitForExistence(timeout: 5))
    }

    func testClockControlsFlow() {
        launchApp(openCommandCenterOnLaunch: true, commandCenterTab: "game", startGameOnLaunch: true)

        let clockButton = app.buttons["game-clock-toggle"]
        XCTAssertTrue(clockButton.waitForExistence(timeout: 5))
        XCTAssertTrue(clockButton.label.contains("Pause"))

        clockButton.tap()
        XCTAssertTrue(clockButton.label.contains("Resume"))

        clockButton.tap()
        XCTAssertTrue(clockButton.label.contains("Pause"))
    }

    func testLaunchToInteractiveBattlefieldStaysWithinBudget() {
        launchApp()
        XCTAssertTrue(battlefieldStartButton().waitForExistence(timeout: 5))
        let measuredLaunch = waitForLaunchMetric()
        XCTAssertLessThan(
            measuredLaunch,
            2.0,
            "Expected launch to the interactive battlefield to stay within the 2 second simulator budget."
        )
    }

    func testTokenManagementFlow() {
        launchApp(
            openCommandCenterOnLaunch: true,
            commandCenterTab: "game",
            commandCenterGameSection: Self.tokenGameSection
        )

        let gameTab = app.buttons["command-center-tab-game"]
        XCTAssertTrue(gameTab.waitForExistence(timeout: 5))
        gameTab.tap()

        let gameScrollView = app.otherElements["command-center-game-scroll"]
        _ = gameScrollView.waitForExistence(timeout: 2)
        let gameScrollTarget = gameScrollView.exists ? gameScrollView : nil

        let clockToggle = app.buttons["game-clock-toggle"]
        scrollToElementIfNeeded(clockToggle, in: gameScrollTarget, direction: .down)
        XCTAssertTrue(clockToggle.waitForExistence(timeout: 5))

        let monarchButton = app.buttons["token-monarch-player-2"]
        scrollToElementIfNeeded(monarchButton, in: gameScrollTarget)
        XCTAssertTrue(monarchButton.waitForExistence(timeout: 5))
        monarchButton.tap()
        XCTAssertEqual(app.staticTexts["token-monarch-current"].label, "Player 2")

        let initiativeButton = app.buttons["token-initiative-player-3"]
        scrollToElementIfNeeded(initiativeButton, in: gameScrollTarget)
        XCTAssertTrue(initiativeButton.waitForExistence(timeout: 5))
        initiativeButton.tap()
        XCTAssertEqual(app.staticTexts["token-initiative-current"].label, "Player 3")

        let dayNightToggle = app.buttons["token-day-night-toggle"]
        scrollToElementIfNeeded(dayNightToggle, in: gameScrollTarget)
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

    func testCardSearchEmptyAndNoResultsStates() {
        launchApp(openCommandCenterOnLaunch: true, commandCenterTab: "cards")

        XCTAssertTrue(app.staticTexts["Search Any Card"].waitForExistence(timeout: 5))

        let searchField = app.textFields["card-search-field"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 5))
        searchField.tap()
        searchField.typeText("zzzxxyy\n")
        XCTAssertTrue(app.staticTexts["No Cards Found"].waitForExistence(timeout: 5))
    }

    func testCardSearchErrorState() {
        launchApp(stubMode: "offline", openCommandCenterOnLaunch: true, commandCenterTab: "cards")
        let offlineField = app.textFields["card-search-field"]
        XCTAssertTrue(offlineField.waitForExistence(timeout: 5))
        offlineField.tap()
        offlineField.typeText("sol ring\n")
        XCTAssertTrue(app.staticTexts["Search Failed"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["You're offline. Reconnect and try again."].waitForExistence(timeout: 5))
    }

    func testCardSearchLoadingState() {
        launchApp(
            stubDelayMilliseconds: 4000,
            openCommandCenterOnLaunch: true,
            commandCenterTab: "cards"
        )
        let delayedField = app.textFields["card-search-field"]
        XCTAssertTrue(delayedField.waitForExistence(timeout: 5))
        delayedField.tap()
        delayedField.typeText("sol ring\n")
        XCTAssertTrue(app.staticTexts["Searching Scryfall"].waitForExistence(timeout: 5))
    }

    func testPlayerEditsPersistAcrossRelaunch() {
        launchApp(openCommandCenterOnLaunch: true, commandCenterTab: "game")

        let playerRow = app.buttons["player-row-1"]
        XCTAssertTrue(playerRow.waitForExistence(timeout: 5))
        playerRow.tap()

        let nameField = app.textFields["player-name-field"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        replaceText(in: nameField, with: "Alela")
        app.buttons["player-detail-save"].tap()

        launchApp(resetState: false, openCommandCenterOnLaunch: true, commandCenterTab: "game")

        let relaunchedPlayerRow = app.buttons["player-row-1"]
        XCTAssertTrue(relaunchedPlayerRow.waitForExistence(timeout: 5))
        XCTAssertTrue(relaunchedPlayerRow.label.contains("Alela"))
    }

    func testCommandCenterCanBeOpenedRepeatedlyFromBattlefield() {
        for _ in 0..<3 {
            launchApp(openCommandCenterOnLaunch: true, commandCenterTab: "game")
            XCTAssertTrue(app.buttons["command-center-tab-game"].waitForExistence(timeout: 5))
            app.swipeDown()
            XCTAssertTrue(battlefieldStartButton().waitForExistence(timeout: 5))
        }
    }

    func testSettingsTabDoesNotOfferNewGameAction() {
        launchApp(openCommandCenterOnLaunch: true, commandCenterTab: "settings")

        XCTAssertTrue(app.buttons["command-center-tab-settings"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Apply Defaults"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["New Game"].exists)
    }

    func testCommandCenterSurvivesOrientationAndDynamicTypeChanges() {
        launchApp(
            preferredContentSizeCategory: "UICTContentSizeCategoryAccessibilityXL",
            openCommandCenterOnLaunch: true,
            commandCenterTab: "game"
        )
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(app.buttons["command-center-tab-game"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["player-row-1"].waitForExistence(timeout: 5))

        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["command-center-tab-game"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["player-row-1"].waitForExistence(timeout: 5))
    }

    private func battlefieldStartButton() -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "start-game-button-")).firstMatch
    }

    private func scrollToElementIfNeeded(
        _ element: XCUIElement,
        in scrollView: XCUIElement? = nil,
        initialTimeout: TimeInterval = 2,
        maxSwipes: Int = 4,
        direction: SwipeDirection = .up
    ) {
        if element.waitForExistence(timeout: initialTimeout) {
            return
        }

        var remainingSwipes = maxSwipes
        while !element.exists && remainingSwipes > 0 {
            if let scrollView {
                switch direction {
                case .up:
                    scrollView.swipeUp()
                case .down:
                    scrollView.swipeDown()
                }
            } else {
                switch direction {
                case .up:
                    app.swipeUp()
                case .down:
                    app.swipeDown()
                }
            }
            remainingSwipes -= 1
            if element.waitForExistence(timeout: 1) {
                return
            }
        }
    }

    private enum SwipeDirection {
        case up
        case down
    }

    private func replaceText(in element: XCUIElement, with text: String) {
        element.tap()
        if let current = element.value as? String {
            element.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        }
        element.typeText(text)
    }

    private func waitForLaunchMetric(timeout: TimeInterval = 2) -> Double {
        let deadline = Date().addingTimeInterval(timeout)
        let metricPath = (persistenceDirectory as NSString)
            .appendingPathComponent("launch-interactive-battlefield-seconds.txt")
        let metricURL = URL(fileURLWithPath: metricPath)

        while Date() < deadline {
            if let data = try? Data(contentsOf: metricURL),
                let string = String(data: data, encoding: .utf8),
                let value = Double(string.trimmingCharacters(in: .whitespacesAndNewlines)),
                value > 0
            {
                return value
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        }

        XCTFail("Expected launch metric file to be recorded.")
        return 0
    }
}
