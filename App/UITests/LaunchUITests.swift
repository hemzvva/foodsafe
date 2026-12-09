import XCTest

/// T-00: the app launches. The flows of `SURFACE-SPECS.md` arrive with T-20.
final class LaunchUITests: XCTestCase {
    @MainActor
    func testLaunchShowsTheScaffoldText() {
        let app = XCUIApplication()
        app.launch()
        let exists = app.staticTexts["FoodSafe"].waitForExistence(timeout: 30)
        XCTAssertTrue(exists)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "Launch"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
