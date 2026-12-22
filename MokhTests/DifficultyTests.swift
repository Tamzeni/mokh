import Testing
import Foundation
@testable import Mokh

@MainActor struct DifficultyTests {
    private func play(_ score: Int, _ d: Difficulty?, day: Int = 0, peak: Int = 1, end: Int = 1) -> Play {
        Play(gameID: "twinCheck", date: Date(timeIntervalSince1970: Double(day) * 86_400), score: score,
             peakLevel: peak, endLevel: end, difficulty: d)
    }

    @Test func bandsCoverEveryLevel() {
        for l in 1...GameSession.maxLevel { #expect(Difficulty.allCases.contains { $0.levels.contains(l) }) }
        #expect(Difficulty.hard.startLevel(saved: 3) == 12)
        #expect(Difficulty.easy.startLevel(saved: 15) == 7)
        #expect(Difficulty.medium.startLevel(saved: 9) == 9)
    }

    @Test func roundStaysInsideItsBand() {
        let s = GameSession(startLevel: 1, band: Difficulty.medium.levels)
        s.start()
        #expect(s.level == 6)
        s.wrong()
        #expect(s.level == 6)
        for _ in 0..<60 { s.correct() }
        #expect(s.level == 14 && s.peakLevel == 14)
        s.finish()
    }

    @Test func pointsCountOnlyTheirOwnDifficulty() {
        let plays = [play(4200, .easy), play(4200, .medium), play(4200, nil)]
        #expect(Difficulty.easy.points(in: plays) == 63)
        #expect(Difficulty.hard.points(in: plays) == 0)
    }

    @Test func stepUpIsSuggestedThenStaysQuiet() {
        let e = Difficulty.easy
        #expect(!e.suggestsStepUp(points: 599, dismissedAt: 0))
        #expect(e.suggestsStepUp(points: 600, dismissedAt: 0))
        #expect(!e.suggestsStepUp(points: 899, dismissedAt: 600))
        #expect(e.suggestsStepUp(points: 900, dismissedAt: 600))
        #expect(!Difficulty.hard.suggestsStepUp(points: 9999, dismissedAt: 0))
    }

    @Test func easyRoundsNeverLowerAHighSavedLevel() {
        let hard = (0..<8).map { play(100, .hard, day: $0, peak: 18, end: 18) }
        let level = Stats.level(for: hard)
        #expect(level > 7)
        #expect(Stats.level(for: hard + [play(100, .easy, day: 9, peak: 7, end: 5)]) == level)
    }

    @Test func firstDifficultyFollowsHistory() {
        #expect(Difficulty.initial(savedLevels: []) == .easy)
        #expect(Difficulty.initial(savedLevels: [8, 9]) == .medium)
        #expect(Difficulty.initial(savedLevels: [12, 16]) == .hard)
    }
}
