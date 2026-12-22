import Testing
@testable import Mokh

struct RicochetTests {
    /// Independent simulation: walks (x, y) with a compass heading and names the exit as (side, index).
    private func exitPort(_ t: RicochetLogic.Trial) -> (port: Int, hits: Set<Int>) {
        let n = t.size
        let side = t.entry / n, i = t.entry % n
        // Start one step outside the board, heading inwards.
        var (x, y, heading): (Int, Int, Character) = switch side {
        case 0: (i, -1, "S")
        case 1: (n, i, "W")
        case 2: (i, n, "N")
        default: (-1, i, "E")
        }
        var hits = Set<Int>()
        for _ in 0..<1000 {
            switch heading {
            case "N": y -= 1
            case "S": y += 1
            case "E": x += 1
            default: x -= 1
            }
            if y < 0 { return (x, hits) }
            if x >= n { return (n + y, hits) }
            if y >= n { return (2 * n + x, hits) }
            if x < 0 { return (3 * n + y, hits) }
            switch t.walls[y * n + x] {
            case .slash?:
                hits.insert(y * n + x)
                heading = ["N": "E", "E": "N", "S": "W", "W": "S"][heading]!
            case .backslash?:
                hits.insert(y * n + x)
                heading = ["N": "W", "W": "N", "S": "E", "E": "S"][heading]!
            case nil: break
            }
        }
        Issue.record("ball never left the board")
        return (-1, hits)
    }

    private func check(_ t: RicochetLogic.Trial, level: Int) {
        let n = t.size
        #expect(n == RicochetLogic.size(level: level))
        #expect((4...7).contains(n))
        #expect(t.walls.count == RicochetLogic.wallCount(level: level))
        #expect((2...10).contains(t.walls.count))
        #expect(t.walls.keys.allSatisfy { (0..<n * n).contains($0) })
        #expect((0..<4 * n).contains(t.entry))
        #expect((0..<4 * n).contains(t.exit))
        let sim = exitPort(t)
        #expect(sim.port == t.exit)
        #expect(sim.hits == Set(t.hits))
        #expect(t.wallsHit >= RicochetLogic.minHits(level: level))
        #expect(t.path.allSatisfy { (0..<n * n).contains($0) })
    }

    @Test func trialsAreValidAndMatchAnIndependentSimulation() {
        var rng = SeededRNG(seed: 21)
        for level in [1, 2, 3, 5, 8, 10, 20] {
            for _ in 0..<300 { check(RicochetLogic.trial(level: level, using: &rng), level: level) }
            check(RicochetLogic.fallback(level: level, using: &rng), level: level)
        }
        #expect(RicochetLogic.minHits(level: 1) == 1)
        #expect(RicochetLogic.minHits(level: 2) == 2)
        #expect(RicochetLogic.minHits(level: 8) == 3)
        #expect(RicochetLogic.memorise(level: 20) < RicochetLogic.memorise(level: 1))
        #expect(!RicochetLogic.showsEntryEarly(level: 10))
    }
}
