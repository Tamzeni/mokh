import Testing
@testable import Mokh

struct GridRecallTests {
    @Test func patternsHaveExactlyKDistinctInBoundsTiles() {
        var rng = SeededRNG(seed: 11)
        for level in [1, 5, 10, 20] {
            let k = GridRecallLogic.tileCount(level: level)
            for _ in 0..<300 {
                let t = GridRecallLogic.trial(level: level, using: &rng)
                #expect(t.tiles.count == k)
                #expect((3...6).contains(t.size))
                #expect(t.tiles.allSatisfy { (0..<t.size * t.size).contains($0) })
                #expect(k * 2 <= t.size * t.size + 1)
                #expect(t.exposure >= 0.8)
            }
        }
        #expect(GridRecallLogic.tileCount(level: 1) == 3)
        #expect(GridRecallLogic.tileCount(level: 20) == 12)
        #expect(GridRecallLogic.size(level: 20) == 6)
    }
}

struct PathEchoTests {
    @Test func sequencesAreDistinctInBoundsAndTheRightLength() {
        var rng = SeededRNG(seed: 12)
        for level in [1, 5, 10, 20] {
            for _ in 0..<300 {
                let t = PathEchoLogic.trial(level: level, using: &rng)
                #expect(t.sequence.count == PathEchoLogic.length(level: level))
                #expect(Set(t.sequence).count == t.sequence.count)
                #expect(t.sequence.allSatisfy { (0..<t.columns * t.columns).contains($0) })
            }
        }
        #expect(PathEchoLogic.length(level: 1) == 3)
        #expect(PathEchoLogic.length(level: 20) == 11)
        #expect(PathEchoLogic.onTime(level: 20) < PathEchoLogic.onTime(level: 1))
    }
}

struct BackTrackTests {
    /// Replays the stream with its own history and checks every answer the logic gives.
    private func check(levels: [Int], seed: UInt64, strict: Bool = true) -> (answered: Int, matches: Int, lures: Int) {
        var rng = SeededRNG(seed: seed)
        var logic = BackTrackLogic()
        var seen: [Int] = []
        var n = 0, answered = 0, matches = 0, lures = 0
        for level in levels {
            let item = logic.next(level: level, using: &rng)
            #expect(item.n == BackTrackLogic.back(level: level))
            // After a level drop a repeat may reuse a symbol from the larger set.
            #expect(item.symbol < (strict ? BackTrackLogic.symbolCount(level: level) : 10))
            // Only a rise in N restarts the stream; after a drop the kept history is the reference.
            if item.n > n { seen = [] }
            n = item.n
            if seen.count < n {
                #expect(item.isMatch == nil)
            } else {
                let target = seen[seen.count - n]
                #expect(item.isMatch == (item.symbol == target))
                answered += 1
                if item.isMatch == true { matches += 1 }
                let near = [seen[seen.count - n + 1]] + (seen.count > n ? [seen[seen.count - n - 1]] : [])
                if item.symbol != target, near.contains(item.symbol) { lures += 1 }
            }
            seen.append(item.symbol)
        }
        return (answered, matches, lures)
    }

    @Test func answersAreTruthfulAndFirstNItemsNeedNoAnswer() {
        for (i, level) in [1, 5, 10, 20].enumerated() {
            let r = check(levels: Array(repeating: level, count: 400), seed: UInt64(i))
            #expect(r.answered == 400 - BackTrackLogic.back(level: level))
            #expect(r.matches > r.answered / 5 && r.matches < r.answered / 2)
            if level == 20 { #expect(r.lures > (r.answered - r.matches) * 2 / 5) }
        }
    }

    @Test func streamRestartsOnlyWhenNRises() {
        var rng = SeededRNG(seed: 99)
        let levels = (0..<400).map { _ in [6, 7, 8, 14, 15, 20].randomElement(using: &rng)! }
        _ = check(levels: levels, seed: 5, strict: false)
        #expect(BackTrackLogic.back(level: 7) == 2)
        #expect(BackTrackLogic.back(level: 8) == 3)
        #expect(BackTrackLogic.back(level: 15) == 4)
    }

    @Test func nDropKeepsTheStreamAndAnswersAtOnce() {
        // 4-back, drop to 3, drop to 2, rise to 3, drop to 2.
        let levels = Array(repeating: 20, count: 30) + Array(repeating: 10, count: 30) + Array(repeating: 5, count: 30)
            + Array(repeating: 10, count: 30) + Array(repeating: 5, count: 30)
        for seed: UInt64 in 0..<20 {
            let r = check(levels: levels, seed: seed, strict: false)
            // Memorise items: 4 at the start and 3 after the rise; none after either drop.
            #expect(r.answered == levels.count - 4 - 3)
        }
    }
}

struct PairVaultTests {
    @Test func everySymbolAppearsExactlyTwice() {
        var rng = SeededRNG(seed: 13)
        for level in [1, 5, 10, 20] {
            for _ in 0..<300 {
                let b = PairVaultLogic.deal(level: level, using: &rng)
                #expect(b.faces.count == 2 * PairVaultLogic.pairCount(level: level))
                let counts = Dictionary(b.faces.map { ($0, 1) }, uniquingKeysWith: +)
                #expect(counts.values.allSatisfy { $0 == 2 })
                #expect(b.faces.allSatisfy { (0..<Theme.shapes.count).contains($0) })
            }
        }
        #expect(PairVaultLogic.pairCount(level: 1) == 3)
        #expect(PairVaultLogic.pairCount(level: 20) == 10)
    }

    @Test func onlyMissesOnSeenCardsArePenalised() {
        var b = PairVaultLogic(faces: [0, 1, 1, 0])
        #expect(b.turn(0, 1) == .miss)
        #expect(b.turn(0, 2) == .memoryMiss)
        #expect(b.turn(0, 3) == .match)
        #expect(b.turn(1, 2) == .match)
        #expect(b.isCleared)
    }

    @Test func perfectMemoryClearsEveryBoardWithoutPenalty() {
        var rng = SeededRNG(seed: 14)
        for level in [1, 5, 10, 20] {
            for _ in 0..<100 {
                var b = PairVaultLogic.deal(level: level, using: &rng)
                var matches = 0
                while !b.isCleared {
                    let open = b.faces.indices.filter { !b.matched.contains($0) }
                    let known = open.filter { b.seen.contains($0) }
                    let faces = b.faces, seen = b.seen
                    let first: Int, second: Int
                    if let a = known.first(where: { a in known.contains { $0 != a && faces[$0] == faces[a] } }) {
                        first = a
                        second = known.first { $0 != a && faces[$0] == faces[a] }!
                    } else {
                        let a = open.first { !seen.contains($0) }!
                        first = a
                        second = known.first { faces[$0] == faces[a] } ?? open.first { $0 != a && !seen.contains($0) }!
                    }
                    let outcome = b.turn(first, second)
                    #expect(outcome != .memoryMiss)
                    if outcome == .match { matches += 1 }
                }
                #expect(matches == b.pairs)
            }
        }
    }
}
