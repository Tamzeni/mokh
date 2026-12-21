import Testing
@testable import Mokh

struct QuickSortTests {
    @Test func everyItemBelongsInExactlyOneBin() {
        var rng = SeededRNG(seed: 11)
        for level in [1, 5, 10, 20] {
            var logic = QuickSortLogic()
            var prev: QuickSortLogic.Rule?
            var left = 0, run = 0
            let ns = QuickSortLogic.shapeCount(level: level), nc = QuickSortLogic.colorCount(level: level)
            #expect(ns <= Theme.shapes.count && nc <= Theme.palette.count)
            for _ in 0..<400 {
                let t = logic.next(level: level, using: &rng)
                let r = t.rule
                #expect(QuickSortLogic.kinds(level: level).contains(r.kind))
                #expect(t.goesLeft == (r.matches(t.item) == r.matchOnLeft))
                #expect((0..<ns).contains(t.item.shape) && (0..<nc).contains(t.item.color))
                switch r.kind {
                case .shape: #expect(r.a != r.b && [r.a, r.b].contains(t.item.shape))
                case .color: #expect(r.a != r.b && [r.a, r.b].contains(t.item.color))
                case .either, .both: #expect((0..<nc).contains(r.a) && (0..<ns).contains(r.b))
                }
                if let prev { #expect(t.ruleChanged == (r != prev)) } else { #expect(!t.ruleChanged) }
                run = t.ruleChanged ? 1 : run + 1
                #expect(run <= (level >= 15 ? 5 : level >= 10 ? 7 : 12))
                if t.goesLeft { left += 1 }
                prev = r
            }
            #expect(left > 140 && left < 260)
        }
    }
}

struct FlashCountTests {
    @Test func countIsTruthfulAndOptionsAreUnique() {
        var rng = SeededRNG(seed: 21)
        let g = Double(FlashCountLogic.grid)
        for level in [1, 5, 10, 20] {
            for _ in 0..<300 {
                let t = FlashCountLogic.trial(level: level, using: &rng)
                #expect(t.dots.filter(\.isTarget).count == t.count)
                #expect(FlashCountLogic.countRange(level: level).contains(t.count))
                #expect(t.distractors <= FlashCountLogic.maxDistractors(level: level))
                #expect((level >= 8) == (t.distractors > 0))
                #expect(t.options.count == 4 && Set(t.options).count == 4)
                #expect(t.options.filter { $0 == t.count }.count == 1)
                #expect(t.options.allSatisfy { $0 >= 1 })
                #expect(t.exposure >= 0.25 - 1e-9 && t.exposure <= 0.9 + 1e-9)
                // Dots are half a cell wide: centres must be over half a cell apart on some axis.
                var apart = true
                for (i, a) in t.dots.enumerated() {
                    if a.x <= 0 || a.x >= 1 || a.y <= 0 || a.y >= 1 { apart = false }
                    for b in t.dots[(i + 1)...] where max(abs(a.x - b.x), abs(a.y - b.y)) * g <= 0.5 { apart = false }
                }
                #expect(apart)
            }
        }
        #expect(abs(FlashCountLogic.exposure(level: 1) - 0.9) < 1e-9)
        #expect(abs(FlashCountLogic.exposure(level: 20) - 0.25) < 1e-9)
    }
}

struct TapRushTests {
    @Test func boardsHaveUniqueOrderedLabelsAndNoOverlap() {
        var rng = SeededRNG(seed: 31)
        let cols = Double(TapRushLogic.cols), rows = Double(TapRushLogic.rows)
        let half = TapRushLogic.tileFraction / 2
        for level in [1, 5, 10, 20] {
            for _ in 0..<300 {
                let b = TapRushLogic.board(level: level, using: &rng)
                let n = TapRushLogic.tileCount(level: level)
                #expect((4...12).contains(n) && b.tiles.count == n && b.level == level)
                #expect(TapRushLogic.modes(level: level).contains(b.mode))
                #expect(b.tiles.map(\.label) == TapRushLogic.labels(mode: b.mode, count: n))
                #expect(Set(b.tiles.map(\.label)).count == n)
                var ok = true
                for (i, a) in b.tiles.enumerated() {
                    if a.x * cols < half || (1 - a.x) * cols < half || a.y * rows < half || (1 - a.y) * rows < half { ok = false }
                    for c in b.tiles[(i + 1)...]
                    where max(abs(a.x - c.x) * cols, abs(a.y - c.y) * rows) <= TapRushLogic.tileFraction { ok = false }
                }
                #expect(ok)
            }
        }
        #expect(TapRushLogic.labels(mode: .mixed, count: 5) == ["1", "A", "2", "B", "3"])
        #expect(TapRushLogic.labels(mode: .down, count: 3) == ["3", "2", "1"])
        #expect(TapRushLogic.points(tiles: 12, level: 20) > TapRushLogic.points(tiles: 4, level: 1))
    }
}
