import Foundation

// Progression layer: ranks, player titles and badges. Pure and derived from the stored rounds
// every time, so nothing here is saved and nothing can drift out of step with the history.

/// A named tier of a game's saved level (1...20, see `Stats.level(for:)`).
struct Rank: Equatable {
    let title: String
    let levels: ClosedRange<Int>

    /// Every rank from lowest to highest; the ranges cover 1...GameSession.maxLevel with no gaps.
    static let ladder: [Rank] = [
        Rank(title: String(localized: "Spark"), levels: 1...3),
        Rank(title: String(localized: "Glow"), levels: 4...6),
        Rank(title: String(localized: "Ember"), levels: 7...10),
        Rank(title: String(localized: "Flame"), levels: 11...14),
        Rank(title: String(localized: "Blaze"), levels: 15...18),
        Rank(title: String(localized: "Zenith"), levels: 19...20),
    ]

    /// The rank a level falls in. Levels outside 1...20 are clamped.
    static func rank(forLevel level: Int) -> Rank {
        for rank in ladder where level <= rank.levels.upperBound { return rank }
        return ladder[ladder.count - 1]
    }

    /// Levels still to climb to reach the next rank, or nil at the top rank.
    static func levelsToNextRank(fromLevel level: Int) -> Int? {
        let current = rank(forLevel: level)
        guard let i = ladder.firstIndex(of: current), i + 1 < ladder.count else { return nil }
        return ladder[i + 1].levels.lowerBound - max(level, 1)
    }
}

/// The player's overall title, earned by total levels climbed: the sum over played games of
/// (saved level - 1). It can drop a little when a saved level drops.
struct PlayerTitle: Equatable {
    let title: String
    /// Total levels climbed needed to hold this title.
    let minClimbed: Int

    /// Every title from lowest to highest; thresholds strictly increase from 0.
    static let ladder: [PlayerTitle] = [
        PlayerTitle(title: String(localized: "Newcomer"), minClimbed: 0),
        PlayerTitle(title: String(localized: "Tinkerer"), minClimbed: 5),
        PlayerTitle(title: String(localized: "Solver"), minClimbed: 20),
        PlayerTitle(title: String(localized: "Tactician"), minClimbed: 50),
        PlayerTitle(title: String(localized: "Strategist"), minClimbed: 100),
        PlayerTitle(title: String(localized: "Virtuoso"), minClimbed: 175),
        PlayerTitle(title: String(localized: "Maestro"), minClimbed: 275),
        PlayerTitle(title: String(localized: "Luminary"), minClimbed: 400),
    ]

    /// Title progress from the stored rounds of the catalog's games.
    static func progress(for plays: [Play], games: [GameInfo] = Catalog.all) -> TitleProgress {
        var climbed = 0
        for (_, gamePlays) in playsByGame(plays, games: games) {
            climbed += Stats.level(for: gamePlays) - 1
        }
        return progress(climbed: climbed)
    }

    /// Title progress for a given total of levels climbed.
    static func progress(climbed: Int) -> TitleProgress {
        var i = 0
        while i + 1 < ladder.count && ladder[i + 1].minClimbed <= climbed { i += 1 }
        let next: PlayerTitle? = i + 1 < ladder.count ? ladder[i + 1] : nil
        return TitleProgress(current: ladder[i], next: next, climbed: max(climbed, 0))
    }
}

/// Where the player stands on the title ladder.
struct TitleProgress: Equatable {
    let current: PlayerTitle
    /// Nil at the top title.
    let next: PlayerTitle?
    let climbed: Int

    /// Levels still to climb for the next title; 0 at the top.
    var remaining: Int {
        guard let next = next else { return 0 }
        return max(next.minClimbed - climbed, 0)
    }

    /// 0...1 across the current title's band; 1 at the top title.
    var fraction: Double {
        guard let next = next else { return 1 }
        let span = Double(next.minClimbed - current.minClimbed)
        return min(max(Double(climbed - current.minClimbed) / span, 0), 1)
    }
}

/// One badge and how far the player is toward it.
struct Badge: Identifiable, Equatable {
    /// Stable id, safe to key UI state or animations on.
    let id: String
    let title: String
    /// One line saying what earns it.
    let detail: String
    /// Progress so far, clamped to `goal`.
    let progress: Int
    let goal: Int

    init(id: String, title: String, detail: String, progress: Int, goal: Int) {
        self.id = id
        self.title = title
        self.detail = detail
        self.goal = goal
        self.progress = min(max(progress, 0), goal)
    }

    var earned: Bool { progress >= goal }
    /// 0...1.
    var fraction: Double { Double(progress) / Double(goal) }
}

enum Badges {
    /// Every badge in a fixed order, earned or not, from the stored rounds of the catalog's games.
    /// Rank badges count the highest level hit during any round, so once earned they stay earned.
    static func all(for plays: [Play], games: [GameInfo] = Catalog.all,
                    calendar: Calendar = .current) -> [Badge] {
        let flame = Rank.ladder[3]
        let zenith = Rank.ladder[5]
        let byGame = playsByGame(plays, games: games)

        var rounds = 0
        var spotless = 0
        var topLevel = 0
        var bestRun = 0
        var areasPlayed = Set<Area>()
        var flameAreas = Set<Area>()
        var known: [Play] = []
        for (game, gamePlays) in byGame {
            areasPlayed.insert(game.area)
            rounds += gamePlays.count
            known += gamePlays
            var best = Int.min
            var run = 0
            for p in gamePlays {
                topLevel = max(topLevel, p.peakLevel)
                if p.peakLevel >= flame.levels.lowerBound { flameAreas.insert(game.area) }
                if p.correct >= 10 && p.wrong == 0 { spotless = 1 }
                // A new best needs an earlier round to beat, so a game's first round never counts.
                if best != Int.min && p.score > best { run += 1 } else { run = 0 }
                bestRun = max(bestRun, run)
                best = max(best, p.score)
            }
        }
        let longest = Stats.longestStreak(in: known, calendar: calendar)
        let areaCount = Area.allCases.count

        return [
            Badge(id: "first-round", title: String(localized: "Opening Move"), detail: String(localized: "Finish your first round."),
                  progress: rounds, goal: 1),
            Badge(id: "all-areas", title: String(localized: "Full Spread"), detail: String(localized: "Play a round in every area."),
                  progress: areasPlayed.count, goal: areaCount),
            Badge(id: "all-games", title: String(localized: "Full Roster"), detail: String(localized: "Play every game at least once."),
                  progress: byGame.count, goal: games.count),
            Badge(id: "streak-3", title: String(localized: "Three Days Running"), detail: String(localized: "Play on 3 days in a row."),
                  progress: longest, goal: 3),
            Badge(id: "streak-7", title: String(localized: "Full Week"), detail: String(localized: "Play on 7 days in a row."),
                  progress: longest, goal: 7),
            Badge(id: "streak-30", title: String(localized: "Thirty Straight"), detail: String(localized: "Play on 30 days in a row."),
                  progress: longest, goal: 30),
            Badge(id: "rank-flame", title: String(localized: "Torchbearer"),
                  detail: String(localized: "Reach \(flame.title) (level \(flame.levels.lowerBound)) in any round."),
                  progress: topLevel >= flame.levels.lowerBound ? 1 : 0, goal: 1),
            Badge(id: "rank-zenith", title: String(localized: "Summit"),
                  detail: String(localized: "Reach \(zenith.title) (level \(zenith.levels.lowerBound)) in any round."),
                  progress: topLevel >= zenith.levels.lowerBound ? 1 : 0, goal: 1),
            Badge(id: "flame-every-area", title: String(localized: "Wildfire"),
                  detail: String(localized: "Reach \(flame.title) in a round of every area."),
                  progress: flameAreas.count, goal: areaCount),
            Badge(id: "rounds-100", title: String(localized: "Hundred Rounds"), detail: String(localized: "Finish 100 rounds."),
                  progress: rounds, goal: 100),
            Badge(id: "best-x3", title: String(localized: "Rising Tide"),
                  detail: String(localized: "Beat your best score in a game three rounds running."),
                  progress: bestRun, goal: 3),
            Badge(id: "spotless", title: String(localized: "Spotless"),
                  detail: String(localized: "Finish a round with 10 or more correct and no misses."),
                  progress: spotless, goal: 1),
        ]
    }
}

/// The catalog's played games, each with its rounds oldest first. Rounds of unknown games are dropped.
private func playsByGame(_ plays: [Play], games: [GameInfo]) -> [(GameInfo, [Play])] {
    var grouped: [String: [Play]] = [:]
    for p in plays.sorted(by: { $0.date < $1.date }) { grouped[p.gameID, default: []].append(p) }
    var out: [(GameInfo, [Play])] = []
    for game in games {
        if let gamePlays = grouped[game.id] { out.append((game, gamePlays)) }
    }
    return out
}
