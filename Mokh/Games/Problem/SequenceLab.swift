import SwiftUI

// Sequence Lab - problem solving. Paradigm: number series completion (inductive reasoning).

extension GameInfo {
    static let sequenceLab = GameInfo(
        id: "sequenceLab",
        name: String(localized: "Next in Line"),
        area: .problem,
        tagline: String(localized: "Spot the rule, pick the next number."),
        symbol: "chart.line.uptrend.xyaxis",
        howTo: [
            HowToStep(symbol: "list.number", title: String(localized: "Read the row"),
                      text: String(localized: "A row of numbers follows a hidden rule. The last one is missing.")),
            HowToStep(symbol: "questionmark.circle.fill", title: String(localized: "Pick what comes next"),
                      text: String(localized: "Crack the rule and tap the number that continues it.")),
            HowToStep(symbol: "function", title: String(localized: "Rules get trickier"),
                      text: String(localized: "Adding and multiplying come first. Later rows alternate, grow, square or weave two rows into one.")),
        ],
        // ~19 puzzles: 9 at ~2.5 s (L1-3) + 6 at ~3 s (L4-5) + 4 at ~4.5 s (L6-7) = 58.5 s; (3 x (1+...+6) + 7) x 30 = 2100
        refScore: 2100,
        makeView: { AnyView(SequenceLabView(session: $0)) }
    )
}

struct SequenceLabLogic {
    enum Family: CaseIterable {
        case add, subtract, multiply, alternate, growing, squares, triangular, fibonacci, interleaved
    }

    struct Puzzle {
        let family: Family
        let terms: [Int]
        let options: [Int]
        /// Index of the correct option.
        let answer: Int
    }

    static let limit = 1000

    static func families(level: Int) -> [Family] {
        var f: [Family] = [.add]
        if level >= 2 { f.append(.subtract) }
        if level >= 4 { f.append(.multiply) }
        if level >= 6 { f.append(.alternate) }
        if level >= 8 { f.append(.growing) }
        if level >= 10 { f += [.squares, .triangular] }
        if level >= 12 { f.append(.fibonacci) }
        if level >= 14 { f.append(.interleaved) }
        return f
    }

    static func puzzle<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Puzzle {
        let fams = families(level: level)
        while true {
            let family = fams.randomElement(using: &rng)!
            let seq = sequence(family, level: level, using: &rng)
            let terms = Array(seq.dropLast()), next = seq.last!
            // Rejects rows that another common rule would continue differently (e.g. 2, 3, 5, 8).
            guard seq.allSatisfy({ abs($0) < limit }), predictions(terms) == [next] else { continue }
            let options = ([next] + distractors(terms: terms, answer: next, using: &rng)).shuffled(using: &rng)
            guard options.count == 4 else { continue }
            return Puzzle(family: family, terms: terms, options: options, answer: options.firstIndex(of: next)!)
        }
    }

    /// The visible terms plus the hidden next term.
    static func sequence<R: RandomNumberGenerator>(_ family: Family, level: Int, using rng: inout R) -> [Int] {
        let easy = level < 6
        let n = easy ? 5 : Int.random(in: 4...5, using: &rng)
        switch family {
        case .add:
            let k = Int.random(in: 1...(easy ? 5 : 15), using: &rng)
            let s = Int.random(in: 0...(easy ? 20 : 80), using: &rng)
            return (0...n).map { s + $0 * k }
        case .subtract:
            let k = Int.random(in: 1...(easy ? 5 : 15), using: &rng)
            let s = (level < 10 ? k * n : 0) + Int.random(in: 1...40, using: &rng)
            return (0...n).map { s - $0 * k }
        case .multiply:
            let k = Int.random(in: 2...(level < 12 ? 3 : 4), using: &rng)
            let s = Int.random(in: 1...5, using: &rng)
            return (0...4).map { i in (0..<i).reduce(s) { v, _ in v * k } }
        case .alternate:
            let a = Int.random(in: 2...9, using: &rng)
            var b = Int.random(in: 1...8, using: &rng)
            if b == a { b -= 1 }
            var t = [Int.random(in: 1...30, using: &rng)]
            for i in 0..<Int.random(in: 5...6, using: &rng) { t.append(t[i] + (i % 2 == 0 ? a : -b)) }
            return t
        case .growing:
            var d = Int.random(in: 1...5, using: &rng)
            let step = Int.random(in: 1...3, using: &rng)
            var t = [Int.random(in: 1...20, using: &rng)]
            for _ in 0..<5 { t.append(t.last! + d); d += step }
            return t
        case .squares:
            let o = Int.random(in: 1...15, using: &rng)
            return (0...n).map { (o + $0) * (o + $0) }
        case .triangular:
            let o = Int.random(in: 1...20, using: &rng)
            return (0...n).map { (o + $0) * (o + $0 + 1) / 2 }
        case .fibonacci:
            var t = [Int.random(in: 1...6, using: &rng), Int.random(in: 1...8, using: &rng)]
            while t.count < 6 { t.append(t[t.count - 1] + t[t.count - 2]) }
            return t
        case .interleaved:
            let k1 = Int.random(in: 1...6, using: &rng) * (Bool.random(using: &rng) ? 1 : -1)
            var k2 = Int.random(in: 1...9, using: &rng) * (Bool.random(using: &rng) ? 1 : -1)
            if k2 == k1 { k2 = -k2 }
            let s1 = Int.random(in: 1...30, using: &rng), s2 = Int.random(in: 10...60, using: &rng)
            return (0..<7).map { $0 % 2 == 0 ? s1 + $0 / 2 * k1 : s2 + $0 / 2 * k2 }
        }
    }

    /// Next term according to every rule family that fits the visible terms exactly.
    static func predictions(_ t: [Int]) -> Set<Int> {
        let n = t.count
        guard n >= 3 else { return [] }
        var p = Set<Int>()
        let d = zip(t.dropFirst(), t).map { $0 - $1 }
        if Set(d).count == 1 { p.insert(t[n - 1] + d[0]) }
        if t[0] != 0, t[1] % t[0] == 0 {
            let r = t[1] / t[0]
            if zip(t.dropFirst(), t).allSatisfy({ $0 == $1 * r }) { p.insert(t[n - 1] * r) }
        }
        if n >= 5, d.indices.allSatisfy({ d[$0] == d[$0 % 2] }) { p.insert(t[n - 1] + d[(n - 1) % 2]) }
        let dd = zip(d.dropFirst(), d).map { $0 - $1 }
        if dd.count >= 2, Set(dd).count == 1 { p.insert(t[n - 1] + d[n - 2] + dd[0]) }
        if n >= 4, (2..<n).allSatisfy({ t[$0] == t[$0 - 1] + t[$0 - 2] }) { p.insert(t[n - 1] + t[n - 2]) }
        if n >= 6 {
            let even = stride(from: 0, to: n, by: 2).map { t[$0] }, odd = stride(from: 1, to: n, by: 2).map { t[$0] }
            func step(_ s: [Int]) -> Int? {
                let e = zip(s.dropFirst(), s).map { $0 - $1 }
                return Set(e).count == 1 ? e[0] : nil
            }
            if let a = step(even), let b = step(odd) { p.insert(n % 2 == 0 ? even.last! + a : odd.last! + b) }
        }
        return p
    }

    /// Near misses: a wrong rule continued, an off-by-one step, or a small slip.
    static func distractors<R: RandomNumberGenerator>(terms t: [Int], answer: Int, using rng: inout R) -> [Int] {
        let last = t[t.count - 1], prev = t[t.count - 2]
        let d = last - prev
        let rules = [last + d, last - d, answer + d, answer - d, last + prev].shuffled(using: &rng)
        let slips = [answer + 1, answer - 1, answer + 2, answer - 2, answer + 10, answer - 10].shuffled(using: &rng)
        let nonNegative = t.allSatisfy { $0 >= 0 }
        var out: [Int] = []
        for v in rules + slips where out.count < 3 && v != answer && !out.contains(v)
            && abs(v) < limit && (!nonNegative || v >= 0) {
            out.append(v)
        }
        return out
    }
}

struct SequenceLabView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var puzzle: SequenceLabLogic.Puzzle?
    @State private var reveal: Int?
    @State private var puzzleID = 0

    private var accent: Color { GameInfo.sequenceLab.area.color }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("What comes next?")
                .font(Theme.body(16).weight(.bold))
                .foregroundStyle(GameInfo.sequenceLab.area.ink)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(accent.opacity(0.14), in: Capsule())
            if let puzzle {
                row(puzzle.terms)
                    .id(puzzleID)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
            Spacer()
            if let puzzle {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                    ForEach(puzzle.options.indices, id: \.self) { i in
                        Button { answer(i) } label: {
                            Text("\(puzzle.options[i])").font(Theme.number(30)).minimumScaleFactor(0.6)
                        }
                        .buttonStyle(ChoiceButtonStyle(tint: tint(i, puzzle)))
                        .opacity(reveal == nil || reveal == i ? 1 : 0.35)
                        .scaleEffect(reveal == i ? 1.04 : 1)
                        .animation(Theme.motion(.snappy(duration: 0.15)), value: reveal)
                        .accessibilityIdentifier("option.\(i)")
                    }
                }
                .modifier(SequenceLabShake(trigger: session.wrongCount))
            }
        }
        .padding(16)
        .task { if puzzle == nil { deal() } }
    }

    /// The row sits on a raised card: terms in quiet wells, the missing one a glowing tile.
    private func row(_ terms: [Int]) -> some View {
        HStack(spacing: 6) {
            ForEach(terms.indices, id: \.self) { i in
                chip(Text("\(terms[i])"))
                    .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            chip(Text("?").foregroundStyle(.white))
                .background {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Theme.gradient(accent))
                        .shadow(color: accent.opacity(0.45), radius: 6, y: 3)
                }
        }
        .padding(10)
        .background {
            Theme.shape.fill(Theme.card)
                .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
        }
        .accessibilityElement(children: .combine)
    }

    private func chip(_ text: Text) -> some View {
        text
            .font(Theme.number(26))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: 64)
    }

    private func tint(_ i: Int, _ p: SequenceLabLogic.Puzzle) -> Color {
        reveal != nil && i == p.answer ? Theme.good : GameInfo.sequenceLab.area.color
    }

    private func deal() {
        let p = SequenceLabLogic.puzzle(level: session.level, using: &rng)
        withAnimation(Theme.motion(.snappy(duration: 0.18))) {
            puzzle = p
            reveal = nil
            puzzleID += 1
        }
    }

    private func answer(_ i: Int) {
        guard reveal == nil, let puzzle else { return }
        if i == puzzle.answer {
            session.correct(points: 30 * session.level)
            deal()
        } else {
            session.wrong()
            reveal = puzzle.answer
            Task { if await session.sleep(0.6) { deal() } }
        }
    }
}

/// A short sideways shake (0.17 s) each time the trigger changes; offset only, so input is never blocked.
private struct SequenceLabShake: ViewModifier {
    let trigger: Int
    func body(content: Content) -> some View {
        // Under Reduce Motion a miss still flashes and buzzes; it just does not shake.
        let still = Theme.reduceMotion
        return content.keyframeAnimator(initialValue: CGFloat(0), trigger: trigger) { view, x in
            view.offset(x: still ? 0 : x)
        } keyframes: { _ in
            KeyframeTrack {
                LinearKeyframe(-7, duration: 0.04)
                LinearKeyframe(6, duration: 0.05)
                LinearKeyframe(-3, duration: 0.04)
                LinearKeyframe(0, duration: 0.04)
            }
        }
    }
}
