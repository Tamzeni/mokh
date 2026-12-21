import Testing
import Foundation
@testable import Mokh

struct RanksTests {
    let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    func day(_ d: Int, hour: Int = 12) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: d, hour: hour))!
    }

    func badge(_ id: String, _ plays: [Play]) -> Badge {
        Badges.all(for: plays, calendar: cal).first { $0.id == id }!
    }

    @Test func rankLadderCoversEveryLevelInOrder() {
        var expected = 1
        for rank in Rank.ladder {
            #expect(rank.levels.lowerBound == expected)
            expected = rank.levels.upperBound + 1
        }
        #expect(expected == GameSession.maxLevel + 1)
    }

    @Test func rankBoundaries() {
        #expect(Rank.rank(forLevel: 1).title == "Spark")
        #expect(Rank.rank(forLevel: 3).title == "Spark")
        #expect(Rank.rank(forLevel: 4).title == "Glow")
        #expect(Rank.rank(forLevel: 10).title == "Ember")
        #expect(Rank.rank(forLevel: 11).title == "Flame")
        #expect(Rank.rank(forLevel: 20).title == "Zenith")
        #expect(Rank.rank(forLevel: 0).title == "Spark")
        #expect(Rank.rank(forLevel: 99).title == "Zenith")
        #expect(Rank.levelsToNextRank(fromLevel: 1) == 3)
        #expect(Rank.levelsToNextRank(fromLevel: 10) == 1)
        #expect(Rank.levelsToNextRank(fromLevel: 18) == 1)
        #expect(Rank.levelsToNextRank(fromLevel: 19) == nil)
    }

    @Test func titleThresholdsIncreaseFromZero() {
        #expect(PlayerTitle.ladder[0].minClimbed == 0)
        for i in 1..<PlayerTitle.ladder.count {
            #expect(PlayerTitle.ladder[i].minClimbed > PlayerTitle.ladder[i - 1].minClimbed)
        }
    }

    @Test func titleProgressStaysInRange() {
        for climbed in [-3, 0, 4, 5, 19, 20, 99, 100, 399, 400, 10_000] {
            let p = PlayerTitle.progress(climbed: climbed)
            #expect(p.fraction >= 0 && p.fraction <= 1)
            #expect(p.climbed >= p.current.minClimbed)
        }
        let start = PlayerTitle.progress(climbed: 0)
        #expect(start.current.title == "Newcomer" && start.remaining == 5 && start.fraction == 0)
        let mid = PlayerTitle.progress(climbed: 35)
        #expect(mid.current.title == "Solver" && mid.next?.title == "Tactician" && mid.remaining == 15)
        #expect(abs(mid.fraction - 0.5) < 0.001)
        let top = PlayerTitle.progress(climbed: 400)
        #expect(top.current.title == "Luminary" && top.next == nil && top.remaining == 0 && top.fraction == 1)
    }

    @Test func titleSumsLevelsClimbedAcrossGames() {
        // One round settling at level 4 lifts the saved level from 1 to 4: 3 levels climbed.
        let plays = [Play(gameID: "twinCheck", date: day(1), score: 1, peakLevel: 4, endLevel: 4),
                     Play(gameID: "gridRecall", date: day(1), score: 1, peakLevel: 4, endLevel: 4),
                     Play(gameID: "unknownGame", date: day(1), score: 1, peakLevel: 20, endLevel: 20)]
        #expect(PlayerTitle.progress(for: plays).climbed == 6)
        #expect(PlayerTitle.progress(for: plays).current.title == "Tinkerer")
    }

    @Test func noBadgesWithoutPlays() {
        let badges = Badges.all(for: [], calendar: cal)
        #expect(badges.count == 12)
        #expect(Set(badges.map(\.id)).count == badges.count)
        #expect(badges.allSatisfy { !$0.earned && $0.fraction == 0 })
    }

    @Test func roundCountBadges() {
        let one = [Play(gameID: "twinCheck", date: day(1), score: 1)]
        #expect(badge("first-round", one).earned)
        #expect(!badge("rounds-100", one).earned)
        let many = (0..<100).map { Play(gameID: "twinCheck", date: day(1).addingTimeInterval(Double($0)), score: 1) }
        #expect(badge("rounds-100", many).earned)
        #expect(badge("first-round", [Play(gameID: "unknownGame", date: day(1), score: 1)]).progress == 0)
    }

    @Test func coverageBadges() {
        let perArea = Area.allCases.map { Play(gameID: Catalog.games(in: $0)[0].id, date: day(1), score: 1) }
        #expect(badge("all-areas", perArea).earned)
        #expect(!badge("all-areas", Array(perArea.dropLast())).earned)
        #expect(!badge("all-games", perArea).earned)
        let every = Catalog.all.map { Play(gameID: $0.id, date: day(1), score: 1) }
        #expect(badge("all-games", every).earned)
        #expect(badge("all-games", every).progress == Catalog.all.count)
    }

    @Test func streakBadgesUseTheLongestRun() {
        let run = [1, 2, 3, 5].map { Play(gameID: "twinCheck", date: day($0), score: 1) }
        #expect(badge("streak-3", run).earned)
        #expect(!badge("streak-7", run).earned)
        #expect(badge("streak-7", run).progress == 3)
        let week = (1...7).map { Play(gameID: "twinCheck", date: day($0), score: 1) }
        #expect(badge("streak-7", week).earned)
        #expect(!badge("streak-30", week).earned)
    }

    @Test func rankBadges() {
        let ember = [Play(gameID: "twinCheck", date: day(1), score: 1, peakLevel: 10, endLevel: 9)]
        #expect(!badge("rank-flame", ember).earned)
        let flameAll = Area.allCases.map {
            Play(gameID: Catalog.games(in: $0)[0].id, date: day(1), score: 1, peakLevel: 11, endLevel: 5)
        }
        #expect(badge("rank-flame", flameAll).earned)
        #expect(!badge("rank-zenith", flameAll).earned)
        #expect(badge("flame-every-area", flameAll).earned)
        #expect(!badge("flame-every-area", Array(flameAll.dropFirst())).earned)
        let top = [Play(gameID: "twinCheck", date: day(1), score: 1, peakLevel: 19, endLevel: 19)]
        #expect(badge("rank-zenith", top).earned)
    }

    @Test func risingTideNeedsThreeBestsInOneGame() {
        func rounds(_ scores: [Int], _ id: String = "twinCheck") -> [Play] {
            scores.enumerated().map { Play(gameID: id, date: day(1, hour: $0.offset), score: $0.element) }
        }
        #expect(!badge("best-x3", rounds([10, 20, 30])).earned) // first round beats nothing
        #expect(badge("best-x3", rounds([10, 20, 30, 40])).earned)
        #expect(!badge("best-x3", rounds([10, 20, 30, 25, 50])).earned)
        // Interleaved with another game, the run is still counted per game.
        let mixed = rounds([10, 20, 30, 40]) + rounds([5, 1], "gridRecall")
        #expect(badge("best-x3", mixed).earned)
    }

    @Test func spotlessNeedsTenCorrectAndNoMisses() {
        #expect(badge("spotless", [Play(gameID: "twinCheck", date: day(1), score: 1, correct: 10, wrong: 0)]).earned)
        #expect(!badge("spotless", [Play(gameID: "twinCheck", date: day(1), score: 1, correct: 9, wrong: 0)]).earned)
        #expect(!badge("spotless", [Play(gameID: "twinCheck", date: day(1), score: 1, correct: 30, wrong: 1)]).earned)
    }
}
