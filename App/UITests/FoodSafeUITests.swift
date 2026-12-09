import XCTest

/// The smoke test of card T-00: the app launches and shows its one line of text.
final class FoodSafeUITests: XCTestCase {
    @MainActor
    func testScaffoldAppears() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["FoodSafe"].waitForExistence(timeout: 10))
    }
}
