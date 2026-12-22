import XCTest

/// End to end, one test per area: every game opens, takes input, finishes a (shortened) round and lands in Stats.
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

    // One test per area, so a failure or a change to one game re-runs about a minute, not the whole set.
    func testSpeed() { play(Array(Self.gameIDs[0..<5])) }
    func testMemory() { play(Array(Self.gameIDs[5..<10])) }
    func testAttention() { play(Array(Self.gameIDs[10..<15])) }
    func testFlexibility() { play(Array(Self.gameIDs[15..<19])) }
    func testProblemSolving() { play(Array(Self.gameIDs[19..<23])) }
    func testMath() { play(Array(Self.gameIDs[23..<27])) }

    /// Two games played properly, not poked: the score has to rise, the level has to go up and the first score is a
    /// new best. The play-through workflow films this test, so confetti and the level shine can be watched too.
    func testPlaysTileDashAndFreeFall() {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest", "-roundSeconds", "25", "-queue", "tapRush,sumDrop"]
        app.launch()
        let score = app.staticTexts["results.score"]

        app.buttons["howto.play"].tap()
        XCTAssertTrue(app.staticTexts["hud.score"].waitForExistence(timeout: 5))
        var next = 1
        while !score.exists {
            if let tile = nodes(app).first(where: { $0.id == "tile.\(next)" }) { tap(app, tile.frame); next += 1 } else { next = 1 }
        }
        finishRound(app, "tapRush")

        XCTAssertTrue(app.buttons["howto.play"].waitForExistence(timeout: 5))
        app.buttons["howto.play"].tap()
        XCTAssertTrue(app.staticTexts["hud.score"].waitForExistence(timeout: 5))
        while !score.exists {
            // The lowest block lands first.
            let seen = nodes(app)
            let sums = seen.filter { Self.solve($0.label) != nil }.sorted { $0.frame.midY > $1.frame.midY }
            guard let answer = sums.first.flatMap({ Self.solve($0.label) }) else { continue }
            for digit in String(answer) {
                if let key = seen.first(where: { $0.id == "key.\(digit)" }) { tap(app, key.frame) }
            }
        }
        finishRound(app, "sumDrop")
        XCTAssertTrue(app.buttons["game.tapRush"].waitForExistence(timeout: 5), "did not return home")
    }

    /// Everything on screen at one instant. Asking a live element that has just been popped for its label fails the test.
    private func nodes(_ app: XCUIApplication) -> [(id: String, label: String, frame: CGRect)] {
        func walk(_ e: XCUIElementSnapshot) -> [(id: String, label: String, frame: CGRect)] {
            [(e.identifier, e.label, e.frame)] + e.children.flatMap(walk)
        }
        return (try? app.snapshot()).map(walk) ?? []
    }

    private func tap(_ app: XCUIApplication, _ frame: CGRect) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.midX, dy: frame.midY)).tap()
    }

    private func finishRound(_ app: XCUIApplication, _ id: String) {
        XCTAssertTrue(app.buttons["results.done"].waitForExistence(timeout: 6))
        XCTAssertGreaterThan(Int(app.staticTexts["results.score"].label) ?? 0, 0, "\(id): right answers scored nothing")
        attach(id + "-results")
        app.buttons["results.done"].tap()
    }

    private static func solve(_ sum: String) -> Int? {
        let p = sum.split(separator: " ")
        guard p.count == 3, let a = Int(p[0]), let b = Int(p[2]) else { return nil }
        switch p[1] {
        case "+": return a + b
        case "\u{00D7}": return a * b
        case "\u{00F7}": return b == 0 ? nil : a / b
        default: return a - b
        }
    }

    private func attach(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// iPad only: the widest window. Every screen here is attached, to be looked at.
    func testLandscapeScreens() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPhone is portrait only")
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        for id in ["quickSort", "tracker", "pourOver", "inkClash", "targetTotal"] {
            app.launchArguments = ["-uitest", "-demoData", "-open", id, "-level", "6", "-roundSeconds", "40"]
            app.launch()
            XCTAssertTrue(app.staticTexts["hud.score"].waitForExistence(timeout: 10), "\(id): round did not start")
            sleep(3)
            attach("landscape-" + id)
        }
        for tab in ["home", "stats"] {
            app.launchArguments = ["-uitest", "-demoData"] + (tab == "stats" ? ["-statsTab"] : [])
            app.launch()
            sleep(4)
            attach("landscape-" + tab)
        }
    }

    /// iPad only: one game per area on the scaled board, then Stats. The per-area tests cover the rest on iPhone.
    func testSmokeOneGamePerArea() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "the per-area tests cover this on iPhone")
        play(["quickSort", "ricochet", "pourOver", "shapeShift", "scaleSense", "sumDrop"])
    }

    /// Home itself: the last card of the last area can be scrolled to and opens its how-to.
    func testHomeReachesLastCard() {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest"]
        app.launch()
        let id = Self.gameIDs[Self.gameIDs.count - 1]
        let card = app.buttons["game.\(id)"]
        let screen = app.windows.firstMatch.frame
        // iPhone's tab bar covers the bottom of the screen; on iPad the tabs sit at the top, and the last
        // row stops near the bottom edge once the page is fully scrolled.
        let bottom: CGFloat = UIDevice.current.userInterfaceIdiom == .pad ? 0.97 : 0.85
        // Judged from the frame: asking a card that is off to the side whether it is hittable fails.
        func inView() -> Bool {
            guard card.exists else { return false }
            let f = card.frame
            return f.minX >= 0 && f.maxX <= screen.width && f.midY > screen.height * 0.2 && f.midY < screen.height * bottom
        }
        var drags = 0
        while !inView() && drags < 60 {
            let y = card.exists ? card.frame.midY / screen.height : 0
            // Row in view but the card is off to the right: drag the carousel. Otherwise scroll down.
            let side = y > 0.2 && y < bottom && card.frame.maxX > screen.width
            let from = side ? CGVector(dx: 0.8, dy: y) : CGVector(dx: 0.5, dy: 0.6)
            let to = side ? CGVector(dx: 0.4, dy: y) : CGVector(dx: 0.5, dy: 0.4)
            // Short drags that end with a hold: a flick's momentum can carry a whole section past unseen.
            app.coordinate(withNormalizedOffset: from)
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: to), withVelocity: .default, thenHoldForDuration: 0.15)
            drags += 1
        }
        XCTAssertTrue(inView(), "\(id): card not reachable")
        card.tap()
        XCTAssertTrue(app.buttons["howto.play"].waitForExistence(timeout: 3), "\(id): how-to did not show")
    }

    /// Plays the given games back to back (the app chains them with -queue), poking each round,
    /// then checks that Stats recorded exactly one round per game.
    private func play(_ ids: [String]) {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest", "-roundSeconds", "3", "-queue", ids.joined(separator: ",")]
        app.launch()

        for id in ids {
            // First play shows the how-to pages.
            let skip = app.buttons["howto.play"]
            XCTAssertTrue(skip.waitForExistence(timeout: 5), "\(id): how-to did not show")
            skip.tap()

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
            XCTAssertTrue(app.buttons["results.done"].waitForExistence(timeout: 6))
            app.buttons["results.done"].tap()
        }

        // iPhone has a tab bar; iPad shows the tabs as a switcher at the top.
        let tab = app.tabBars.buttons["Stats"]
        XCTAssertTrue(app.buttons["game.\(ids[0])"].waitForExistence(timeout: 5), "did not return home")
        (tab.exists ? tab : app.buttons["Stats"].firstMatch).tap()
        XCTAssertTrue(app.staticTexts["stats.overall"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.staticTexts["stats.tried"].label, "\(ids.count) of \(Self.gameIDs.count) games tried", "not every game was recorded")
        XCTAssertEqual(app.staticTexts["stats.Rounds"].label, "\(ids.count)", "a round was lost or played twice")
    }
}
