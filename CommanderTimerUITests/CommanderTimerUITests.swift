import XCTest

@MainActor
final class CommanderTimerUITests: XCTestCase {
    private var app: XCUIApplication!
    private var persistenceDirectory: String!
    private var userDefaultsSuite: String!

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
        preferredContentSizeCategory: String? = nil,
        openCommandCenterOnLaunch: Bool = false,
        commandCenterTab: String? = nil
    ) -> XCUIApplication {
        app?.terminate()
        let application = XCUIApplication()
        application.launchEnvironment["COMMANDER_TIMER_USE_STUB_SCRYFALL"] = "1"
        if resetState {
            application.launchEnvironment["COMMANDER_TIMER_RESET_STATE"] = "1"
        }
        if openCommandCenterOnLaunch {
            application.launchEnvironment["COMMANDER_TIMER_UI_TEST_OPEN_COMMAND_CENTER"] = "1"
        }
        if let commandCenterTab {
            application.launchEnvironment["COMMANDER_TIMER_UI_TEST_COMMAND_CENTER_TAB"] = commandCenterTab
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
        XCTAssertTrue(app.buttons["settings-save-button"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["New Game"].exists)
    }

    func testSettingsSaveButtonRequiresPendingChanges() {
        launchApp(openCommandCenterOnLaunch: true, commandCenterTab: "settings")

        let saveButton = app.buttons["settings-save-button"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5))
        XCTAssertFalse(saveButton.isEnabled)
        XCTAssertTrue(app.otherElements["settings-save-hint"].label.contains("Save before leaving this screen"))

        let soundToggle = app.switches["Sound effects"]
        XCTAssertTrue(soundToggle.waitForExistence(timeout: 5))
        soundToggle.tap()

        XCTAssertTrue(saveButton.isEnabled)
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
