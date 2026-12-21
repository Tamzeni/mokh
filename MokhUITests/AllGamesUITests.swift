import XCTest

/// End to end: every game opens, takes input, finishes a (shortened) round and lands in Stats.
/// The app shortens rounds and uses an in-memory store when launched with -uitest.
final class AllGamesUITests: XCTestCase {
    static let gameIDs = [
        "twinCheck", "quickSort", "flashCount", "tapRush", "crossroads",
        "gridRecall", "pathEcho", "backTrack", "pairVault", "ricochet",
        "centerArrow", "oddOne", "holdFire", "tracker", "pourOver",
        "inkClash", "ruleFlip", "shapeShift", "oppositeDay",
        "sequenceLab", "scaleSense", "spinMatch", "patternGrid",
        "sumDrop", "greaterSide", "missingSign", "targetTotal",
    ]

    override func setUp() { continueAfterFailure = false }

    /// Fast check of the pause menu on one game; run alone with -only-testing when only the menu changed.
    func testPauseMenu() {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest"]
        app.launch()
        pauseMenuAndQuit(app)
    }

    /// How to play, Restart, then Quit round: quitting mid-round must not record anything.
    private func pauseMenuAndQuit(_ app: XCUIApplication) {
        // Quitting mid-round must not record anything.
        app.buttons["game.twinCheck"].tap()
        app.buttons["howto.play"].tap()
        XCTAssertTrue(app.staticTexts["hud.score"].waitForExistence(timeout: 5))
        // Pause menu: How to play opens over the paused round, Restart starts a fresh one.
        app.buttons["Pause"].tap()
        app.buttons["How to play"].tap()
        XCTAssertTrue(app.buttons["howto.play"].waitForExistence(timeout: 3), "pause: how-to did not open")
        app.buttons["howto.play"].tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 3), "pause: how-to did not resume the round")
        app.buttons["Pause"].tap()
        app.buttons["Restart"].tap()
        XCTAssertTrue(app.staticTexts["hud.score"].waitForExistence(timeout: 6), "pause: restart did not start a round")
        app.buttons["Pause"].tap()
        app.buttons["Quit round"].tap()
        XCTAssertTrue(app.buttons["game.twinCheck"].waitForExistence(timeout: 3))
    }

    func testEveryGamePlaysThroughToResultsAndStats() {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest"]
        app.launch()

        pauseMenuAndQuit(app)

        for id in Self.gameIDs {
            let card = app.buttons["game.\(id)"]
            // Games are visited top to bottom, so only ever scroll down, in short drags that end
            // with a hold: a flick's momentum can carry a whole section past unseen.
            var drags = 0
            while !(card.exists && card.isHittable) && drags < 60 {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
                    .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)),
                           withVelocity: .default, thenHoldForDuration: 0.15)
                drags += 1
            }
            XCTAssertTrue(card.isHittable, "\(id): card not reachable")
            card.tap()

            // First play shows the how-to pages.
            let skip = app.buttons["howto.play"]
            // Twin Check's how-to was already seen in the quit check above.
            if id != "twinCheck" {
                XCTAssertTrue(skip.waitForExistence(timeout: 3), "\(id): how-to did not show")
                skip.tap()
            }

            // Poke the game area while the round runs: taps and swipes must never crash it.
            let score = app.staticTexts["results.score"]
            XCTAssertTrue(app.staticTexts["hud.score"].waitForExistence(timeout: 5), "\(id): round did not start")
            var i = 0
            while !score.exists && i < 40 {
                let x = [0.25, 0.75, 0.5, 0.3, 0.7][i % 5], y = [0.45, 0.6, 0.85, 0.9, 0.35][i % 5]
                let p = app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
                if i % 4 == 3 {
                    p.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: x + 0.2, dy: y)))
                } else {
                    p.tap()
                }
                i += 1
            }
            XCTAssertTrue(score.waitForExistence(timeout: 10), "\(id): no results screen")
            app.buttons["results.done"].tap()
            XCTAssertTrue(app.buttons["game.\(id)"].waitForExistence(timeout: 3), "\(id): did not return home")
        }

        app.tabBars.buttons["Stats"].tap()
        XCTAssertTrue(app.staticTexts["stats.overall"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["\(Self.gameIDs.count)/\(Self.gameIDs.count)"].exists, "not every game was recorded")
        XCTAssertEqual(app.staticTexts["stats.Rounds"].label, "\(Self.gameIDs.count)", "the quit round was recorded, or a round was lost")
    }
}
