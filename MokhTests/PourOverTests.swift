import Testing
@testable import Mokh

struct PourOverTests {
    private typealias L = PourOverLogic

    /// Independent of `time(toReach:)`: steps the fill curve and counts the time spent in the band.
    private func sampledSecondsInBand(_ s: L.Stage, from base: Double) -> Double {
        let dt = 0.001
        var t = 0.0, inside = 0.0
        while true {
            let x = s.level(from: base, after: t)
            if x > s.hi { return inside }
            if x >= s.lo { inside += dt }
            t += dt
        }
    }

    @Test func cellCountPerLevel() {
        for level in 1...20 {
            let expected = level <= 3 ? 2 : level <= 8 ? 3 : level <= 14 ? 4 : 5
            #expect(L.cellCount(level: level) == expected)
        }
    }

    @Test func ordersAreFairAndInsideTheCell() {
        var rng = SeededRNG(seed: 7)
        for level in [1, 5, 10, 20] {
            var twoStage = 0, pulsed = 0
            for _ in 0..<300 {
                let o = L.makeOrder(level: level, using: &rng)
                #expect(o.level == level)
                #expect((0..<L.toneCount).contains(o.tone))
                #expect(o.stages.count == 1 || o.stages.count == 2)
                if level < 7 { #expect(o.stages.count == 1) }
                if o.stages.count == 2 {
                    twoStage += 1
                    #expect(o.stages[1].lo > o.stages[0].hi)
                }
                let bases = [[0.0], [o.stages[0].lo, o.stages[0].hi]]
                for (k, s) in o.stages.enumerated() {
                    #expect(s.lo > 0 && s.lo < s.hi)
                    #expect(s.hi <= L.bandTop && 1 - s.hi >= 0.1)
                    #expect(abs((s.hi - s.lo) - L.bandWidth(level: level)) < 1e-9)
                    #expect(s.speed > 0 && s.speed <= L.maxSpeed(level: level) + 1e-12)
                    if s.pulse != nil { pulsed += 1 }
                    if level < 12 { #expect(s.pulse == nil) }
                    for base in bases[k] {
                        let w = s.secondsInBand(from: base)
                        #expect(w >= L.minWindow)
                        #expect(abs(w - sampledSecondsInBand(s, from: base)) < 0.01)
                        // The charge still reaches the top, so a missed cell overloads.
                        #expect(s.time(toReach: 1, from: base) > s.time(toReach: s.hi, from: base))
                    }
                }
            }
            if level >= 10 { #expect(twoStage > 60) }
            if level == 20 { #expect(pulsed > 80) }
        }
        #expect(abs(L.bandWidth(level: 1) - 0.18) < 1e-9)
        #expect(abs(L.bandWidth(level: 20) - 0.07) < 1e-9)
        #expect(L.bandWidth(level: 20) / L.maxSpeed(level: 20) >= L.minWindow - 1e-12)
        #expect(L.speed(level: 20) > L.speed(level: 1))
    }

    @Test func pulsedTimingInvertsTheFillCurve() {
        let s = L.Stage(lo: 0.4, hi: 0.5, speed: 0.2, pulse: L.Pulse(on: 0.6, off: 0.4, phase: 0.75))
        for x in stride(from: 0.05, through: 1.0, by: 0.05) {
            let t = s.time(toReach: x, from: 0)
            #expect(abs(s.level(from: 0, after: t) - x) < 1e-9)
            #expect(s.level(from: 0, after: t - 0.01) < x)
        }
    }

    @Test func judgingAtTheBandEdges() {
        let s = L.Stage(lo: 0.4, hi: 0.52, speed: 0.15, pulse: nil)
        #expect(L.judge(0.4, in: s) == .served)
        #expect(L.judge(0.46, in: s) == .served)
        #expect(L.judge(0.52, in: s) == .served)
        #expect(L.judge(0.4 - 1e-9, in: s) == .tooEarly)
        #expect(L.judge(0, in: s) == .tooEarly)
        #expect(L.judge(0.52 + 1e-9, in: s) == .overflow)
        #expect(L.judge(1, in: s) == .overflow)
        #expect(L.points(level: 5, stages: 2) == 100)
    }

    @Test func startsAreStaggered() {
        var rng = SeededRNG(seed: 3)
        for level in [1, 5, 10, 20] {
            for _ in 0..<300 {
                let o = L.makeOrder(level: level, using: &rng)
                let others = (0..<L.cellCount(level: level) - 1).map { _ in Double.random(in: 0...8, using: &rng) }
                let earliest = Double.random(in: 0...3, using: &rng)
                let start = L.startTime(for: o, earliest: earliest, avoiding: others)
                let entry = start + o.stages[0].time(toReach: o.stages[0].lo, from: 0)
                #expect(start >= earliest)
                #expect(others.allSatisfy { abs(entry - $0) >= L.entrySeparation })
            }
        }
    }
}
