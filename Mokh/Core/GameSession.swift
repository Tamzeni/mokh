import SwiftUI

/// One round of one game: clock, score, adaptive level. Games only call
/// `correct()`, `wrong()`, `sleep(_:)` and read `level` / `isRunning`.
@MainActor @Observable
final class GameSession: Identifiable {
    enum Phase { case ready, running, paused, over }

    struct Feedback: Equatable {
        let id: Int
        let isCorrect: Bool
    }

    /// Nonisolated so `Stats` (not on the main actor) can read it.
    nonisolated static let maxLevel = 20
    /// Consecutive correct answers needed to climb one level (3-up / 1-down staircase).
    static let upAfter = 3

    let duration: TimeInterval
    let isPractice: Bool
    /// The levels this round may use (the chosen difficulty's band).
    let band: ClosedRange<Int>

    private(set) var phase: Phase = .ready
    private(set) var elapsed: TimeInterval = 0
    private(set) var score = 0
    private(set) var level: Int
    private(set) var peakLevel: Int
    private(set) var streak = 0
    private(set) var bestStreak = 0
    private(set) var correctCount = 0
    private(set) var wrongCount = 0
    private(set) var feedback: Feedback?

    private var run = 0
    private var clock: Task<Void, Never>?

    init(duration: TimeInterval = 60, startLevel: Int = 1, isPractice: Bool = false,
         band: ClosedRange<Int> = 1...GameSession.maxLevel) {
        self.duration = duration
        self.isPractice = isPractice
        self.band = band
        let l = min(max(startLevel, band.lowerBound), band.upperBound)
        level = l
        peakLevel = l
    }

    var isRunning: Bool { phase == .running }
    var isOver: Bool { phase == .over }
    var timeRemaining: TimeInterval { max(0, duration - elapsed) }
    var progress: Double { duration > 0 ? min(1, elapsed / duration) : 1 }
    var accuracy: Double {
        let n = correctCount + wrongCount
        return n == 0 ? 0 : Double(correctCount) / Double(n)
    }

    // MARK: Lifecycle

    func start() {
        guard phase == .ready else { return }
        phase = .running
        clock = Task { [weak self] in
            var last = ContinuousClock.now
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(33))
                guard let self else { return }
                let now = ContinuousClock.now
                let dt = now - last
                last = now
                self.advance(by: Double(dt.components.seconds) + Double(dt.components.attoseconds) / 1e18)
                if self.phase == .over { return }
            }
        }
    }

    func pause() { if phase == .running { phase = .paused } }
    func resume() { if phase == .paused { phase = .running } }

    func finish() {
        guard phase != .over else { return }
        phase = .over
        clock?.cancel()
    }

    /// Moves the game clock. Called by the internal timer; tests call it directly.
    func advance(by dt: TimeInterval) {
        guard phase == .running else { return }
        elapsed += dt
        if elapsed >= duration { finish() }
    }

    // MARK: Scoring

    /// A correct answer. Default points are 10 x current level.
    func correct(points: Int? = nil) {
        guard phase == .running else { return }
        score += points ?? 10 * level
        correctCount += 1
        streak += 1
        bestStreak = max(bestStreak, streak)
        run += 1
        if run >= Self.upAfter {
            run = 0
            level = min(level + 1, band.upperBound)
            peakLevel = max(peakLevel, level)
        }
        flash(true)
    }

    /// A wrong answer or a miss: drops one level, breaks the streak.
    func wrong() {
        guard phase == .running else { return }
        wrongCount += 1
        streak = 0
        run = 0
        level = max(level - 1, band.lowerBound)
        flash(false)
    }

    private func flash(_ ok: Bool) {
        feedback = Feedback(id: (feedback?.id ?? 0) + 1, isCorrect: ok)
    }

    // MARK: Timing helper for games

    /// Waits `seconds` of game time (paused time does not count).
    /// Returns false if the round ended or the task was cancelled: the caller should stop.
    func sleep(_ seconds: TimeInterval) async -> Bool {
        let target = elapsed + seconds
        while elapsed < target {
            if phase == .over || Task.isCancelled { return false }
            try? await Task.sleep(for: .milliseconds(16))
        }
        return phase != .over && !Task.isCancelled
    }
}
