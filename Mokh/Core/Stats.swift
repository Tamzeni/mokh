import Foundation
import SwiftData

/// One finished round, as stored on device.
@Model
final class PlayRecord {
    var gameID: String = ""
    var date: Date = Date.now
    var score: Int = 0
    var correct: Int = 0
    var wrong: Int = 0
    var peakLevel: Int = 1
    var endLevel: Int = 1
    var bestStreak: Int = 0

    init(gameID: String, date: Date = .now, score: Int, correct: Int, wrong: Int,
         peakLevel: Int, endLevel: Int, bestStreak: Int) {
        self.gameID = gameID
        self.date = date
        self.score = score
        self.correct = correct
        self.wrong = wrong
        self.peakLevel = peakLevel
        self.endLevel = endLevel
        self.bestStreak = bestStreak
    }

    var play: Play { Play(gameID: gameID, date: date, score: score, correct: correct, wrong: wrong, peakLevel: peakLevel, endLevel: endLevel) }
}

/// Plain value used by the stats maths (keeps it testable without SwiftData).
struct Play: Equatable {
    var gameID: String
    var date: Date
    var score: Int
    var correct: Int = 0
    var wrong: Int = 0
    var peakLevel: Int = 1
    var endLevel: Int = 1

    var accuracy: Double {
        let n = correct + wrong
        return n == 0 ? 0 : Double(correct) / Double(n)
    }
}

/// The Mokh Index: 0...1000 per game, per area and overall.
/// There is no server population offline, so a raw score is mapped through a fixed
/// saturating curve against the game's reference score.
enum Stats {
    static let maxIndex = 1000.0

    /// Index of a single round. score == refScore gives about 632; it approaches 1000.
    static func index(score: Int, refScore: Double) -> Double {
        guard refScore > 0, score > 0 else { return 0 }
        return maxIndex * (1 - exp(-Double(score) / refScore))
    }

    /// Current index of a game: mean of the best 3 of its last 10 rounds,
    /// so one bad round does not sink it and old highs fade out.
    static func gameIndex(_ plays: [Play], refScore: Double) -> Double? {
        let recent = plays.sorted { $0.date < $1.date }.suffix(10)
        guard !recent.isEmpty else { return nil }
        let top = recent.map { index(score: $0.score, refScore: refScore) }.sorted(by: >).prefix(3)
        return top.reduce(0, +) / Double(top.count)
    }

    static func gameIndex(_ game: GameInfo, in plays: [Play]) -> Double? {
        gameIndex(plays.filter { $0.gameID == game.id }, refScore: game.refScore)
    }

    /// Mean of the indexes of the area's played games.
    static func areaIndex(_ area: Area, in plays: [Play], games: [GameInfo] = Catalog.all) -> Double? {
        mean(games.filter { $0.area == area }.compactMap { gameIndex($0, in: plays) })
    }

    /// Mean of the area indexes that exist.
    static func overallIndex(in plays: [Play], games: [GameInfo] = Catalog.all) -> Double? {
        mean(Area.allCases.compactMap { areaIndex($0, in: plays, games: games) })
    }

    /// Overall index as it stood at the end of each day that had a play.
    static func history(in plays: [Play], games: [GameInfo] = Catalog.all,
                        calendar: Calendar = .current) -> [(day: Date, index: Double)] {
        let sorted = plays.sorted { $0.date < $1.date }
        // Per-game buckets grown day by day, so the cost stays linear in the number of plays.
        var byGame: [String: [Play]] = [:]
        var out: [(Date, Double)] = []
        var i = 0
        while i < sorted.count {
            let day = calendar.startOfDay(for: sorted[i].date)
            while i < sorted.count, calendar.startOfDay(for: sorted[i].date) == day {
                byGame[sorted[i].gameID, default: []].append(sorted[i])
                i += 1
            }
            let areas = Area.allCases.compactMap { area in
                mean(games.filter { $0.area == area }.compactMap { g in
                    byGame[g.id].flatMap { gameIndex(Array($0.suffix(10)), refScore: g.refScore) }
                })
            }
            if let v = mean(areas) { out.append((day, v)) }
        }
        return out
    }

    /// Consecutive days with at least one play, counting back from today (or yesterday).
    static func streak(in plays: [Play], today: Date = .now, calendar: Calendar = .current) -> Int {
        let days = Set(plays.map { calendar.startOfDay(for: $0.date) })
        var day = calendar.startOfDay(for: today)
        if !days.contains(day) {
            guard let y = calendar.date(byAdding: .day, value: -1, to: day), days.contains(y) else { return 0 }
            day = y
        }
        var n = 0
        while days.contains(day) {
            n += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return n
    }

    /// Share (0...100) of the earlier rounds of this game that `score` beats or ties.
    static func percentile(of score: Int, among earlier: [Play]) -> Int? {
        guard !earlier.isEmpty else { return nil }
        let below = earlier.filter { $0.score <= score }.count
        return Int((Double(below) / Double(earlier.count) * 100).rounded())
    }

    /// The player's saved level in a game (1...20), replayed from their rounds. Each round pulls it
    /// toward where the round settled (midway between its peak and its last level): up by at most 3,
    /// down by at most 1, so one bad round costs little and a strong player climbs fast.
    static func level(for plays: [Play]) -> Int {
        plays.sorted { $0.date < $1.date }.reduce(1) { level, p in
            let settled = (p.peakLevel + max(p.endLevel, 1)) / 2
            return min(max(level + min(max(settled - level, -1), 3), 1), GameSession.maxLevel)
        }
    }

    private static func mean(_ xs: [Double]) -> Double? {
        xs.isEmpty ? nil : xs.reduce(0, +) / Double(xs.count)
    }
}
