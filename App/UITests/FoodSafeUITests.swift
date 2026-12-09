import XCTest

final class FoodSafeUITests: XCTestCase {
    @MainActor
    func testAppShowsItsName() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["FoodSafe"].exists)
    }
}
