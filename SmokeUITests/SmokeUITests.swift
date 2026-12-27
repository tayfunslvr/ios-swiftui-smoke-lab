import XCTest

final class SmokeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testLaunchAndIncrement() {
        let app = XCUIApplication()
        app.launch()
        let counter = app.staticTexts["counter"]
        XCTAssertTrue(counter.waitForExistence(timeout: 15))
        XCTAssertEqual(counter.label, "Count: 0")
        app.buttons["increment"].tap()
        XCTAssertEqual(counter.label, "Count: 1")
    }

    func testReset() {
        let app = XCUIApplication()
        app.launch()
        let counter = app.staticTexts["counter"]
        XCTAssertTrue(counter.waitForExistence(timeout: 15))
        app.buttons["increment"].tap()
        app.buttons["increment"].tap()
        XCTAssertEqual(counter.label, "Count: 2")
        app.buttons["reset"].tap()
        XCTAssertEqual(counter.label, "Count: 0")
    }
}
