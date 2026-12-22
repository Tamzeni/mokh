import SwiftUI

// Rule Flip - flexibility. Paradigm: cued task switching (parity / magnitude / multiple of 3).

extension GameInfo {
    static let ruleFlip = GameInfo(
        id: "ruleFlip",
        name: String(localized: "Switch Up"),
        area: .flexibility,
        tagline: String(localized: "Same number, new question. Yes or no?"),
        symbol: "arrow.left.arrow.right.square.fill",
        howTo: [
            HowToStep(symbol: "number.square.fill", title: String(localized: "Read the frame"),
                      text: String(localized: "A number lands in a frame. The frame's label and icon tell you the question.")),
            HowToStep(symbol: "hand.draw.fill", title: String(localized: "Yes or No"),
                      text: String(localized: "Is it even? More than 5? Later, a multiple of 3? Fling the card right for Yes, left for No.")),
            HowToStep(symbol: "timer", title: String(localized: "Keep up"),
                      text: String(localized: "Questions come in blocks at first, then flip without warning. Answer before the bar runs out.")),
        ],
        // ~44 correct at ~1.3 s each with ~4 slips or timeouts, level peaks near 10: average level ~6 -> 44 x 10 x 6 = 2640
        refScore: 2600,
        makeView: { AnyView(RuleFlipView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x8F42C4), ink: .dual(0x5F2489, 0xDDBBFF),
                     backdrop: { SwitchYardBackdrop() }, icon: { SwitchYardIcon() })
    )
}

// MARK: - World: a railway switch yard

/// An empty yard at first light: three tracks fan out of one towards the viewer, a plain post stands at each side.
/// Scenery only: no trains, and every signal lamp is the same unlit grey, so nothing hints at yes or no.
private struct SwitchYardBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xF4F0FB, 0x15121C), tone(0xECE1F8, 0x251C33)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let horizon: CGFloat = h - 0.3 * u
        let far = tone(0xDDCFEF, 0x2E253E), ground = tone(0xD6C7E8, 0x2B233D)
        let wood = tone(0xBDA9D7, 0x423454), steel = tone(0x9C86B8, 0x6E5D88), lamp = tone(0xD1C7DD, 0x544B61)
        func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ r: CGFloat, _ color: Color) {
            let rect = CGRect(x: x, y: y, width: width * u, height: height * u)
            ctx.fill(Path(roundedRect: rect, cornerRadius: r * u), with: .color(color))
        }

        // Low hills and a signal cabin on the horizon.
        var hills = Path()
        hills.move(to: CGPoint(x: 0, y: horizon - 0.1 * u))
        hills.addQuadCurve(to: CGPoint(x: 0.5 * w, y: horizon), control: CGPoint(x: 0.25 * w, y: horizon - 0.1 * u))
        hills.addQuadCurve(to: CGPoint(x: w, y: horizon - 0.06 * u), control: CGPoint(x: 0.8 * w, y: horizon - 0.07 * u))
        hills.addLine(to: CGPoint(x: w, y: h))
        hills.addLine(to: CGPoint(x: 0, y: h))
        ctx.fill(hills, with: .color(far))
        box(w - 0.33 * u, horizon - 0.12 * u, 0.15, 0.13, 0.006, wood)
        box(w - 0.35 * u, horizon - 0.14 * u, 0.19, 0.025, 0.008, steel)
        for i in 0..<3 { box(w - (0.315 - 0.043 * CGFloat(i)) * u, horizon - 0.095 * u, 0.032, 0.04, 0.004, lamp) }
        ctx.fill(Path(CGRect(x: 0, y: horizon, width: w, height: h - horizon)), with: .color(ground))

        // Ground in perspective: `x` is sideways from the middle, `z` runs from the bottom edge to the horizon.
        func at(_ x: CGFloat, _ z: CGFloat) -> CGPoint {
            CGPoint(x: w / 2 + x / (1 + z), y: horizon + (h - horizon) / (1 + z))
        }
        // The outer tracks join the middle one at z = 3.
        func middle(_ side: CGFloat, _ z: CGFloat) -> CGFloat {
            let t: CGFloat = min(max(z / 3, 0), 1)
            return side * 0.37 * w * (1 - t * t * (3 - 2 * t))
        }
        var sleepers = Path(), rails = Path()
        for side in [CGFloat(-1), 0, 1] {
            for i in 0..<22 {
                let near: CGFloat = 0.04 + 0.2 * CGFloat(i), back: CGFloat = near + 0.09
                let a: CGFloat = middle(side, near), b: CGFloat = middle(side, back), half: CGFloat = 0.12 * u
                sleepers.addLines([at(a - half, near), at(b - half, back), at(b + half, back), at(a + half, near)])
                sleepers.closeSubpath()
            }
            let steps: [CGFloat] = (0...20).map { -0.05 + 0.2 * CGFloat($0) } + [80]
            for rail in [-0.075 * u, 0.075 * u] {
                let half: CGFloat = 0.009 * u
                let left: [CGPoint] = steps.map { at(middle(side, $0) + rail - half, $0) }
                let right: [CGPoint] = steps.reversed().map { at(middle(side, $0) + rail + half, $0) }
                rails.addLines(left + right)
                rails.closeSubpath()
            }
        }
        ctx.fill(sleepers, with: .color(wood))
        ctx.fill(rails, with: .color(steel))

        // Signal posts, one in each margin, below the answer labels.
        for (x, tall) in [(0.075 * u, CGFloat(0.52)), (w - 0.075 * u, 0.44)] {
            // On a wide screen a full-height post would run into the labels.
            let foot: CGFloat = h - 0.12 * u, tall = min(tall, (foot - 0.65 * h) / u), top: CGFloat = foot - tall * u
            box(x - 0.009 * u, top, 0.018, tall, 0.004, steel)
            box(x - 0.03 * u, foot - 0.02 * u, 0.06, 0.03, 0.006, steel)
            box(x - 0.036 * u, top - 0.02 * u, 0.072, 0.14, 0.02, steel)
            for y in [CGFloat(0.005), 0.057] { box(x - 0.019 * u, top + y * u, 0.038, 0.038, 0.019, lamp) }
        }
    }
}

/// One yard sign with two faces, a circle on the light half and a square on the dark half, over a stretch of track.
private struct SwitchYardIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0xA758DE), Color(rgb: 0x692B95)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            func fill(_ points: [(CGFloat, CGFloat)], _ color: UInt32) {
                var p = Path()
                p.addLines(points.map { CGPoint(x: $0.0 * s, y: $0.1 * s) })
                p.closeSubpath()
                ctx.fill(p, with: .color(Color(rgb: color)))
            }
            // Track running across the foot of the tile: three sleepers under one rail.
            for x in [CGFloat(0.2), 0.44, 0.68] { fill([(x, 0.8), (x + 0.12, 0.8), (x + 0.12, 0.89), (x, 0.89)], 0x451965) }
            fill([(0.13, 0.74), (0.87, 0.74), (0.87, 0.81), (0.13, 0.81)], 0xE0C6F8)
            fill([(0.46, 0.6), (0.54, 0.6), (0.54, 0.74), (0.46, 0.74)], 0xE0C6F8)
            let face = CGRect(x: 0.24 * s, y: 0.12 * s, width: 0.52 * s, height: 0.52 * s)
            let sign = Path(roundedRect: face, cornerRadius: 0.09 * s, style: .continuous)
            ctx.fill(sign, with: .color(.white))
            var dark = Path()
            dark.addLines([CGPoint(x: face.maxX, y: face.minY), CGPoint(x: face.maxX, y: face.maxY), CGPoint(x: face.minX, y: face.maxY)])
            var half = ctx
            half.clip(to: sign)
            half.fill(dark, with: .color(Color(rgb: 0x451965)))
            ctx.stroke(sign, with: .color(.white), lineWidth: 0.035 * s)
            ctx.fill(Path(ellipseIn: CGRect(x: 0.29 * s, y: 0.17 * s, width: 0.19 * s, height: 0.19 * s)), with: .color(Color(rgb: 0x7F37B1)))
            ctx.fill(Path(CGRect(x: 0.53 * s, y: 0.41 * s, width: 0.165 * s, height: 0.165 * s)), with: .color(Color(rgb: 0xE7D0FD)))
        }
    }
}

struct RuleFlipLogic {
    enum Rule: CaseIterable, Equatable {
        case even, high, triple

        func test(_ digit: Int) -> Bool {
            switch self {
            case .even: digit % 2 == 0
            case .high: digit > 5
            case .triple: digit % 3 == 0
            }
        }

        var question: String {
            switch self {
            case .even: String(localized: "Even?")
            case .high: String(localized: "More than 5?")
            case .triple: String(localized: "Multiple of 3?")
            }
        }

        var symbol: String {
            switch self {
            case .even: "circle.grid.2x1.fill"
            case .high: "greaterthan.circle.fill"
            case .triple: "3.circle.fill"
            }
        }

        /// Deep enough for white text. Blue and violet also differ in lightness, for colour-blind players.
        var color: Color {
            switch self {
            case .even: Color(rgb: 0x1A6FBD)
            case .high: Color(rgb: 0xB85A00)
            case .triple: Color(rgb: 0x4F259A)
            }
        }
    }

    struct Trial: Equatable {
        var digit: Int
        var rule: Rule
        var answer: Bool { rule.test(digit) }
    }

    static let digits = [1, 2, 3, 4, 6, 7, 8, 9]

    static func rules(level: Int) -> [Rule] { level < 10 ? [.even, .high] : Rule.allCases }
    /// Fixed-length blocks of one rule at low levels; nil means the rule is drawn at random every trial.
    static func blockLength(level: Int) -> Int? { level < 3 ? 8 : level < 5 ? 5 : nil }
    static func deadline(level: Int) -> TimeInterval { max(1.4, 4.0 - 0.14 * Double(level - 1)) }

    private(set) var rule: Rule = .even
    private var left = 0
    private var lastDigit = 0

    mutating func next<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Trial {
        let rules = Self.rules(level: level)
        if let block = Self.blockLength(level: level) {
            if left <= 0 || !rules.contains(rule) {
                rule = rules.filter { $0 != rule }.randomElement(using: &rng)!
                left = block
            }
            left -= 1
        } else {
            rule = rules.randomElement(using: &rng)!
            left = 0
        }
        var digit = Self.digits.randomElement(using: &rng)!
        while digit == lastDigit { digit = Self.digits.randomElement(using: &rng)! }
        lastDigit = digit
        return Trial(digit: digit, rule: rule)
    }
}

struct RuleFlipView: View {
    let session: GameSession
    @State private var logic = RuleFlipLogic()
    @State private var rng = SystemRandomNumberGenerator()
    @State private var trial: RuleFlipLogic.Trial?
    @State private var trialID = 0
    @State private var start: TimeInterval = 0
    @State private var deadline: TimeInterval = 4

    var body: some View {
        VStack(spacing: 20) {
            FlexDeadlineBar(session: session, start: start, duration: deadline, tint: GameInfo.ruleFlip.ink)
            SwipeSurface(labels: [.left: "No", .right: "Yes"], tint: GameInfo.ruleFlip.ink,
                         isEnabled: trial != nil, id: trialID, onSwipe: { answer($0 == .right) }) {
                if let trial {
                    frame(trial)
                        .id(trialID)
                        .transition(.asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity), removal: .opacity))
                }
            }
            .accessibilityIdentifier("swipe.surface")
        }
        .padding(16)
        .task(id: trialID) {
            if trial == nil { deal(); return }
            // An answer in the same tick as the timeout must not also be charged as a miss.
            let id = trialID
            if await session.sleep(deadline), id == trialID {
                session.wrong()
                deal()
            }
        }
    }

    /// An enamel yard sign: the question on a solid colour band, the number on the plate below it.
    private func frame(_ t: RuleFlipLogic.Trial) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return VStack(spacing: 0) {
            VStack(spacing: 4) {
                Image(systemName: t.rule.symbol)
                    .font(.system(size: 30, weight: .bold))
                    .accessibilityHidden(true)
                Text(t.rule.question)
                    .font(Theme.title(28))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .accessibilityIdentifier("ruleFlip.rule")
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            // One height for every question, so the number never moves when the question changes.
            .frame(maxWidth: .infinity, minHeight: 126, maxHeight: 126)
            .background(Theme.gradient(t.rule.color))
            Text(verbatim: "\(t.digit)")
                .font(Theme.number(140))
                .frame(maxWidth: .infinity, minHeight: 214)
                .overlay {
                    // The painted inner line of an enamel sign.
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.14), lineWidth: 1.5)
                        .padding(14)
                }
                .accessibilityIdentifier("ruleFlip.digit")
        }
        .background(Theme.card)
        .clipShape(shape)
        .overlay(shape.strokeBorder(Theme.gradient(t.rule.color), lineWidth: 6))
        .overlay(shape.strokeBorder(.white.opacity(0.22), lineWidth: 1))
        .shadow(color: .black.opacity(0.18), radius: 12, y: 6)
        .frame(width: 250)
    }

    private func deal() {
        let t = logic.next(level: session.level, using: &rng)
        start = session.elapsed
        deadline = RuleFlipLogic.deadline(level: session.level)
        withAnimation(Theme.motion(.snappy(duration: 0.16))) {
            trial = t
            trialID += 1
        }
    }

    private func answer(_ yes: Bool) {
        guard let trial else { return }
        if yes == trial.answer { session.correct() } else { session.wrong() }
        deal()
    }
}

/// Shrinking bar for a per-trial deadline, driven by game time so it freezes while paused.
/// Kept as its own view so only it redraws on every clock tick. Also used by Opposite Day.
struct FlexDeadlineBar: View {
    let session: GameSession
    let start: TimeInterval
    let duration: TimeInterval
    var tint: Color = Area.flexibility.color

    var body: some View {
        let left = duration > 0 ? 1 - (session.elapsed - start) / duration : 0
        let fraction = min(max(left, 0), 1)
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.08))
                Capsule().fill(Theme.gradient(tint))
                    .frame(width: max(8, g.size.width * fraction))
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}
