import Foundation

/// The three global difficulties: bands over the 1...20 levels, one choice for every game.
/// Rounds still adapt, but only inside the band.
enum Difficulty: String, CaseIterable, Identifiable {
    case easy, medium, hard

    static let storageKey = "difficulty"
    /// Points the player had when they last turned a step up down (0 = never).
    static let dismissedKey = "difficulty.dismissedAt"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .easy: String(localized: "Easy", comment: "Difficulty")
        case .medium: String(localized: "Medium", comment: "Difficulty")
        case .hard: String(localized: "Hard", comment: "Difficulty")
        }
    }

    var symbol: String {
        switch self {
        case .easy: "leaf.fill"
        case .medium: "flame.fill"
        case .hard: "bolt.fill"
        }
    }

    var levels: ClosedRange<Int> {
        switch self {
        case .easy: 1...7
        case .medium: 6...14
        case .hard: 12...GameSession.maxLevel
        }
    }

    var next: Difficulty? {
        switch self {
        case .easy: .medium
        case .medium: .hard
        case .hard: nil
        }
    }

    /// Points on this difficulty at which Mokh suggests the next one; nil at the top.
    var target: Int? {
        switch self {
        case .easy: 600
        case .medium: 1500
        case .hard: nil
        }
    }

    /// The level a round starts at: the saved level, pulled into the band.
    func startLevel(saved: Int) -> Int { min(max(saved, levels.lowerBound), levels.upperBound) }

    /// Points for one round, 0...100: a tenth of its rating, so every game pays on the same scale.
    static func points(score: Int, refScore: Double) -> Int {
        Int((Stats.index(score: score, refScore: refScore) / 10).rounded())
    }

    /// Points earned on this difficulty across all games.
    func points(in plays: [Play], games: [GameInfo] = Catalog.all) -> Int {
        let ref = Dictionary(uniqueKeysWithValues: games.map { ($0.id, $0.refScore) })
        return plays.reduce(0) { sum, p in
            guard p.difficulty == self, let r = ref[p.gameID] else { return sum }
            return sum + Self.points(score: p.score, refScore: r)
        }
    }

    /// Whether to suggest the next difficulty. Turning it down buys quiet for half a target more points.
    func suggestsStepUp(points: Int, dismissedAt: Int) -> Bool {
        guard let target, points >= target else { return false }
        return dismissedAt == 0 || points >= dismissedAt + target / 2
    }

    /// First choice for a player who has never picked: from the mean saved level of their games.
    static func initial(savedLevels: [Int]) -> Difficulty {
        guard !savedLevels.isEmpty else { return .easy }
        let mean = Double(savedLevels.reduce(0, +)) / Double(savedLevels.count)
        return mean >= 12 ? .hard : mean >= 7 ? .medium : .easy
    }
}
