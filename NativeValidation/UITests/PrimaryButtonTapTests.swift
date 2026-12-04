import XCTest

final class PrimaryButtonTapTests: XCTestCase {
    @MainActor func testCenterEdgesFooterAndSheetTaps() async {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--button-tap-probe"]
        app.launch()
        defer { app.terminate() }
        let body = app.buttons["正文按钮"]
        XCTAssertTrue(body.waitForExistence(timeout: 10))
        XCTAssertTrue(body.isHittable)
        body.tap()
        XCTAssertEqual(app.staticTexts["tap-count"].label, "点击次数：1")
        body.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5)).tap()
        XCTAssertEqual(app.staticTexts["tap-count"].label, "点击次数：2")
        body.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        XCTAssertEqual(app.staticTexts["tap-count"].label, "点击次数：3")
        XCTAssertFalse(app.buttons["不可用按钮"].isEnabled)
        let footer = app.buttons["底部按钮"]
        XCTAssertTrue(footer.isHittable)
        footer.tap()
        XCTAssertEqual(app.staticTexts["tap-count"].label, "点击次数：4")
        app.buttons["打开弹窗"].tap()
        let modal = app.buttons["弹窗按钮"]
        XCTAssertTrue(modal.waitForExistence(timeout: 5))
        modal.tap()
        XCTAssertEqual(app.staticTexts["sheet-count"].label, "弹窗点击次数：1")
        modal.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5)).tap()
        XCTAssertEqual(app.staticTexts["sheet-count"].label, "弹窗点击次数：2")
        app.buttons["关闭弹窗"].tap()
        XCTAssertTrue(footer.waitForExistence(timeout: 5))
        footer.tap()
        XCTAssertEqual(app.staticTexts["tap-count"].label, "点击次数：5")
    }
}
