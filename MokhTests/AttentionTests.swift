import Testing
import Foundation
@testable import Mokh

private let levels = [1, 5, 10, 20]

struct CenterArrowTests {
    @Test func centreArrowIsTheOneAnswer() {
        var rng = SeededRNG(seed: 11)
        for level in levels {
            var incongruent = 0
            for _ in 0..<300 {
                let t = CenterArrowLogic.make(level: level, using: &rng)
                let centre = t.arrows.filter { $0.x == 0 && $0.y == 0 }
                #expect(centre.count == 1)
                #expect(centre.first?.direction == t.answer)
                #expect(Set(t.arrows.map { "\($0.x),\($0.y)" }).count == t.arrows.count)
                #expect(t.arrows.count == CenterArrowLogic.slots(level: level).count)
                let allowed = CenterArrowLogic.directions(level: level)
                #expect(t.arrows.allSatisfy { allowed.contains($0.direction) })
                #expect(abs(t.offset.x) <= 1 && abs(t.offset.y) <= 1)
                if !CenterArrowLogic.movesAround(level: level) { #expect(t.offset == .zero) }
                if level <= 2 { #expect(t.arrows.allSatisfy { $0.direction == t.answer }) }
                if t.arrows.contains(where: { $0.direction != t.answer }) { incongruent += 1 }
            }
            if level > 2 { #expect(incongruent > 90 && incongruent < 210) }
        }
        #expect(CenterArrowLogic.directions(level: 5).count == 2)
        #expect(CenterArrowLogic.directions(level: 6).count == 4)
        #expect(CenterArrowLogic.deadline(level: 1) > CenterArrowLogic.deadline(level: 10))
        #expect(CenterArrowLogic.deadline(level: 10) > CenterArrowLogic.deadline(level: 20))
        #expect(CenterArrowLogic.slots(level: 1).count == 5)
        #expect(CenterArrowLogic.slots(level: 10).count == 9)
        #expect(CenterArrowLogic.slots(level: 20).count == 25)
    }
}

struct OddOneTests {
    @Test func exactlyOneItemDiffers() {
        var rng = SeededRNG(seed: 21)
        for level in levels {
            for _ in 0..<300 {
                let t = OddOneLogic.make(level: level, using: &rng)
                let n = OddOneLogic.count(level: level)
                #expect(t.items.count == n)
                #expect(t.odd >= 0 && t.odd < n)
                // The odd item is unique; every other kind of item appears at least twice.
                #expect(t.items.filter { $0 == t.items[t.odd] }.count == 1)
                for (i, item) in t.items.enumerated() where i != t.odd {
                    #expect(t.items.filter { $0 == item }.count >= 2)
                }
                let kinds = Set(t.items.enumerated().filter { $0.offset != t.odd }.map { "\($0.element)" })
                #expect(kinds.count == (t.kind == .conjunction ? 2 : 1))
                #expect(t.cells.count == n && Set(t.cells).count == n)
                #expect(t.cells.allSatisfy { $0 >= 0 && $0 < t.columns * t.rows })
                #expect(t.items.allSatisfy { OddOneLogic.shapes.indices.contains($0.shape) })
                if t.kind == .conjunction {
                    let odd = t.items[t.odd]
                    // Each distractor shares exactly one feature with the target.
                    for (i, item) in t.items.enumerated() where i != t.odd {
                        #expect((item.shape == odd.shape) != (item.hue == odd.hue))
                    }
                }
            }
        }
        #expect(OddOneLogic.count(level: 1) == 6)
        #expect(OddOneLogic.count(level: 20) == 40)
    }

    @Test func colorSafeRoundsNeverHangOnAShade() {
        var rng = SeededRNG(seed: 22)
        for level in levels {
            for _ in 0..<50 {
                let t = OddOneLogic.make(level: level, colorSafe: true, using: &rng)
                #expect(t.kind != .color)
                if t.kind == .conjunction { #expect(Set(t.items.map(\.hue)) == [0.58, 0.13]) }
            }
        }
    }
}

struct HoldFireTests {
    @Test func goMatchesTheRule() {
        var rng = SeededRNG(seed: 31)
        for level in levels {
            var logic = HoldFireLogic()
            var go = 0, changes = 0, lookalikes = 0
            var last: HoldFireLogic.Rule?
            for _ in 0..<400 {
                let t = logic.next(level: level, using: &rng)
                #expect(t.isGo == !t.rule.isNoGo(t.item))
                #expect(t.rule.isConjunction == HoldFireLogic.conjunction(level: level))
                #expect(t.ruleChanged == (last != nil && last != t.rule))
                #expect(!t.rule.text.isEmpty)
                if t.ruleChanged { changes += 1 }
                if t.isGo {
                    go += 1
                    let noGo = HoldFireLogic.noGoItem(for: t.rule, using: &rng)
                    if t.item.shape == noGo.shape || t.item.color == noGo.color
                        || HoldFireLogic.lookalikeColor[noGo.color] == t.item.color
                        || HoldFireLogic.lookalikeShape[noGo.shape] == t.item.shape { lookalikes += 1 }
                }
                last = t.rule
            }
            #expect(go > 260 && go < 340)
            if HoldFireLogic.switching(level: level) { #expect(changes > 15) } else { #expect(changes == 0) }
            if level == 20 { #expect(lookalikes > 100) }
        }
    }

    @Test func climbingToConjunctionAnnouncesANewRule() {
        var rng = SeededRNG(seed: 32)
        var logic = HoldFireLogic()
        #expect(!logic.next(level: 1, using: &rng).ruleChanged)
        let t = logic.next(level: 7, using: &rng)
        #expect(t.ruleChanged && t.rule.isConjunction)
        #expect(HoldFireLogic.window(level: 1) == 1.1)
        #expect(abs(HoldFireLogic.window(level: 20) - 0.45) < 0.001)
    }
}

struct TrackerTests {
    @Test func targetsAndMotionStayValid() {
        var rng = SeededRNG(seed: 41)
        let size = CGSize(width: 361, height: 560)
        let r = TrackerLogic.radius
        for level in levels {
            for _ in 0..<100 {
                let t = TrackerLogic.make(level: level, size: size, using: &rng)
                let n = TrackerLogic.dotCount(level: level)
                #expect(t.dots.count == n)
                #expect(t.targets.count == TrackerLogic.targetCount(level: level))
                #expect(t.targets.allSatisfy { $0 >= 0 && $0 < n })
                #expect(t.duration >= TrackerLogic.trackTime(level: level))
                #expect(TrackerLogic.separated(t.positions(at: 0)))
                #expect(TrackerLogic.separated(t.positions(at: t.duration)))
                for time in stride(from: 0.0, through: t.duration, by: 0.37) {
                    for p in t.positions(at: time) {
                        #expect(p.x >= r - 0.001 && p.x <= size.width - r + 0.001)
                        #expect(p.y >= r - 0.001 && p.y <= size.height - r + 0.001)
                    }
                }
            }
        }
        #expect(TrackerLogic.targetCount(level: 1) == 2 && TrackerLogic.targetCount(level: 20) == 5)
        #expect(TrackerLogic.dotCount(level: 1) == 6 && TrackerLogic.dotCount(level: 20) == 12)
    }

    @Test func dotsBounceOffWalls() {
        #expect(TrackerLogic.bounce(100, within: 200) == 100)
        #expect(abs(TrackerLogic.bounce(200, within: 200) - 168) < 0.001) // 16 past the far wall at 184
        #expect(abs(TrackerLogic.bounce(-10, within: 200) - 42) < 0.001)  // 26 past the near wall at 16
    }
}
