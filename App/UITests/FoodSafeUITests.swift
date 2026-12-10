import XCTest

final class FoodSafeUITests: XCTestCase {
    @MainActor
    func testAppLaunches() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 60), "the app did not reach the foreground")
        XCTAssertTrue(app.staticTexts["FoodSafe"].exists, "the window shows the app's name")
    }
}
