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
        makeView: { AnyView(GreaterSideView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x983018), ink: .dual(0x74290F, 0xF7B798),
                     backdrop: { RopeBridgeBackdrop() }, icon: { RopeBridgeIcon() })
    )
}

// MARK: - World: two terraced hillsides and a rope bridge

/// Clay terraces step down from both sides into a valley, with a rope bridge hung level between them.
/// The right side is the left one mirrored and the bridge sags from its exact middle: any difference would hint at an answer.
/// Sized by the short side and pinned to the bottom, so only sky sits behind the two slabs.
private struct RopeBridgeBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xFBF5EC, 0x1A1413), tone(0xF6E3D0, 0x2C1E1A)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let mirror = CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: w, ty: 0)
        func both(_ path: Path, _ color: Color) {
            ctx.fill(path, with: .color(color))
            ctx.fill(path.applying(mirror), with: .color(color))
        }

        // Thin level clouds at the side edges, then two pale far slopes that meet in the middle of the valley.
        for (y, reach) in [(CGFloat(0.3), CGFloat(0.16)), (0.33, 0.09), (0.55, 0.12)] {
            both(Path(roundedRect: CGRect(x: -0.05 * u, y: y * h, width: (reach + 0.05) * u, height: 0.018 * u), cornerRadius: 0.009 * u),
                 tone(0xF3DFCC, 0x33241F))
        }
        for (side, middle, color) in [(CGFloat(0.5), CGFloat(0.2), tone(0xF2DAC5, 0x33231E)), (0.36, 0.1, tone(0xEBCBB3, 0x3D2A23))] {
            var slope = Path()
            slope.move(to: CGPoint(x: 0, y: h - side * u))
            slope.addQuadCurve(to: CGPoint(x: w / 2, y: h - middle * u), control: CGPoint(x: 0.3 * w, y: h - middle * u))
            slope.addQuadCurve(to: CGPoint(x: w, y: h - side * u), control: CGPoint(x: 0.7 * w, y: h - middle * u))
            slope.addLine(to: CGPoint(x: w, y: h))
            slope.addLine(to: CGPoint(x: 0, y: h))
            ctx.fill(slope, with: .color(color))
        }

        // A still pool on the valley floor.
        ctx.fill(Path(ellipseIn: CGRect(x: w / 2 - 0.2 * u, y: h - 0.05 * u, width: 0.4 * u, height: 0.1 * u)), with: .color(tone(0xCBD8D3, 0x3C4F50)))

        // Terraces from the back to the front: an earth wall under a planted strip, with slim cypresses standing on it.
        let crop = tone(0xB9BE93, 0x4C5338), tree = tone(0x8E9B72, 0x5E6847)
        let terraces: [(reach: CGFloat, top: CGFloat, earth: Color, trees: [CGFloat])] = [
            (0.11, 0.44, tone(0xE3B297, 0x4C3026), [0.03, 0.07]), (0.19, 0.35, tone(0xDCA486, 0x57352A), [0.14]),
            (0.26, 0.26, tone(0xD49676, 0x623A2C), []), (0.33, 0.175, tone(0xCB8866, 0x6D3F2F), [0.05, 0.1]),
            (0.4, 0.09, tone(0xC27B58, 0x784533), [0.2])]
        for terrace in terraces {
            let top: CGFloat = h - terrace.top * u, edge: CGFloat = terrace.reach * u
            for x in terrace.trees {
                var cypress = Path()
                cypress.move(to: CGPoint(x: x * u, y: top - 0.1 * u))
                cypress.addQuadCurve(to: CGPoint(x: x * u, y: top + 0.01 * u), control: CGPoint(x: (x + 0.032) * u, y: top - 0.02 * u))
                cypress.addQuadCurve(to: CGPoint(x: x * u, y: top - 0.1 * u), control: CGPoint(x: (x - 0.032) * u, y: top - 0.02 * u))
                both(cypress, tree)
            }
            var wall = Path()
            wall.move(to: CGPoint(x: 0, y: top))
            wall.addLine(to: CGPoint(x: edge - 0.02 * u, y: top))
            wall.addQuadCurve(to: CGPoint(x: edge + 0.012 * u, y: top + 0.04 * u), control: CGPoint(x: edge + 0.005 * u, y: top))
            wall.addLine(to: CGPoint(x: edge + 0.04 * u, y: h))
            wall.addLine(to: CGPoint(x: 0, y: h))
            wall.closeSubpath()
            both(wall, terrace.earth)
            both(Path(CGRect(x: 0, y: top, width: edge + 0.04 * u, height: 0.016 * u)).intersection(wall), crop)
        }

        // The bridge, hung between the third terraces: posts, hand rope, hangers and planks.
        let foot: CGFloat = 0.245 * u, deck: CGFloat = h - 0.262 * u, rail: CGFloat = 0.07 * u
        let rope = tone(0x8A5A42, 0xB98B70), plank = tone(0xA06A4C, 0x9A6B52)
        func hang(_ t: CGFloat, _ lift: CGFloat) -> CGPoint {
            CGPoint(x: foot + (w - 2 * foot) * t, y: deck - lift + 0.2 * u * t * (1 - t))
        }
        let count = max(8, Int((w - 2 * foot) / (0.04 * u)))
        var ropes = Path(), planks = Path()
        ropes.move(to: hang(0, rail))
        for i in 0..<count {
            let a = CGFloat(i) / CGFloat(count), step: CGFloat = 1 / CGFloat(count)
            planks.move(to: hang(a + 0.14 * step, 0))
            planks.addLine(to: hang(a + 0.86 * step, 0))
            ropes.addLine(to: hang(a + step, rail))
            if i > 0 {
                ropes.move(to: hang(a, 0))
                ropes.addLine(to: hang(a, rail))
                ropes.move(to: hang(a + step, rail))
            }
        }
        ctx.stroke(ropes, with: .color(rope), lineWidth: 0.004 * u)
        ctx.stroke(planks, with: .color(plank), lineWidth: 0.014 * u)
        both(Path(roundedRect: CGRect(x: foot - 0.009 * u, y: deck - 0.088 * u, width: 0.018 * u, height: 0.1 * u), cornerRadius: 0.005 * u), rope)
    }
}

/// Two equal clay hillsides with a timber bridge hung between them.
private struct RopeBridgeIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let square = CGRect(x: 0, y: 0, width: s, height: s)
            ctx.clip(to: Path(roundedRect: square, cornerRadius: 0.24 * s, style: .continuous))
            ctx.fill(Path(square), with: .linearGradient(Gradient(colors: [Color(rgb: 0xFBE3CB), Color(rgb: 0xE9A881)]),
                                                         startPoint: .zero, endPoint: CGPoint(x: 0, y: s)))
            let mirror = CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: s, ty: 0)
            let steps: [(reach: CGFloat, top: CGFloat, earth: UInt32)] = [(0.15, 0.2, 0xC4694A), (0.27, 0.46, 0x9C4325), (0.37, 0.74, 0x74290F)]
            for step in steps {
                let wall = Path(roundedRect: CGRect(x: -0.2 * s, y: step.top * s, width: (step.reach + 0.2) * s, height: s), cornerRadius: 0.06 * s)
                let strip = Path(CGRect(x: 0, y: step.top * s, width: s, height: 0.05 * s)).intersection(wall)
                for side in [CGAffineTransform.identity, mirror] {
                    ctx.fill(wall.applying(side), with: .color(Color(rgb: step.earth)))
                    ctx.fill(strip.applying(side), with: .color(Color(rgb: 0xA9B27C)))
                }
            }
            // Posts, hand rope and deck. The deck is one timber band with thin gaps, and it hangs almost level.
            func hang(_ t: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: (0.23 + 0.54 * t) * s, y: (y + 0.24 * t * (1 - t)) * s) }
            var ropes = Path(), deck = Path(), gaps = Path(), posts = Path()
            ropes.move(to: hang(0, 0.32))
            deck.move(to: hang(0, 0.485))
            for i in 1...6 {
                let t = CGFloat(i) / 6
                ropes.addLine(to: hang(t, 0.32))
                deck.addLine(to: hang(t, 0.485))
                guard i < 6 else { continue }
                gaps.move(to: hang(t, 0.32))
                gaps.addLine(to: hang(t, 0.52))
            }
            for t in [CGFloat(0), 1] {
                posts.move(to: hang(t, 0.27))
                posts.addLine(to: hang(t, 0.52))
            }
            let timber = Color(rgb: 0x5A2410)
            ctx.stroke(deck, with: .color(Color(rgb: 0xB9793F)), style: StrokeStyle(lineWidth: 0.07 * s, lineJoin: .round))
            ctx.stroke(gaps, with: .color(timber), lineWidth: 0.016 * s)
            ctx.stroke(ropes, with: .color(timber), lineWidth: 0.025 * s)
            ctx.stroke(posts, with: .color(timber), style: StrokeStyle(lineWidth: 0.055 * s, lineCap: .round))
        }
    }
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
            case let .fraction(n, d, x): String(localized: "\(ArithOp.text(n))/\(ArithOp.text(d)) of \(ArithOp.text(x))")
            case let .percent(p, x): String(localized: "\(ArithOp.text(p))% of \(ArithOp.text(x))")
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
                .foregroundStyle(GameInfo.greaterSide.ink)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(GameInfo.greaterSide.tint.opacity(0.4), lineWidth: 1))
            if let problem {
                VStack(spacing: 16) {
                    GeometryReader { geo in
                        let size = Self.fontSize(problem, room: (geo.size.width - 12) / 2 - 24)
                        HStack(spacing: 12) {
                            side(problem.left, .left, id: "answer.left", fontSize: size)
                            side(problem.right, .right, id: "answer.right", fontSize: size)
                        }
                    }
                    .frame(height: 200)
                    .id(serial)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                    if problem.allowsEqual {
                        Button { answer(.equal) } label: { Text("Equal") }
                            .buttonStyle(ChoiceButtonStyle(tint: Color(rgb: 0x6B5B4E)))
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

    /// One size for both sides, set by the wider one, so neither looks like the bigger number.
    private static func fontSize(_ p: GreaterSideLogic.Problem, room: CGFloat) -> CGFloat {
        let largest: CGFloat = 40
        let font = Theme.uiFont(largest, weight: 800)
        let widths = [p.left.text, p.right.text].map { text -> CGFloat in
            // The board uses equal-width digits, so measure every digit as a zero.
            let zeros = String(text.map { $0.isNumber ? "0" : $0 })
            return (zeros as NSString).size(withAttributes: [.font: font]).width
        }
        return largest * min(1, 0.98 * room / max(1, widths[0], widths[1]))
    }

    private func side(_ e: GreaterSideLogic.Expr, _ s: GreaterSideLogic.Side, id: String, fontSize: CGFloat) -> some View {
        Button { answer(s) } label: {
            Text(verbatim: e.text)
                .font(Theme.number(fontSize))
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // A plain clay slab with one carved line near its edge, the same on both sides.
                .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).inset(by: 5).strokeBorder(.white.opacity(0.3), lineWidth: 1.5))
        }
        .buttonStyle(ChoiceButtonStyle(tint: GameInfo.greaterSide.tint))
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
