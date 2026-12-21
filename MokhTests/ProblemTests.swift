import Testing
@testable import Mokh

private let levels = [1, 5, 10, 20]

struct SequenceLabTests {
    /// Next term from the visible terms alone, by the family's recurrence.
    private func next(_ t: [Int], _ f: SequenceLabLogic.Family) -> Int {
        let n = t.count
        switch f {
        case .add, .subtract: return t[n - 1] + (t[1] - t[0])
        case .multiply: return t[n - 1] * (t[1] / t[0])
        case .alternate: return t[n - 1] + (t[n - 2] - t[n - 3])
        case .growing, .squares, .triangular: return t[n - 1] + 2 * (t[n - 1] - t[n - 2]) - (t[n - 2] - t[n - 3])
        case .fibonacci: return t[n - 1] + t[n - 2]
        case .interleaved: return t[n - 2] + (t[n - 2] - t[n - 4])
        }
    }

    private func shortestPrefix(_ f: SequenceLabLogic.Family) -> Int {
        switch f {
        case .add, .subtract, .multiply, .fibonacci: 2
        case .alternate, .growing, .squares, .triangular: 3
        case .interleaved: 4
        }
    }

    @Test func answerContinuesTheRuleAndOptionsAreClean() {
        var rng = SeededRNG(seed: 11)
        var seenAtTop = Set<String>()
        for level in levels {
            for _ in 0..<300 {
                let p = SequenceLabLogic.puzzle(level: level, using: &rng)
                let t = p.terms
                #expect((4...6).contains(t.count))
                #expect(SequenceLabLogic.families(level: level).contains(p.family))
                for i in shortestPrefix(p.family)..<t.count {
                    #expect(next(Array(t[..<i]), p.family) == t[i], "rule breaks inside \(t)")
                }
                let ans = next(t, p.family)
                #expect(p.options.count == 4)
                #expect(Set(p.options).count == 4)
                #expect(p.options[p.answer] == ans)
                #expect(p.options.filter { $0 == ans }.count == 1)
                #expect((t + p.options).allSatisfy { abs($0) < 1000 })
                if level == 20 { seenAtTop.insert("\(p.family)") }
            }
        }
        #expect(seenAtTop.count == SequenceLabLogic.Family.allCases.count)
    }
}

struct ScaleSenseTests {
    @Test func scalesTellTheTruthAndForceOneAnswer() {
        var rng = SeededRNG(seed: 12)
        for level in levels {
            for _ in 0..<150 {
                let p = ScaleSenseLogic.puzzle(level: level, using: &rng)
                let k = p.weights.count
                #expect(k == ScaleSenseLogic.shapeCount(level: level))
                #expect(p.scales.count == k - 1)
                #expect(Set(p.symbols).count == k)
                if level < 5 { #expect(p.askHeaviest) }
                let perPan = ScaleSenseLogic.maxPerPan(level: level)
                if perPan > 1 { #expect(p.scales.contains { $0.left.count + $0.right.count >= 3 }) }
                for s in p.scales {
                    #expect(Set(s.left).isDisjoint(with: s.right))
                    #expect(!s.left.isEmpty && !s.right.isEmpty && s.left.count <= perPan && s.right.count <= perPan)
                    let l = s.left.map { p.weights[$0] }.reduce(0, +), r = s.right.map { p.weights[$0] }.reduce(0, +)
                    #expect(s.tilt == (l > r ? 1 : l < r ? -1 : 0))
                }
                // Every weighting 1...9 that agrees with the scales must single out the same shape.
                var picks = Set<Int>()
                var tie = false
                var total = 1
                for _ in 0..<k { total *= 9 }
                for code in 0..<total {
                    var c = code, w: [Int] = []
                    for _ in 0..<k {
                        w.append(c % 9 + 1)
                        c /= 9
                    }
                    let agrees = p.scales.allSatisfy { s in
                        let d = s.left.map { w[$0] }.reduce(0, +) - s.right.map { w[$0] }.reduce(0, +)
                        return (d > 0 ? 1 : d < 0 ? -1 : 0) == s.tilt
                    }
                    guard agrees else { continue }
                    let target = p.askHeaviest ? w.max()! : w.min()!
                    let at = w.indices.filter { w[$0] == target }
                    if at.count == 1 { picks.insert(at[0]) } else { tie = true }
                }
                #expect(!tie)
                #expect(picks == [p.answer])
            }
        }
    }
}

struct SpinMatchTests {
    private typealias C = SpinMatchLogic.Cell

    private func norm(_ c: [C]) -> Set<C> {
        let mx = c.map(\.x).min()!, my = c.map(\.y).min()!
        return Set(c.map { C(x: $0.x - mx, y: $0.y - my) })
    }

    private func turns(_ c: [C]) -> [Set<C>] {
        var out: [Set<C>] = []
        var cur = c
        for _ in 0..<4 {
            out.append(norm(cur))
            cur = cur.map { C(x: $0.y, y: -$0.x) }
        }
        return out
    }

    private func connected(_ c: [C]) -> Bool {
        let all = Set(c)
        var seen: Set<C> = [c[0]], stack = [c[0]]
        while let p = stack.popLast() {
            for n in [C(x: p.x + 1, y: p.y), C(x: p.x - 1, y: p.y), C(x: p.x, y: p.y + 1), C(x: p.x, y: p.y - 1)]
            where all.contains(n) && !seen.contains(n) {
                seen.insert(n)
                stack.append(n)
            }
        }
        return seen == all
    }

    @Test func figuresAreChiralAndAnswerIsTheRealRelation() {
        var rng = SeededRNG(seed: 13)
        for level in levels {
            var mirroredCount = 0
            for _ in 0..<300 {
                let p = SpinMatchLogic.puzzle(level: level, using: &rng)
                let mirror = p.left.map { C(x: -$0.x, y: $0.y) }
                #expect(Set(p.left).count == SpinMatchLogic.cellCount(level: level))
                #expect(connected(p.left) && connected(p.right))
                #expect(!turns(p.left).contains(norm(mirror)), "figure is not chiral")
                #expect(turns(p.left).contains(norm(p.right)) == !p.mirrored)
                #expect(turns(mirror).contains(norm(p.right)) == p.mirrored)
                #expect(abs(p.tilt) <= 45)
                if level < 6 { #expect(p.tilt == 0) }
                if p.tilt == 0 && !p.mirrored { #expect(norm(p.right) != norm(p.left)) }
                if p.mirrored { mirroredCount += 1 }
            }
            #expect(mirroredCount > 100 && mirroredCount < 200)
        }
    }
}

struct PatternGridTests {
    /// True when the 9 values stay the same along every row, or down every column,
    /// or show each value once in every row and column.
    private func followsARule(_ v: [Int]) -> Bool {
        let rows = (0..<3).map { r in (0..<3).map { v[r * 3 + $0] } }
        let cols = (0..<3).map { c in (0..<3).map { v[$0 * 3 + c] } }
        return rows.allSatisfy { Set($0).count == 1 } || cols.allSatisfy { Set($0).count == 1 }
            || (rows + cols).allSatisfy { Set($0).count == 3 }
    }

    @Test func exactlyOneOptionCompletesTheGrid() {
        var rng = SeededRNG(seed: 14)
        for level in levels {
            for _ in 0..<300 {
                let p = PatternGridLogic.puzzle(level: level, using: &rng)
                let a = PatternGridLogic.attributeCount
                #expect(p.options.count == PatternGridLogic.optionCount(level: level))
                #expect(Set(p.options).count == p.options.count)
                #expect(Set(p.shapes).count == 3 && Set(p.colors).count == 3)
                let varying = (0..<a).filter { i in Set(p.grid.prefix(8).map { $0.attrs[i] }).count > 1 }
                #expect(varying.count == PatternGridLogic.varyingCount(level: level))
                let fits = p.options.indices.filter { o in
                    let full = Array(p.grid.prefix(8)) + [p.options[o]]
                    return (0..<a).allSatisfy { i in followsARule(full.map { $0.attrs[i] }) }
                }
                #expect(fits == [p.answer])
                let answer = p.options[p.answer]
                for (o, f) in p.options.enumerated() where o != p.answer {
                    let diff = (0..<a).filter { f.attrs[$0] != answer.attrs[$0] }
                    #expect((1...2).contains(diff.count))
                    if level >= 8 { #expect(diff.count == 1 && varying.contains(diff[0])) }
                }
            }
        }
    }
}
