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
        makeView: { AnyView(MissingSignView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0xD43572), ink: .dual(0x8E1A47, 0xFFA9C4),
                     backdrop: { NeonShopBackdrop() }, icon: { NeonShopIcon() })
    )
}

// MARK: - World: a neon sign workshop

/// A lit glass tube: a few wide faint strokes for the glow, the coloured gas, then a pale core. `width` is the glass itself.
private func neonTube(_ ctx: GraphicsContext, _ path: Path, _ color: Color, width: CGFloat) {
    let layers: [(scale: CGFloat, opacity: Double)] = [(6, 0.05), (5, 0.06), (4, 0.08), (3, 0.12), (2, 0.2), (1, 1)]
    for layer in layers {
        ctx.stroke(path, with: .color(color.opacity(layer.opacity)),
                   style: StrokeStyle(lineWidth: layer.scale * width, lineCap: .round, lineJoin: .round))
    }
    ctx.stroke(path, with: .color(.white.opacity(0.75)), style: StrokeStyle(lineWidth: 0.32 * width, lineCap: .round, lineJoin: .round))
}

/// Bare brick showing through the plaster at both sides, a lit moon and a lit balloon on the wall, and a workbench below
/// with a crate of glass tubes, a burner and the transformer that feeds the balloon. The middle stays plain plaster.
/// Every tube is a closed picture or a loose rod in the crate, so none of them can be read as a sign, a digit or a letter.
private struct NeonShopBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xFBF4F3, 0x17111C), tone(0xF1E2E2, 0x241A2A)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        // Bench height: higher on tall phones, whose answer keys sit above the home indicator.
        let bench: CGFloat = h > 1.9 * u ? 0.32 : 0.22
        // Height of the two lit pieces on the wall: up out of the way of the crate in a card header.
        let lit: CGFloat = min(0.36 * u, h - 0.78 * u)
        /// A box in units of `u`: `x` from the left edge (from the right one if negative), `y` up from the floor.
        func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ color: Color, round: CGFloat = 0) {
            let rect = CGRect(x: x < 0 ? w + x * u : x * u, y: h - (y + height) * u, width: width * u, height: height * u)
            ctx.fill(Path(roundedRect: rect, cornerRadius: round * u), with: .color(color))
        }

        // Brick patches: each course sticks out of the plaster by a different amount.
        let brick = tone(0xEFDAD7, 0x2B1D29), brickDark = tone(0xE9D0CC, 0x33222E)
        let courses: [CGFloat] = [0.1, 0.17, 0.12, 0.2, 0.24, 0.16, 0.21, 0.11, 0.07, 0.13, 0.05, 0.09]
        let step: CGFloat = 0.058 * u, long: CGFloat = 0.125 * u, gap: CGFloat = 0.008 * u
        for row in 0..<Int(h / step + 1) {
            for side in 0...1 {
                let reach: CGFloat = courses[(row + 5 * side) % courses.count] * u
                var x: CGFloat = row % 2 == 0 ? 0 : -0.5 * long
                var col = 0
                while x < reach {
                    let end: CGFloat = min(x + long - gap, reach)
                    let rect = CGRect(x: side == 0 ? x : w - end, y: CGFloat(row) * step, width: end - x, height: step - gap)
                    // No thin slivers: they would look like loose strokes.
                    if end - x > 0.03 * u {
                        ctx.fill(Path(roundedRect: rect, cornerRadius: 0.006 * u), with: .color((row + 2 * col) % 5 == 0 ? brickDark : brick))
                    }
                    x += long
                    col += 1
                }
            }
        }

        let coral = tone(0xEE6C97, 0xF0568A), amber = tone(0xEDB04C, 0xF2B24E), aqua = tone(0x63BFC2, 0x4FC3C7)
        let metal = tone(0xC9B3B6, 0x55434F), wood = tone(0xDDC0B4, 0x46303A), woodDark = tone(0xCDAA9D, 0x382630)
        let glass = tone(0xFDFBFB, 0x8E7C8B), glassEdge = tone(0xCDBBC1, 0x5E4C5B)

        // The two finished pieces, each on a soft pool of its own light and held by small clips.
        func piece(_ x: CGFloat, _ y: CGFloat, _ color: Color, clips: [CGPoint], _ paths: [(Path, Color)]) {
            let r: CGFloat = 0.24 * u
            ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)),
                     with: .radialGradient(Gradient(colors: [color.opacity(0.22), color.opacity(0)]), center: CGPoint(x: x, y: y), startRadius: 0, endRadius: r))
            let place = CGAffineTransform(translationX: x, y: y).scaledBy(x: u, y: u)
            for clip in clips {
                ctx.fill(Path(ellipseIn: CGRect(x: clip.x - 0.011, y: clip.y - 0.011, width: 0.022, height: 0.022)).applying(place), with: .color(metal))
            }
            for (path, tube) in paths { neonTube(ctx, path.applying(place), tube, width: 0.0095 * u) }
        }
        var moon = Path()
        moon.move(to: CGPoint(x: 0.03, y: -0.085))
        moon.addCurve(to: CGPoint(x: 0.08, y: 0.045), control1: CGPoint(x: -0.12, y: -0.08), control2: CGPoint(x: -0.07, y: 0.15))
        moon.addCurve(to: CGPoint(x: 0.03, y: -0.085), control1: CGPoint(x: 0.015, y: 0.05), control2: CGPoint(x: -0.01, y: -0.025))
        moon.closeSubpath()
        piece(0.15 * u, lit, amber, clips: [CGPoint(x: -0.06, y: 0.01), CGPoint(x: 0.03, y: 0.077)], [(moon, amber)])

        var balloon = Path()
        balloon.move(to: CGPoint(x: -0.022, y: 0.06))
        balloon.addCurve(to: CGPoint(x: 0, y: -0.1), control1: CGPoint(x: -0.05, y: 0.02), control2: CGPoint(x: -0.12, y: -0.1))
        balloon.addCurve(to: CGPoint(x: 0.022, y: 0.06), control1: CGPoint(x: 0.12, y: -0.1), control2: CGPoint(x: 0.05, y: 0.02))
        balloon.closeSubpath()
        var basket = Path()
        basket.addLines([CGPoint(x: -0.022, y: 0.092), CGPoint(x: 0.022, y: 0.092), CGPoint(x: 0.015, y: 0.125), CGPoint(x: -0.015, y: 0.125)])
        basket.closeSubpath()

        // The cable drops from the balloon to the transformer on the bench.
        let hang = CGPoint(x: w - 0.15 * u, y: lit), post = CGPoint(x: w - 0.12 * u, y: h - (bench + 0.18) * u)
        var cable = Path()
        let drop: CGFloat = post.y - hang.y - 0.12 * u, bow: CGFloat = min(0.12 * u, 0.4 * drop)
        cable.move(to: CGPoint(x: hang.x, y: hang.y + 0.12 * u))
        cable.addCurve(to: post, control1: CGPoint(x: post.x + bow, y: post.y - 0.65 * drop), control2: CGPoint(x: post.x + bow, y: post.y - 0.3 * drop))
        ctx.stroke(cable, with: .color(metal), lineWidth: 0.007 * u)
        piece(hang.x, hang.y, coral, clips: [CGPoint(x: -0.073, y: -0.045), CGPoint(x: 0.073, y: -0.045)], [(balloon, coral), (basket, aqua)])

        // Crate of glass tubes: rods spread from one foot, so they never cross.
        let rods: [(lean: CGFloat, long: CGFloat)] = [(-0.3, 0.27), (-0.17, 0.34), (-0.05, 0.29), (0.07, 0.36), (0.19, 0.28), (0.32, 0.31)]
        for (i, rod) in rods.enumerated() {
            let foot = CGPoint(x: (0.1 + 0.022 * CGFloat(i)) * u, y: h - (bench + 0.03) * u)
            let top = CGPoint(x: foot.x + sin(rod.lean) * rod.long * u, y: foot.y - cos(rod.lean) * rod.long * u)
            var line = Path()
            line.addLines([foot, top])
            ctx.stroke(line, with: .color(glassEdge), style: StrokeStyle(lineWidth: 0.017 * u, lineCap: .round))
            ctx.stroke(line, with: .color(glass), style: StrokeStyle(lineWidth: 0.009 * u, lineCap: .round))
        }
        box(0.06, bench, 0.2, 0.13, wood, round: 0.01)
        box(0.06, bench + 0.06, 0.2, 0.012, woodDark)

        // Transformer with two porcelain posts.
        box(-0.3, bench, 0.22, 0.13, metal, round: 0.018)
        box(-0.275, bench + 0.03, 0.09, 0.07, tone(0xB39A9F, 0x45353F), round: 0.012)
        for x in [CGFloat(-0.26), -0.14] {
            box(x, bench + 0.13, 0.04, 0.02, glassEdge, round: 0.008)
            box(x + 0.008, bench + 0.15, 0.024, 0.03, glass, round: 0.01)
        }

        // Burner: a low rail with a row of small flames.
        for i in 0..<5 {
            let x: CGFloat = 0.36 * u + CGFloat(i) * 0.026 * u, y: CGFloat = h - (bench + 0.035) * u
            var flame = Path()
            flame.move(to: CGPoint(x: x, y: y - (i % 2 == 0 ? 0.05 : 0.038) * u))
            flame.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: x + 0.02 * u, y: y - 0.008 * u))
            flame.addQuadCurve(to: CGPoint(x: x, y: y - (i % 2 == 0 ? 0.05 : 0.038) * u), control: CGPoint(x: x - 0.02 * u, y: y - 0.008 * u))
            ctx.fill(flame, with: .color(aqua.opacity(0.75)))
        }
        box(0.335, bench, 0.155, 0.036, metal, round: 0.01)

        // Bench: a thick top, then a front with drawers.
        box(0, 0, w / u, bench, woodDark)
        box(0, bench - 0.025, w / u, 0.028, wood)
        let drawers: Int = max(2, Int(w / (0.33 * u)))
        let pitch: CGFloat = w / u / CGFloat(drawers)
        for i in 0..<drawers {
            box((CGFloat(i) + 0.06) * pitch, 0.03, 0.88 * pitch, bench - 0.08, wood.opacity(0.45), round: 0.012)
        }
    }
}

/// A shop sign hanging from a nail: a dark board edged with a lit coral tube, a small amber star inside.
private struct NeonShopIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0xE4588C), Color(rgb: 0xA01F53)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            // Two cords up to one nail.
            var cord = Path()
            cord.addLines([CGPoint(x: 0.27 * s, y: 0.36 * s), CGPoint(x: 0.5 * s, y: 0.14 * s), CGPoint(x: 0.73 * s, y: 0.36 * s)])
            ctx.stroke(cord, with: .color(Color(rgb: 0xFFE3EA)), style: StrokeStyle(lineWidth: 0.04 * s, lineCap: .round, lineJoin: .round))
            ctx.fill(Path(ellipseIn: CGRect(x: 0.45 * s, y: 0.08 * s, width: 0.1 * s, height: 0.1 * s)), with: .color(Color(rgb: 0xFFE3EA)))

            let board = CGRect(x: 0.12 * s, y: 0.32 * s, width: 0.76 * s, height: 0.55 * s)
            ctx.fill(Path(roundedRect: board, cornerRadius: 0.14 * s, style: .continuous), with: .color(Color(rgb: 0x2A1024)))
            neonTube(ctx, Path(roundedRect: board.insetBy(dx: 0.07 * s, dy: 0.07 * s), cornerRadius: 0.08 * s, style: .continuous),
                     Color(rgb: 0xFF6F9F), width: 0.036 * s)
            var star = Path()
            for i in 0..<10 {
                let a: CGFloat = CGFloat(i) * .pi / 5 - .pi / 2, r: CGFloat = (i % 2 == 0 ? 0.125 : 0.058) * s
                let p = CGPoint(x: board.midX + r * cos(a), y: board.midY + 0.008 * s + r * sin(a))
                if i == 0 { star.move(to: p) } else { star.addLine(to: p) }
            }
            star.closeSubpath()
            ctx.fill(star, with: .color(Color(rgb: 0xFFC55C)))
        }
    }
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

    /// Stable name for accessibility identifiers: never localized.
    var name: String {
        switch self {
        case .add: "plus"
        case .sub: "minus"
        case .mul: "times"
        case .div: "divide"
        }
    }

    /// What VoiceOver says.
    var spokenName: String {
        switch self {
        case .add: String(localized: "plus")
        case .sub: String(localized: "minus")
        case .mul: String(localized: "times")
        case .div: String(localized: "divide")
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

    private var accent: Color { GameInfo.missingSign.tint }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("Which sign fits?")
                .font(Theme.body(16).weight(.bold))
                .foregroundStyle(GameInfo.missingSign.ink)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(accent.opacity(0.4), lineWidth: 1))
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
                    .background { SignBoard() }
                    .id(serial)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                }
            }
            .modifier(MissingSignShake(trigger: session.wrongCount))
            Spacer()
            HStack(spacing: 10) {
                ForEach(ArithOp.allCases, id: \.self) { op in
                    Button { tap(op) } label: {
                        // The same thin tube runs round every key, so only the sign tells them apart.
                        Text(verbatim: op.symbol).font(Theme.title(34))
                            .frame(maxWidth: .infinity, minHeight: 60)
                            .overlay(Theme.shape.inset(by: 5).stroke(.white.opacity(0.45), lineWidth: 1.5))
                    }
                        .buttonStyle(ChoiceButtonStyle(tint: accent))
                        .accessibilityIdentifier("answer.\(op.name)")
                        .accessibilityLabel(op.spokenName)
                }
            }
        }
        .padding(16)
        .task { deal() }
    }

    /// The equation hangs on a sign board edged with one lit tube: static strokes, no blur.
    private struct SignBoard: View {
        var body: some View {
            let tube = Theme.shape.inset(by: 4.5)
            let tint = GameInfo.missingSign.tint
            Theme.shape.fill(Theme.card)
                .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
                .overlay(tube.stroke(tint.opacity(0.08), lineWidth: 9))
                .overlay(tube.stroke(tint.opacity(0.16), lineWidth: 6))
                .overlay(tube.stroke(tint, lineWidth: 2.5))
                .overlay(tube.stroke(.white.opacity(0.55), lineWidth: 0.8))
                .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.08), lineWidth: 1))
        }
    }

    private func equation(_ p: MissingSignLogic.Problem, size: CGFloat) -> some View {
        HStack(spacing: size * 0.2) {
            ForEach(p.numbers.indices, id: \.self) { i in
                if i > 0 { blank(i - 1, size: size) }
                Text(verbatim: ArithOp.text(p.numbers[i]))
            }
            Text(verbatim: "=").foregroundStyle(.secondary)
            Text(verbatim: ArithOp.text(p.result))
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
        return Text(verbatim: done ? filled[i].symbol : "?")
            .foregroundStyle(done ? AnyShapeStyle(.white) : next ? AnyShapeStyle(GameInfo.missingSign.ink) : AnyShapeStyle(.secondary))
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
