import SwiftUI

// Missing Sign - math. An equation with its operator(s) hidden; pick the sign that makes it true.

extension GameInfo {
    static let missingSign = GameInfo(
        id: "missingSign",
        name: String(localized: "Sign Here"),
        area: .math,
        tagline: String(localized: "Drop in the sign that makes it true."),
        symbol: "questionmark.square.dashed",
        howTo: [
            HowToStep(symbol: "questionmark.square.dashed", title: String(localized: "Find the sign"),
                      text: String(localized: "An equation is missing its sign, like 7 ? 3 = 21. Tap +, −, × or ÷ to finish it.")),
            HowToStep(symbol: "checkmark.circle.fill", title: String(localized: "Only one fits"),
                      text: String(localized: "Exactly one sign makes each equation true.")),
            HowToStep(symbol: "square.split.2x1", title: String(localized: "Two blanks"),
                      text: String(localized: "Later equations have two blanks. Fill them left to right. × and ÷ go before + and −.")),
        ],
        // ~28 correct at ~2 s each: levels 1-9 three each + 1 at 10 = 10 x (3 x 45 + 10) = 1450
        refScore: 1450,
        makeView: { AnyView(MissingSignView(session: $0)) }
    )
}

/// Integer arithmetic shared by the math games. Division only counts when it is exact.
enum ArithOp: CaseIterable, Hashable {
    case add, sub, mul, div

    var symbol: String {
        switch self {
        case .add: "+"
        case .sub: "−"
        case .mul: "×"
        case .div: "÷"
        }
    }

    var name: String {
        switch self {
        case .add: "plus"
        case .sub: "minus"
        case .mul: "times"
        case .div: "divide"
        }
    }

    func apply(_ a: Int, _ b: Int) -> Int? {
        switch self {
        case .add: a + b
        case .sub: a - b
        case .mul: a * b
        case .div: b != 0 && a % b == 0 ? a / b : nil
        }
    }

    /// Standard precedence: × and ÷ first, then + and −, each left to right. nil if a division is not exact.
    static func evaluate(_ nums: [Int], _ ops: [ArithOp]) -> Int? {
        var terms = [nums[0]]
        var addOps: [ArithOp] = []
        for (op, n) in zip(ops, nums.dropFirst()) {
            if op == .mul || op == .div {
                guard let v = op.apply(terms.removeLast(), n) else { return nil }
                terms.append(v)
            } else {
                addOps.append(op)
                terms.append(n)
            }
        }
        var r = terms[0]
        for (op, t) in zip(addOps, terms.dropFirst()) { r = op.apply(r, t)! }
        return r
    }

    /// Operands for one or two operators, with each dividend built from its divisor(s) so division is exact.
    static func operands<R: RandomNumberGenerator>(for ops: [ArithOp], in range: ClosedRange<Int>,
                                                   using rng: inout R) -> [Int] {
        var n = (0...ops.count).map { _ in Int.random(in: range, using: &rng) }
        let doubleDiv = ops.count > 1 && ops[0] == .div && ops[1] == .div
        let k = Int.random(in: doubleDiv ? 1...2 : 2...max(2, min(range.upperBound, 9)), using: &rng)
        if ops.first == .div {
            n[0] = n[1] * k * (doubleDiv ? n[2] : 1)
        } else if ops.count > 1, ops[1] == .div {
            // a × b ÷ c runs left to right, so a carries the factor; a ± b ÷ c divides b first.
            if ops[0] == .mul { n[0] = n[2] * k } else { n[1] = n[2] * k }
        }
        return n
    }

    /// A number with a true minus sign.
    static func text(_ n: Int) -> String { n < 0 ? "−\(-n)" : "\(n)" }
}

struct MissingSignLogic {
    struct Problem: Equatable {
        let numbers: [Int]
        let result: Int
        /// The only operator sequence that makes the equation true.
        let answer: [ArithOp]
    }

    static func blanks(level: Int) -> Int { level >= 12 ? 2 : 1 }

    static func problem<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Problem {
        let count = blanks(level: level)
        let ops: [ArithOp] = level < 3 ? [.add, .sub, .mul] : ArithOp.allCases
        while true {
            let chosen = (0..<count).map { _ in ops.randomElement(using: &rng)! }
            let range: ClosedRange<Int>
            if count == 2 {
                range = level < 16 ? 2...9 : 2...12
            } else if level < 6 {
                range = 2...9
            } else {
                range = chosen[0] == .add || chosen[0] == .sub ? 10...99 : 2...12
            }
            let nums = ArithOp.operands(for: chosen, in: range, using: &rng)
            guard let r = ArithOp.evaluate(nums, chosen), r >= 0,
                  solutions(nums, result: r) == [chosen] else { continue }
            return Problem(numbers: nums, result: r, answer: chosen)
        }
    }

    /// Every operator sequence that makes `nums` evaluate to `result`.
    static func solutions(_ nums: [Int], result: Int) -> [[ArithOp]] {
        var combos: [[ArithOp]] = [[]]
        for _ in 1..<nums.count { combos = combos.flatMap { c in ArithOp.allCases.map { c + [$0] } } }
        return combos.filter { ArithOp.evaluate(nums, $0) == result }
    }
}

struct MissingSignView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var problem: MissingSignLogic.Problem?
    @State private var filled: [ArithOp] = []
    @State private var serial = 0

    private var accent: Color { Area.math.color }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("Which sign fits?")
                .font(Theme.body(16).weight(.bold))
                .foregroundStyle(Area.math.ink)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(accent.opacity(0.14), in: Capsule())
            // The shake sits on a stable container, outside the per-problem identity, so it survives the deal.
            ZStack {
                if let problem {
                    ViewThatFits(in: .horizontal) {
                        equation(problem, size: 48)
                        equation(problem, size: 38)
                        equation(problem, size: 30)
                        equation(problem, size: 24)
                    }
                    .frame(height: 90)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background {
                        Theme.shape.fill(Theme.card)
                            .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                            .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
                    }
                    .id(serial)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                }
            }
            .modifier(MissingSignShake(trigger: session.wrongCount))
            Spacer()
            HStack(spacing: 10) {
                ForEach(ArithOp.allCases, id: \.self) { op in
                    Button { tap(op) } label: { Text(op.symbol).font(Theme.title(34)) }
                        .buttonStyle(ChoiceButtonStyle(tint: accent))
                        .accessibilityIdentifier("answer.\(op.name)")
                        .accessibilityLabel(op.name)
                }
            }
        }
        .padding(16)
        .task { deal() }
    }

    private func equation(_ p: MissingSignLogic.Problem, size: CGFloat) -> some View {
        HStack(spacing: size * 0.2) {
            ForEach(p.numbers.indices, id: \.self) { i in
                if i > 0 { blank(i - 1, size: size) }
                Text(ArithOp.text(p.numbers[i]))
            }
            Text("=").foregroundStyle(.secondary)
            Text(ArithOp.text(p.result))
        }
        .font(Theme.number(size))
        .lineLimit(1)
        .fixedSize()
    }

    /// Filled blanks become glowing tiles and pop in; the blank to fill next is tinted; later ones are quiet wells.
    private func blank(_ i: Int, size: CGFloat) -> some View {
        let done = i < filled.count, next = i == filled.count
        let pop: CGFloat = done && !Theme.reduceMotion ? 1.14 : 1
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return Text(done ? filled[i].symbol : "?")
            .foregroundStyle(done ? AnyShapeStyle(.white) : next ? AnyShapeStyle(Area.math.ink) : AnyShapeStyle(.secondary))
            .frame(minWidth: size * 1.1, minHeight: size * 1.3)
            .background {
                if done {
                    shape.fill(Theme.gradient(accent)).shadow(color: accent.opacity(0.45), radius: 6, y: 3)
                } else {
                    shape.fill(next ? accent.opacity(0.12) : Color.primary.opacity(0.05))
                }
            }
            .overlay(shape.strokeBorder(next ? accent : .clear, lineWidth: 2))
            .keyframeAnimator(initialValue: CGFloat(1), trigger: done) { view, k in
                view.scaleEffect(k)
            } keyframes: { _ in
                KeyframeTrack {
                    CubicKeyframe(pop, duration: 0.07)
                    CubicKeyframe(1, duration: 0.1)
                }
            }
    }

    private func deal() {
        withAnimation(Theme.motion(.snappy(duration: 0.18))) {
            problem = MissingSignLogic.problem(level: session.level, using: &rng)
            filled = []
            serial += 1
        }
    }

    private func tap(_ op: ArithOp) {
        guard let problem, filled.count < problem.answer.count else { return }
        // The solution is unique, so each blank can be judged as soon as it is filled.
        guard op == problem.answer[filled.count] else {
            session.wrong()
            deal()
            return
        }
        filled.append(op)
        guard filled.count == problem.answer.count else { return }
        session.correct()
        Task { if await session.sleep(0.15) { deal() } }
    }
}

/// A short sideways shake (0.17 s) each time the trigger changes; offset only, so input is never blocked.
private struct MissingSignShake: ViewModifier {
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
