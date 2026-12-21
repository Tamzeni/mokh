import Testing
@testable import Mokh

struct CrossroadsTests {
    typealias Logic = CrossroadsLogic
    // The game area (393 x 648) minus the view's 8 pt inset, and the narrowest phone (375 wide).
    static let sizes = [(377.0, 632.0), (359.0, 600.0)]
    static let levels = [1, 5, 10, 20]

    struct Tally {
        var cleared = 0, collisions = 0, jams = 0, misses = 0
        var approaches: Set<Int> = []
        var overlaps = 0
        var priority: [Int: Logic.Car] = [:]
    }

    /// Holds the vertical road while a horizontal car is near or inside the junction, else releases
    /// it; holds the horizontal road only while a vertical car is inside the junction.
    static func referencePolicy(_ l: inout Logic) {
        let window = 0.4
        let hBusy = l.cars.contains { c in
            Logic.isHorizontal(c.approach) && !l.hasCleared(c)
                && (l.isCommitted(c) || (l.stopLine(c.approach) - c.s) / c.speed < window)
        }
        let vInBox = l.cars.contains { c in
            !Logic.isHorizontal(c.approach) && l.isCommitted(c) && !l.hasCleared(c)
        }
        for a in 0..<4 { l.setHeld(a, Logic.isHorizontal(a) ? vInBox : hBusy) }
    }

    static func simulate(level: Int, seed: UInt64, size: (Double, Double) = sizes[0], seconds: Double = 60,
                         policy: (inout Logic) -> Void) -> Tally {
        var rng = SeededRNG(seed: seed)
        var l = Logic(width: size.0, height: size.1)
        var tally = Tally()
        var t = 0.0
        while t < seconds {
            t += 1.0 / 30
            policy(&l)
            for e in l.step(to: t, level: level, using: &rng) {
                switch e {
                case .cleared: tally.cleared += 1
                case .collision: tally.collisions += 1
                case .jam: tally.jams += 1
                case .priorityMiss: tally.misses += 1
                }
            }
            var front: [Int: Logic.Car] = [:]
            for c in l.cars {
                tally.approaches.insert(c.approach)
                if c.isPriority { tally.priority[c.id] = c }
                if let lead = front[c.approach], c.s > lead.s - Logic.carLength - Logic.gap + 1e-9 { tally.overlaps += 1 }
                front[c.approach] = c
            }
        }
        return tally
    }

    @Test func approachCountFollowsLevel() {
        #expect(Logic.approachCount(level: 1) == 2 && Logic.approachCount(level: 4) == 2)
        #expect(Logic.approachCount(level: 5) == 3 && Logic.approachCount(level: 9) == 3)
        #expect(Logic.approachCount(level: 10) == 4 && Logic.approachCount(level: 20) == 4)
        for level in Self.levels {
            let tally = Self.simulate(level: level, seed: 7, policy: Self.referencePolicy)
            #expect(tally.approaches == Set(0..<Logic.approachCount(level: level)))
        }
    }

    @Test func queueHoldsAtLeastFourCars() {
        for size in Self.sizes {
            let l = Logic(width: size.0, height: size.1)
            for a in 0..<4 { #expect(l.queueCapacity(a) >= 4) }
        }
    }

    @Test func referencePolicyNeverCrashes() {
        for level in Self.levels {
            for size in Self.sizes {
                for seed: UInt64 in [1, 2, 3] {
                    let tally = Self.simulate(level: level, seed: seed, size: size, policy: Self.referencePolicy)
                    #expect(tally.collisions == 0, "level \(level) seed \(seed)")
                    #expect(tally.overlaps == 0)
                    #expect(tally.cleared > 10)
                    if level == 1 { #expect(tally.jams == 0, "seed \(seed)") }
                }
            }
        }
    }

    @Test func allGoCrashesAndAllHoldJams() {
        let go = Self.simulate(level: 10, seed: 4) { _ in }
        #expect(go.collisions > 0)
        #expect(go.overlaps == 0)
        let hold = Self.simulate(level: 1, seed: 4) { l in for a in 0..<4 { l.setHeld(a, true) } }
        #expect(hold.jams > 0)
        #expect(hold.cleared == 0)
        #expect(hold.overlaps == 0)
    }

    @Test func priorityVehiclesKeepTheirDistance() {
        for level in Self.levels {
            let tally = Self.simulate(level: level, seed: 9, seconds: 180, policy: Self.referencePolicy)
            let cars = Array(tally.priority.values)
            if level < 11 { #expect(cars.isEmpty) } else { #expect(cars.count > 5) }
            for a in cars {
                for b in cars where a.approach % 2 != b.approach % 2 {
                    #expect(abs(a.arrival - b.arrival) >= Logic.priorityWindow)
                }
            }
        }
    }

    @Test func heldPriorityVehicleIsAMiss() {
        var found = false
        for seed: UInt64 in 1...10 where !found {
            let tally = Self.simulate(level: 15, seed: seed, seconds: 30) { l in for a in 0..<4 { l.setHeld(a, true) } }
            found = !tally.priority.isEmpty && tally.misses > 0
        }
        #expect(found)
    }
}
