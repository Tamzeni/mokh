import Testing
@testable import Mokh

private let levels = [1, 5, 10, 20]

struct InkClashTests {
    @Test func answerFollowsTheCue() {
        var rng = SeededRNG(seed: 11)
        for level in levels {
            var incongruent = 0, wordCues = 0
            for _ in 0..<300 {
                let t = InkClashLogic.trial(level: level, using: &rng)
                #expect(t.options.count == InkClashLogic.colorCount(level: level))
                #expect(Set(t.options).count == t.options.count)
                #expect(t.options.allSatisfy { (0..<Theme.palette.count).contains($0) })
                #expect(t.options.contains(t.word) && t.options.contains(t.ink))
                #expect(t.answer == (t.cue == .ink ? t.ink : t.word))
                #expect(t.options.filter { $0 == t.answer }.count == 1)
                if t.word != t.ink { incongruent += 1 }
                if t.cue == .word { wordCues += 1 }
            }
            if level <= 3 { #expect(incongruent < 150) } else { #expect(incongruent > 180) }
            if InkClashLogic.cueSwitches(level: level) { #expect(wordCues > 100 && wordCues < 200) } else { #expect(wordCues == 0) }
        }
    }
}

struct RuleFlipTests {
    @Test func answerIsTheTruthOfTheShownRule() {
        var rng = SeededRNG(seed: 21)
        for level in levels {
            var logic = RuleFlipLogic()
            var seen = Set<String>(), yes = 0
            for _ in 0..<300 {
                let t = logic.next(level: level, using: &rng)
                #expect(RuleFlipLogic.digits.contains(t.digit) && t.digit != 5)
                #expect(RuleFlipLogic.rules(level: level).contains(t.rule))
                let truth = switch t.rule {
                case .even: t.digit % 2 == 0
                case .high: t.digit > 5
                case .triple: [3, 6, 9].contains(t.digit)
                }
                #expect(t.answer == truth)
                seen.insert(t.rule.question)
                if t.answer { yes += 1 }
            }
            #expect(seen.count == RuleFlipLogic.rules(level: level).count)
            #expect(yes > 90 && yes < 210)
        }
    }

    @Test func lowLevelsComeInBlocks() {
        var rng = SeededRNG(seed: 22)
        var logic = RuleFlipLogic()
        let rules = (0..<40).map { _ in logic.next(level: 1, using: &rng).rule }
        for b in 0..<5 {
            let block = rules[(b * 8)..<(b * 8 + 8)]
            #expect(Set(block.map(\.question)).count == 1)
            if b > 0 { #expect(rules[b * 8] != rules[b * 8 - 1]) }
        }
    }

    @Test func deadlineShrinks() {
        #expect(RuleFlipLogic.deadline(level: 1) > RuleFlipLogic.deadline(level: 10))
        #expect(RuleFlipLogic.deadline(level: 10) > RuleFlipLogic.deadline(level: 20))
        #expect(RuleFlipLogic.deadline(level: 20) >= 1.4)
    }
}

struct ShapeShiftTests {
    @Test func everyCardIsUnambiguous() {
        var rng = SeededRNG(seed: 31)
        for level in levels {
            var logic = ShapeShiftLogic(level: level, using: &rng)
            for _ in 0..<300 {
                let n = ShapeShiftLogic.pileCount(level: level)
                #expect(logic.piles.count == n)
                for rule in ShapeShiftLogic.Rule.allCases {
                    #expect(Set(logic.piles.map { $0.value(rule) }).count == n)
                    #expect(logic.piles.filter { $0.value(rule) == logic.card.value(rule) }.count == 1)
                }
                let matches = Set(ShapeShiftLogic.Rule.allCases.map { logic.pileIndex(matching: $0) })
                #expect(matches.count == 3)
                #expect(logic.card.count >= 1 && logic.card.count <= n)
                #expect(logic.piles[logic.answer].value(logic.rule) == logic.card.value(logic.rule))
                _ = logic.sort(pile: Int.random(in: 0..<n, using: &rng), level: level, using: &rng)
            }
        }
    }

    @Test func ruleChangesAndFreeMissesAreExact() {
        var rng = SeededRNG(seed: 32)
        for level in levels {
            var logic = ShapeShiftLogic(level: level, using: &rng)
            // A player who sticks with a belief until it fails, then guesses another rule.
            var belief = ShapeShiftLogic.Rule.shape
            var changedOnLastSort = false
            var changes = 0, neutral = 0, rightRun = 0
            for i in 0..<400 {
                let before = logic.rule, target = logic.runTarget
                #expect(ShapeShiftLogic.runRange(level: level).contains(target))
                let r = logic.sort(pile: logic.pileIndex(matching: belief), level: level, using: &rng)
                #expect(r.isRight == (belief == before))
                #expect(r.scored == !(i == 0 || (changedOnLastSort && !r.isRight)))
                if !r.scored { neutral += 1 }
                rightRun = r.isRight ? rightRun + 1 : 0
                changedOnLastSort = logic.rule != before
                if changedOnLastSort {
                    changes += 1
                    #expect(rightRun == target)
                    rightRun = 0
                }
                if !r.isRight { belief = ShapeShiftLogic.Rule.allCases.filter { $0 != belief }.randomElement(using: &rng)! }
            }
            #expect(changes > 20)
            #expect(neutral == changes + 1 || neutral == changes)
        }
    }
}

struct OppositeDayTests {
    @Test func answerMatchesTheCue() {
        var rng = SeededRNG(seed: 41)
        for level in levels {
            let dirs = OppositeDayLogic.directions(level: level)
            var cues = Set<String>()
            for _ in 0..<300 {
                let t = OppositeDayLogic.trial(level: level, using: &rng)
                #expect(dirs.contains(t.dir) && dirs.contains(t.answer))
                #expect((t.position != nil) == OppositeDayLogic.offCentre(level: level))
                if let p = t.position { #expect(dirs.contains(p)) }
                switch t.cue {
                case .follow: #expect(t.answer == t.dir)
                case .opposite: #expect(t.answer.rawValue == (t.dir.rawValue + 2) % 4)
                case .place:
                    #expect(t.position != nil && t.position != t.dir)
                    #expect(t.answer == t.position)
                }
                cues.insert("\(t.cue)")
            }
            #expect(cues.count == OppositeDayLogic.cues(level: level).count)
        }
        #expect(OppositeDayLogic.directions(level: 1) == [.left, .right])
        #expect(OppositeDayLogic.deadline(level: 20) < OppositeDayLogic.deadline(level: 1))
    }
}
