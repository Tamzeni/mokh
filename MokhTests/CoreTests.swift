import Testing
import Foundation
@testable import Mokh

@MainActor
struct GameSessionTests {
    @Test func staircaseClimbsAfterThreeAndDropsAfterOne() {
        let s = GameSession(duration: 60)
        s.start()
        s.correct(); s.correct()
        #expect(s.level == 1)
        s.correct()
        #expect(s.level == 2)
        #expect(s.score == 30)
        s.wrong()
        #expect(s.level == 1)
        #expect(s.streak == 0)
        #expect(s.bestStreak == 3)
        #expect(s.peakLevel == 2)
        s.wrong()
        #expect(s.level == 1)
    }

    @Test func nothingScoresOutsideARunningRound() {
        let s = GameSession(duration: 1)
        s.correct()
        #expect(s.score == 0)
        s.start()
        s.pause()
        s.correct()
        s.advance(by: 5)
        #expect(s.score == 0 && s.elapsed == 0)
        s.resume()
        s.advance(by: 1.5)
        #expect(s.isOver)
        s.correct()
        #expect(s.score == 0)
    }

    @Test func levelIsCapped() {
        let s = GameSession(duration: 600, startLevel: 99)
        #expect(s.level == GameSession.maxLevel)
        s.start()
        for _ in 0..<9 { s.correct() }
        #expect(s.level == GameSession.maxLevel)
    }
}

struct StatsTests {
    let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    func day(_ d: Int, hour: Int = 12) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: d, hour: hour))!
    }

    @Test func indexCurve() {
        #expect(Stats.index(score: 0, refScore: 1000) == 0)
        #expect(abs(Stats.index(score: 1000, refScore: 1000) - 632.1) < 0.1)
        #expect(Stats.index(score: 100_000, refScore: 1000) <= 1000)
        #expect(Stats.index(score: 500, refScore: 1000) < Stats.index(score: 600, refScore: 1000))
    }

    @Test func gameIndexUsesBestThreeOfLastTen() {
        var plays = [Play(gameID: "g", date: day(1), score: 100_000)] // old high, falls out of the window
        plays += (0..<10).map { Play(gameID: "g", date: day(2, hour: $0), score: $0 < 3 ? 1000 : 10) }
        let v = Stats.gameIndex(plays, refScore: 1000)!
        #expect(abs(v - 632.1) < 0.1)
        #expect(Stats.gameIndex([], refScore: 1000) == nil)
    }

    @Test func areaAndOverallAverageOnlyWhatWasPlayed() {
        let plays = [Play(gameID: "twinCheck", date: day(1), score: 4200)]
        let speed = Stats.areaIndex(.speed, in: plays)!
        #expect(abs(speed - Stats.index(score: 4200, refScore: GameInfo.twinCheck.refScore)) < 0.001)
        #expect(Stats.areaIndex(.math, in: plays) == nil)
        #expect(Stats.overallIndex(in: plays) == speed)
        #expect(Stats.overallIndex(in: []) == nil)
    }

    @Test func streakCountsBackFromTodayOrYesterday() {
        let plays = [1, 2, 3, 5].map { Play(gameID: "g", date: day($0), score: 1) }
        #expect(Stats.streak(in: plays, today: day(3), calendar: cal) == 3)
        #expect(Stats.streak(in: plays, today: day(4), calendar: cal) == 3)
        #expect(Stats.streak(in: plays, today: day(5), calendar: cal) == 1)
        #expect(Stats.streak(in: plays, today: day(7), calendar: cal) == 0)
    }

    @Test func historyHasOnePointPerPlayedDay() {
        let plays = [Play(gameID: "twinCheck", date: day(1), score: 1000),
                     Play(gameID: "twinCheck", date: day(1, hour: 15), score: 2000),
                     Play(gameID: "twinCheck", date: day(3), score: 4000)]
        let h = Stats.history(in: plays, calendar: cal)
        #expect(h.count == 2)
        #expect(h[0].index < h[1].index)
    }

    @Test func percentileAndStartLevel() {
        let earlier = [10, 20, 30, 40].map { Play(gameID: "g", date: day(1), score: $0) }
        #expect(Stats.percentile(of: 30, among: earlier) == 75)
        #expect(Stats.percentile(of: 5, among: []) == nil)
        #expect(Stats.level(for: []) == 1)
        func round(_ d: Int, peak: Int, end: Int) -> Play { Play(gameID: "g", date: day(d), score: 1, peakLevel: peak, endLevel: end) }
        // Climbs at most 3 a round, holds when a round settles at the level, drops at most 1.
        #expect(Stats.level(for: [round(1, peak: 12, end: 10)]) == 4)
        #expect(Stats.level(for: [round(1, peak: 12, end: 10), round(2, peak: 5, end: 4)]) == 4)
        #expect(Stats.level(for: [round(1, peak: 12, end: 10), round(2, peak: 4, end: 1)]) == 3)
        #expect(Stats.level(for: (1...12).map { round($0, peak: 20, end: 20) }) == 20)
    }

    @Test func catalogIsComplete() {
        #expect(Catalog.all.count >= 24)
        #expect(Set(Catalog.all.map(\.id)).count == Catalog.all.count)
        for area in Area.allCases { #expect(Catalog.games(in: area).count >= 4) }
        for g in Catalog.all {
            #expect(g.howTo.count >= 2)
            #expect(g.refScore > 0)
        }
    }
}

struct TwinCheckTests {
    @Test func firstCardHasNoAnswerThenAnswersAreTruthful() {
        var rng = SeededRNG(seed: 7)
        for level in [1, 5, 10, 20] {
            var logic = TwinCheckLogic()
            var prev = logic.next(level: level, using: &rng)
            #expect(prev.isSame == nil)
            var same = 0
            for _ in 0..<400 {
                let n = logic.next(level: level, using: &rng)
                #expect(n.isSame == (n.card == prev.card))
                #expect(n.card.shape < TwinCheckLogic.shapeCount(level: level))
                #expect(n.card.color < TwinCheckLogic.colorCount(level: level))
                if n.isSame == true { same += 1 }
                prev = n
            }
            #expect(same > 120 && same < 240)
        }
    }
}

@Test func statsSnapshotMatchesStats() {
    let day = Date(timeIntervalSinceReferenceDate: 800_000_000)
    let plays = [
        Play(gameID: GameInfo.twinCheck.id, date: day, score: 300, peakLevel: 5, endLevel: 4),
        Play(gameID: GameInfo.twinCheck.id, date: day.addingTimeInterval(86_400), score: 500, peakLevel: 7, endLevel: 6),
        Play(gameID: GameInfo.sumDrop.id, date: day, score: 400, peakLevel: 3, endLevel: 3),
    ]
    let snap = StatsSnapshot(plays: plays)
    #expect(snap.rounds == 3)
    #expect(abs(snap.overall - (Stats.overallIndex(in: plays) ?? -1)) < 0.001)
    for row in snap.areas {
        #expect(row.index == Stats.areaIndex(row.area, in: plays))
    }
    let twin = snap.games.first { $0.game.id == GameInfo.twinCheck.id }
    #expect(twin?.level == Stats.level(for: Array(plays.prefix(2))))
    #expect(snap.games.first { $0.game.id == GameInfo.tapRush.id }?.level == nil)
    #expect(snap.levelsClimbed == snap.games.compactMap(\.level).reduce(0) { $0 + $1 - 1 })
}

@Test func sessionPicksFavourNeglectedAreasAndStaleGames() {
    let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
    // Nothing played: the first game of the first three areas.
    let fresh = Stats.sessionPicks(in: [], today: now)
    #expect(fresh.map(\.area) == Array(Area.allCases.prefix(3)))
    // Speed played this week drops out; the played game in Memory is no longer first choice there.
    let speed = Catalog.games(in: .speed)[0]
    let memory = Catalog.games(in: .memory)[0]
    let plays = [
        Play(gameID: speed.id, date: now.addingTimeInterval(-3_600), score: 100),
        Play(gameID: memory.id, date: now.addingTimeInterval(-30 * 86_400), score: 100),
    ]
    let picks = Stats.sessionPicks(in: plays, today: now)
    #expect(picks.count == 3)
    #expect(!picks.contains { $0.area == .speed })
    #expect(picks.first { $0.area == .memory }?.id != memory.id)
}

@Test func longestStreakCountsConsecutiveDays() {
    let day = Date(timeIntervalSinceReferenceDate: 800_000_000)
    let offsets = [0, 1, 2, 5, 6]
    let plays = offsets.map { Play(gameID: "x", date: day.addingTimeInterval(Double($0) * 86_400), score: 1) }
    #expect(Stats.longestStreak(in: plays) == 3)
    #expect(Stats.longestStreak(in: []) == 0)
}
