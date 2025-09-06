import XCTest

final class PantryPilotUITests: XCTestCase {
    func testLaunchAndNavigate() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Plan"].exists)
        app.tabBars.buttons["Recipes"].tap()
        app.tabBars.buttons["Inventory"].tap()
    }
}

