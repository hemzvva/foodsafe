import XCTest

/// T-00: the app launches. The flows of `SURFACE-SPECS.md` arrive with T-20.
final class LaunchUITests: XCTestCase {
    func testLaunchShowsTheScaffoldText() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["FoodSafe"].waitForExistence(timeout: 30))
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "Launch"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
