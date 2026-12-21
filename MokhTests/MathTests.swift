import Testing
@testable import Mokh

/// Independent evaluator (split on the last + or −, else × and ÷ left to right), so the
/// generators' own `ArithOp.evaluate` is not used to check itself. nil if a division is not exact.
private func evalExact(_ nums: [Int], _ ops: [ArithOp]) -> Int? {
    if let i = ops.lastIndex(where: { $0 == .add || $0 == .sub }) {
        guard let l = evalExact(Array(nums[...i]), Array(ops[..<i])),
              let r = evalExact(Array(nums[(i + 1)...]), Array(ops[(i + 1)...])) else { return nil }
        return ops[i] == .add ? l + r : l - r
    }
    var acc = nums[0]
    for (op, n) in zip(ops, nums.dropFirst()) {
        if op == .mul {
            acc *= n
        } else {
            guard n != 0, acc % n == 0 else { return nil }
            acc /= n
        }
    }
    return acc
}

struct SumDropTests {
    @Test func answersAreRightAndNeverCollideOnScreen() {
        var rng = SeededRNG(seed: 11)
        for level in [1, 3, 5, 10, 13, 17, 20] {
            var onScreen: [Int] = []
            var dealt = 0
            var ops: Set<String> = []
            var biggest = 0
            for _ in 0..<300 {
                guard let p = SumDropLogic.problem(level: level, avoiding: onScreen, using: &rng) else { continue }
                dealt += 1
                ops.insert(p.op.symbol)
                biggest = max(biggest, p.a, p.b)
                let expected: Int? = switch p.op {
                case .add: p.a + p.b
                case .sub: p.a - p.b
                case .mul: p.a * p.b
                case .div: p.a % p.b == 0 ? p.a / p.b : nil
                }
                #expect(expected == p.answer)
                let s = String(p.answer)
                #expect(s.count <= 4, "answer must fit the 4-key entry")
                for other in onScreen.map(String.init) {
                    #expect(!other.hasPrefix(s) && !s.hasPrefix(other))
                }
                if !SumDropLogic.allowsNegative(level: level) { #expect(p.answer >= 0) }
                onScreen.append(p.answer)
                if onScreen.count > 4 { onScreen.removeFirst() }
            }
            #expect(dealt > 250)
            #expect(ops.count == 4, "every level mixes + - x and divide")
            // Numbers are multi-digit from level 1 and reach three digits by level 10.
            #expect(biggest >= 10)
            if level == 1 { #expect(biggest <= 45) }
            if level == 5 { #expect(biggest >= 50 && biggest <= 108) }
            if level >= 10 { #expect(biggest >= 100 && biggest <= 999) }
        }
        #expect(SumDropLogic.fallSeconds(level: 20) < SumDropLogic.fallSeconds(level: 1))
        #expect(SumDropLogic.spawnInterval(level: 20) < SumDropLogic.spawnInterval(level: 1))
    }
}

struct GreaterSideTests {
    private func value(_ e: GreaterSideLogic.Expr) -> Int? {
        switch e {
        case let .ops(n, o): evalExact(n, o)
        case let .fraction(n, d, x): n * x % d == 0 ? n * x / d : nil
        case let .percent(p, x): p * x % 100 == 0 ? p * x / 100 : nil
        }
    }

    @Test func answersMatchExactValues() {
        var rng = SeededRNG(seed: 21)
        for level in [1, 5, 7, 10, 15, 20] {
            var equal = 0
            var seenOps: Set<ArithOp> = []
            for _ in 0..<300 {
                let p = GreaterSideLogic.problem(level: level, using: &rng)
                guard let l = value(p.left), let r = value(p.right) else {
                    Issue.record("inexact expression \(p.left.text) / \(p.right.text)")
                    continue
                }
                let expected: GreaterSideLogic.Side = l > r ? .left : l < r ? .right : .equal
                #expect(p.answer == expected)
                #expect(p.left != p.right)
                for case let .ops(_, o) in [p.left, p.right] { o.forEach { seenOps.insert($0) } }
                #expect(p.allowsEqual == (level >= GreaterSideLogic.equalFromLevel))
                if !p.allowsEqual { #expect(expected != .equal) }
                if expected == .equal { equal += 1 }
                if level >= 15 {
                    let special = [p.left, p.right].contains {
                        if case .ops = $0 { return false } else { return true }
                    }
                    #expect(special)
                }
            }
            if level >= GreaterSideLogic.equalFromLevel { #expect(equal > 20 && equal < 120) }
            if level < 15 { #expect(seenOps.count == 4, "+ - x and divide all appear from level 1") }
        }
    }
}

struct MissingSignTests {
    @Test func exactlyOneOperatorSequenceFits() {
        var rng = SeededRNG(seed: 31)
        for level in [1, 5, 10, 12, 16, 20] {
            for _ in 0..<300 {
                let p = MissingSignLogic.problem(level: level, using: &rng)
                #expect(p.numbers.count == MissingSignLogic.blanks(level: level) + 1)
                #expect(p.result >= 0)
                var combos: [[ArithOp]] = [[]]
                for _ in 1..<p.numbers.count {
                    combos = combos.flatMap { c in ArithOp.allCases.map { c + [$0] } }
                }
                let fits = combos.filter { evalExact(p.numbers, $0) == p.result }
                #expect(fits == [p.answer])
            }
        }
    }
}

struct TargetTotalTests {
    /// Every sum some non-empty subset of `values` reaches.
    private func subsetSums(_ values: [Int]) -> Set<Int> {
        var sums: Set<Int> = []
        for v in values { sums.formUnion(sums.map { $0 + v } + [v]) }
        return sums
    }

    @Test func targetAlwaysComesFromARealSubset() {
        var rng = SeededRNG(seed: 41)
        for level in [1, 5, 10, 15, 20] {
            var logic = TargetTotalLogic()
            logic.deal(level: level, using: &rng)
            var strict = 0
            var negatives = 0
            for _ in 0..<200 {
                let values = logic.tiles.map(\.value)
                let cols = TargetTotalLogic.columns(level: level)
                #expect(values.count == cols * cols)
                #expect(logic.target > 0)
                #expect(subsetSums(values).contains(logic.target))
                #expect(logic.solution.reduce(0) { $0 + values[$1] } == logic.target)
                #expect(Set(logic.solution).count == logic.solution.count)
                #expect(logic.solution.count >= TargetTotalLogic.minTiles(level: level))
                let pairs = values.indices.flatMap { i in values.indices.filter { $0 > i }.map { values[i] + values[$0] } }
                let shortcut = values.contains(logic.target)
                    || (TargetTotalLogic.minTiles(level: level) >= 3 && pairs.contains(logic.target))
                if !shortcut { strict += 1 }
                negatives += values.filter { $0 < 0 }.count
                logic.replace(logic.solution, level: level, using: &rng)
            }
            #expect(strict >= 190)
            #expect((negatives > 0) == TargetTotalLogic.hasNegatives(level: level))
        }
    }

    @Test func boardGrowsWhenLevelCrossesSize() {
        var rng = SeededRNG(seed: 42)
        var logic = TargetTotalLogic()
        logic.deal(level: 10, using: &rng)
        #expect(logic.tiles.count == 16)
        logic.replace(logic.solution, level: 11, using: &rng)
        #expect(logic.tiles.count == 25)
    }
}
