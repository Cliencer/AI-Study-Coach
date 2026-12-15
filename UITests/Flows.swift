// SPDX-License-Identifier: AGPL-3.0-only
import XCTest

final class Flows: XCTestCase {
    @MainActor private func launch(offline: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["TIDELEAF_TEST_SESSION"] = UUID().uuidString
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-language", "en"]
        app.launch()
        XCTAssertTrue(app.buttons["chooseKey"].waitForExistence(timeout: 8))
        if offline {
            let skip = app.buttons["skipSetup"]
            if !skip.isHittable { app.swipeUp() }
            XCTAssertTrue(skip.waitForExistence(timeout: 4))
            skip.tap()
        }
        return app
    }

    @MainActor func testKeyOnlyFirstUse() {
        let app = launch(offline: false)
        app.buttons["chooseKey"].tap()
        let openAI = app.buttons["service-openai"]
        XCTAssertTrue(openAI.waitForExistence(timeout: 5))
        openAI.tap()
        let field = app.secureTextFields["apiKey"]
        XCTAssertTrue(field.waitForExistence(timeout: 4))
        XCTAssertEqual(app.secureTextFields.count, 1)
        XCTAssertFalse(app.textFields["customModel"].exists)
        XCTAssertFalse(app.textFields["customEndpoint"].exists)
        XCTAssertFalse(app.buttons["verifyConnect"].isEnabled)
        field.tap()
        field.typeText("local-test-only")
        XCTAssertTrue(app.buttons["verifyConnect"].isEnabled)
        // No tap on Verify. This test never sends a credential or opens an external site.
    }

    @MainActor func testAccountChoices() {
        let app = launch(offline: false)
        app.buttons["chooseAccount"].tap()
        let openRouter = app.buttons["account-openrouter"]
        XCTAssertTrue(openRouter.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["account-poe"].exists)
        XCTAssertTrue(app.buttons["account-huggingface"].exists)
        openRouter.tap()
        XCTAssertTrue(app.buttons["browserLogin"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.secureTextFields["apiKey"].exists)
    }

    @MainActor func testSettingsAndCancel() {
        let app = launch()
        XCTAssertTrue(app.buttons["settings"].waitForExistence(timeout: 6))
        app.buttons["settings"].tap()
        XCTAssertTrue(app.buttons["closePanel"].waitForExistence(timeout: 4))
        app.buttons["closePanel"].tap()
        let create = app.buttons["createProject"]
        XCTAssertTrue(create.waitForExistence(timeout: 4))
        if !create.isHittable { app.swipeUp() }
        create.tap()
        XCTAssertTrue(app.buttons["saveForm"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["saveForm"].isEnabled)
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["createProject"].waitForExistence(timeout: 4))
    }

    @MainActor func testFreeProjectStudyAndQuota() {
        let app = launch()
        let example = app.buttons["createExample"]
        XCTAssertTrue(example.waitForExistence(timeout: 8))
        if !example.isHittable { app.swipeUp() }
        example.tap()
        let start = app.buttons["continue"]
        XCTAssertTrue(start.waitForExistence(timeout: 4))
        start.tap()
        let skip = app.buttons["skip"]
        if !skip.waitForExistence(timeout: 2) || !skip.isHittable { app.swipeUp() }
        XCTAssertTrue(skip.waitForExistence(timeout: 4))
        skip.tap()
        XCTAssertTrue(app.descendants(matching: .any)["verdict"].waitForExistence(timeout: 5))
        let bar = app.navigationBars["Light in different materials"]
        XCTAssertTrue(bar.waitForExistence(timeout: 4))
        let back = bar.buttons["Learn"].exists ? bar.buttons["Learn"] : bar.buttons.element(boundBy: 0)
        back.tap()
        XCTAssertTrue(start.waitForExistence(timeout: 4))
        if app.buttons["sidebarCreate"].isHittable {
            app.buttons["sidebarCreate"].tap()
        } else {
            app.buttons["projects"].tap()
            app.buttons["sheetCreate"].tap()
        }
        XCTAssertTrue(app.staticTexts["plusBenefits"].waitForExistence(timeout: 5))
        app.buttons["closePanel"].tap()
        XCTAssertTrue(start.waitForExistence(timeout: 4))
    }
}
