import SwiftUI

// Greater Side - math. Two expressions; tap the one with the larger value.

extension GameInfo {
    static let greaterSide = GameInfo(
        id: "greaterSide",
        name: String(localized: "Face Off"),
        area: .math,
        tagline: String(localized: "Size up both sides. Tap the bigger one."),
        symbol: "greaterthan.circle.fill",
        howTo: [
            HowToStep(symbol: "greaterthan.circle.fill", title: String(localized: "Pick the bigger one"),
                      text: String(localized: "Two sides square up. Work out each one and tap the side worth more.")),
            HowToStep(symbol: "equal.circle.fill", title: String(localized: "Sometimes equal"),
                      text: String(localized: "From the middle levels an Equal button appears. Tap it when it is a tie.")),
            HowToStep(symbol: "percent", title: String(localized: "It gets trickier"),
                      text: String(localized: "Plain numbers turn into sums, products, mixed sums like 3 + 4 × 2, then fractions and percentages.")),
        ],
        // ~33 correct at ~1.8 s each: levels 1-11 three each = 10 x 3 x 66 = 1980
        refScore: 2000,
        makeView: { AnyView(GreaterSideView(session: $0)) }
    )
}

struct GreaterSideLogic {
    enum Expr: Equatable {
        /// One to three numbers joined by operators, standard precedence.
        case ops([Int], [ArithOp])
        /// n/d of x
        case fraction(Int, Int, of: Int)
        /// p% of x
        case percent(Int, of: Int)

        var value: Int? {
            switch self {
            case let .ops(n, o): ArithOp.evaluate(n, o)
            case let .fraction(n, d, x): x % d == 0 ? x / d * n : nil
            case let .percent(p, x): p * x % 100 == 0 ? p * x / 100 : nil
            }
        }

        var text: String {
            switch self {
            case let .ops(n, o):
                zip(o, n.dropFirst()).reduce(ArithOp.text(n[0])) { "\($0) \($1.0.symbol) \(ArithOp.text($1.1))" }
            case let .fraction(n, d, x): "\(n)/\(d) of \(x)"
            case let .percent(p, x): "\(p)% of \(x)"
            }
        }
    }

    enum Side { case left, right, equal }

    struct Problem: Equatable {
        let left: Expr
        let right: Expr
        let allowsEqual: Bool
        var answer: Side {
            let l = left.value!, r = right.value!
            return l > r ? .left : l < r ? .right : .equal
        }
    }

    static let equalFromLevel = 7

    static func problem<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Problem {
        let allowsEqual = level >= equalFromLevel
        let left = level >= 15 ? fractionOrPercent(level: level, using: &rng) : expr(level: level, using: &rng)
        let lv = left.value!
        var right: Expr?
        if allowsEqual && Double.random(in: 0..<1, using: &rng) < 0.2 {
            for _ in 0..<60 {
                let c = expr(level: level, using: &rng)
                if c.value == lv && c != left { right = c; break }
            }
            right = right ?? sameValue(as: left, lv)
        } else {
            // Prefer a close value so the comparison needs real work.
            let bound = max(2, abs(lv) / 4)
            for _ in 0..<60 {
                let c = expr(level: level, using: &rng)
                if let v = c.value, v != lv, abs(v - lv) <= bound { right = c; break }
            }
            while right == nil {
                let c = expr(level: level, using: &rng)
                if c.value != lv { right = c }
            }
        }
        return Bool.random(using: &rng)
            ? Problem(left: left, right: right!, allowsEqual: allowsEqual)
            : Problem(left: right!, right: left, allowsEqual: allowsEqual)
    }

    /// A random expression for the level; its value is always a whole number, never negative.
    static func expr<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Expr {
        while true {
            let e: Expr
            switch level {
            case ...3: // a plain number against a simple sum, or two simple sums
                e = Bool.random(using: &rng)
                    ? .ops([Int.random(in: 1...[20, 50, 99][max(level, 1) - 1], using: &rng)], [])
                    : oneOp(level: level, using: &rng)
            case 4...8:
                e = oneOp(level: level, using: &rng)
            case 9...14:
                let ops = ArithOp.allCases
                let chosen = [ops.randomElement(using: &rng)!, ops.randomElement(using: &rng)!]
                e = .ops(ArithOp.operands(for: chosen, in: level >= 12 ? 2...12 : 2...9, using: &rng), chosen)
            default:
                e = Bool.random(using: &rng) ? fractionOrPercent(level: level, using: &rng) : oneOp(level: 8, using: &rng)
            }
            if let v = e.value, v >= 0 { return e }
        }
    }

    private static func oneOp<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Expr {
        // All four operations from level 1; only the numbers grow.
        let op = ArithOp.allCases.randomElement(using: &rng)!
        let range = op == .add || op == .sub ? 2...max(12, 10 + 8 * (level - 3)) : 2...(level >= 8 ? 12 : level >= 4 ? 9 : 5)
        var n = ArithOp.operands(for: [op], in: range, using: &rng)
        if op == .sub && n[0] < n[1] { n.swapAt(0, 1) }
        return .ops(n, [op])
    }

    static func fractionOrPercent<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Expr {
        if Bool.random(using: &rng) {
            let d = Int.random(in: 2...(level >= 18 ? 10 : 5), using: &rng)
            let coprime = (1..<d).filter { gcd($0, d) == 1 }
            return .fraction(coprime.randomElement(using: &rng)!, d, of: d * Int.random(in: 2...10, using: &rng))
        }
        let percents = level >= 18 ? [5, 10, 15, 20, 25, 30, 40, 50, 60, 75, 90] : [10, 20, 25, 50, 75]
        let p = percents.randomElement(using: &rng)!
        let step = 100 / gcd(p, 100)
        return .percent(p, of: step * Int.random(in: 1...max(1, 200 / step), using: &rng))
    }

    /// A different-looking expression with value `v`.
    private static func sameValue(as left: Expr, _ v: Int) -> Expr {
        var options: [Expr] = [.ops([v + 2, 2], [.sub]), .ops([v + 3, 3], [.sub])]
        if v >= 2 { options.insert(.ops([v - v / 2, v / 2], [.add]), at: 0) }
        return options.first { $0 != left }!
    }

    private static func gcd(_ a: Int, _ b: Int) -> Int { b == 0 ? a : gcd(b, a % b) }
}

struct GreaterSideView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var problem: GreaterSideLogic.Problem?
    @State private var serial = 0

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("Tap the bigger side")
                .font(Theme.body(16).weight(.bold))
                .foregroundStyle(Area.math.ink)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(Area.math.color.opacity(0.14), in: Capsule())
            if let problem {
                VStack(spacing: 16) {
                    HStack(spacing: 12) {
                        side(problem.left, .left, id: "answer.left", mirror: false)
                        side(problem.right, .right, id: "answer.right", mirror: true)
                    }
                    .frame(height: 200)
                    .id(serial)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                    if problem.allowsEqual {
                        Button { answer(.equal) } label: { Text("Equal") }
                            .buttonStyle(ChoiceButtonStyle(tint: .gray))
                            .accessibilityIdentifier("answer.equal")
                    }
                }
                .modifier(GreaterSideShake(trigger: session.wrongCount))
            }
            Spacer()
        }
        .padding(16)
        .task { deal() }
    }

    private func side(_ e: GreaterSideLogic.Expr, _ s: GreaterSideLogic.Side, id: String, mirror: Bool) -> some View {
        Button { answer(s) } label: {
            Text(e.text)
                .font(Theme.number(30))
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background {
                    // Soft decorative circles on the face, as on the home cards; mirrored per side.
                    ZStack {
                        Circle().fill(.white.opacity(0.13)).frame(width: 120).offset(x: mirror ? -70 : 70, y: -70)
                        Circle().fill(.white.opacity(0.09)).frame(width: 64).offset(x: mirror ? 50 : -50, y: 74)
                    }
                    .allowsHitTesting(false)
                }
                .clipShape(Theme.shape)
        }
        .buttonStyle(ChoiceButtonStyle(tint: Area.math.color))
        .accessibilityIdentifier(id)
    }

    private func deal() {
        withAnimation(Theme.motion(.snappy(duration: 0.18))) {
            problem = GreaterSideLogic.problem(level: session.level, using: &rng)
            serial += 1
        }
    }

    private func answer(_ s: GreaterSideLogic.Side) {
        guard let problem else { return }
        if s == problem.answer { session.correct() } else { session.wrong() }
        deal()
    }
}

/// A short sideways shake (0.17 s) each time the trigger changes; offset only, so input is never blocked.
private struct GreaterSideShake: ViewModifier {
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
