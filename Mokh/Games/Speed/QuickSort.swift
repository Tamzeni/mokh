import SwiftUI

// Quick Sort - speed. Paradigm: speeded binary classification with rule switching.

extension GameInfo {
    static let quickSort = GameInfo(
        id: "quickSort",
        name: "Bin Blitz",
        area: .speed,
        tagline: "Fling every shape into the right bin.",
        symbol: "arrow.left.arrow.right",
        howTo: [
            HowToStep(symbol: "tray.2.fill", title: "Two bins",
                      text: "A bin waits on each side, showing what it takes. A shape appears in the middle."),
            HowToStep(symbol: "hand.draw.fill", title: "Sort it",
                      text: "Fling the shape left or right into its bin."),
            HowToStep(symbol: "arrow.triangle.swap", title: "Watch the rules",
                      text: "Later bins sort by colour, then by mixed rules. At higher levels the bins switch often, and glow when they do."),
        ],
        // ~70 sorts in 60 s (about 0.85 s each), ~65 correct at a mean level near 9: 65 x 10 x 9 = 5850
        refScore: 6000,
        makeView: { AnyView(QuickSortView(session: $0)) }
    )
}

struct QuickSortLogic {
    /// Indices into `Theme.shapes` and `Theme.palette`.
    struct Item: Equatable {
        var shape: Int
        var color: Int
    }

    enum Kind: Equatable { case shape, color, either, both }

    struct Rule: Equatable {
        var kind: Kind
        /// shape / color: the matching bin holds `a`, the other bin holds `b`.
        /// either / both: colour `a`, shape `b`; the other bin holds everything else.
        var a: Int
        var b: Int
        var matchOnLeft: Bool

        func matches(_ i: Item) -> Bool {
            switch kind {
            case .shape: i.shape == a
            case .color: i.color == a
            case .either: i.color == a || i.shape == b
            case .both: i.color == a && i.shape == b
            }
        }

        func goesLeft(_ i: Item) -> Bool { matches(i) == matchOnLeft }

        mutating func swapSides() {
            if kind == .shape || kind == .color { swap(&a, &b) } else { matchOnLeft.toggle() }
        }
    }

    struct Trial {
        var item: Item
        var rule: Rule
        var ruleChanged: Bool
        var goesLeft: Bool
    }

    private(set) var rule: Rule?
    private var remaining = 0

    static func kinds(level: Int) -> [Kind] {
        switch level {
        case ...3: [.shape]
        case 4...6: [.color]
        case 7...9: [.shape, .color]
        case 10...13: [.shape, .color, .either]
        default: [.shape, .color, .either, .both]
        }
    }

    static func shapeCount(level: Int) -> Int { min(3 + level / 3, 8) }
    static func colorCount(level: Int) -> Int { level < 4 ? 1 : min(2 + level / 4, 6) }

    /// Items sorted before the bins change.
    static func blockLength<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Int {
        switch level {
        case ..<10: 12
        case 10...14: Int.random(in: 4...7, using: &rng)
        default: Int.random(in: 3...5, using: &rng)
        }
    }

    static func makeRule<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Rule {
        let kinds = kinds(level: level)
        let kind = kinds[Int.random(in: 0..<kinds.count, using: &rng)]
        let ns = shapeCount(level: level), nc = colorCount(level: level)
        switch kind {
        case .shape:
            let a = Int.random(in: 0..<ns, using: &rng)
            return Rule(kind: kind, a: a, b: other(a, ns, &rng), matchOnLeft: true)
        case .color:
            let a = Int.random(in: 0..<nc, using: &rng)
            return Rule(kind: kind, a: a, b: other(a, nc, &rng), matchOnLeft: true)
        case .either, .both:
            return Rule(kind: kind, a: Int.random(in: 0..<nc, using: &rng), b: Int.random(in: 0..<ns, using: &rng),
                        matchOnLeft: Bool.random(using: &rng))
        }
    }

    /// A value in 0..<n different from x (n >= 2).
    private static func other<R: RandomNumberGenerator>(_ x: Int, _ n: Int, _ rng: inout R) -> Int {
        (x + Int.random(in: 1..<n, using: &rng)) % n
    }

    /// An item that falls in exactly one bin; matching and non-matching items are equally likely.
    static func item<R: RandomNumberGenerator>(for rule: Rule, level: Int, using rng: inout R) -> Item {
        let ns = shapeCount(level: level), nc = colorCount(level: level)
        let a = rule.a, b = rule.b
        switch rule.kind {
        case .shape:
            return Item(shape: Bool.random(using: &rng) ? a : b, color: Int.random(in: 0..<nc, using: &rng))
        case .color:
            return Item(shape: Int.random(in: 0..<ns, using: &rng), color: Bool.random(using: &rng) ? a : b)
        case .either:
            guard Bool.random(using: &rng) else { return Item(shape: other(b, ns, &rng), color: other(a, nc, &rng)) }
            switch Int.random(in: 0..<3, using: &rng) {
            case 0: return Item(shape: other(b, ns, &rng), color: a)
            case 1: return Item(shape: b, color: other(a, nc, &rng))
            default: return Item(shape: b, color: a)
            }
        case .both:
            if Bool.random(using: &rng) { return Item(shape: b, color: a) }
            switch Int.random(in: 0..<3, using: &rng) {
            case 0: return Item(shape: other(b, ns, &rng), color: a)
            case 1: return Item(shape: b, color: other(a, nc, &rng))
            default: return Item(shape: other(b, ns, &rng), color: other(a, nc, &rng))
            }
        }
    }

    mutating func next<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Trial {
        var changed = false
        let kinds = Self.kinds(level: level)
        if rule == nil || remaining <= 0 || !kinds.contains(rule!.kind) {
            var r = Self.makeRule(level: level, using: &rng)
            if let old = rule {
                changed = true
                if level >= 10, kinds.contains(old.kind), Bool.random(using: &rng) {
                    r = old
                    r.swapSides()
                } else if r == old {
                    r.swapSides()
                }
            }
            rule = r
            remaining = Self.blockLength(level: level, using: &rng)
        }
        remaining -= 1
        let r = rule!
        let item = Self.item(for: r, level: level, using: &rng)
        return Trial(item: item, rule: r, ruleChanged: changed, goesLeft: r.goesLeft(item))
    }
}

struct QuickSortView: View {
    let session: GameSession
    @State private var logic = QuickSortLogic()
    @State private var rng = SystemRandomNumberGenerator()
    @State private var trial: QuickSortLogic.Trial?
    @State private var ready = false
    @State private var trialID = 0
    @State private var dealtAt: TimeInterval = 0
    /// Bumped when a fling is ignored, so the card snaps back instead of staying off-screen.
    @State private var resets = 0

    private var cue: Bool { trial?.ruleChanged == true }

    var body: some View {
        VStack(spacing: 16) {
            Text(cue ? "New rules!" : "Fling the shape into its bin")
                .font(Theme.body(16).weight(cue ? .heavy : .semibold))
                .foregroundStyle(cue ? Color.white : Color.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(cue ? AnyShapeStyle(Theme.gradient(Area.speed.color)) : AnyShapeStyle(Area.speed.color.opacity(0.14)),
                            in: Capsule())
                .overlay(Capsule().strokeBorder(cue ? Color.white.opacity(0.22) : Area.speed.color.opacity(0.25), lineWidth: 1))
            ZStack {
                // The bins sit at the side the card is flung toward.
                if let rule = trial?.rule {
                    HStack(spacing: 0) {
                        QuickSortBin(rule: rule, matching: rule.matchOnLeft, highlight: cue)
                        Spacer(minLength: 0)
                        QuickSortBin(rule: rule, matching: !rule.matchOnLeft, highlight: cue)
                    }
                    .scaleEffect(cue && !ready ? 1.05 : 1)
                    .animation(Theme.motion(.snappy(duration: 0.2)), value: ready)
                }
                SwipeSurface(tint: Area.speed.color, isEnabled: ready, id: [trialID, resets],
                             onSwipe: { answer(left: $0 == .left) }) {
                    if ready, let item = trial?.item {
                        let hue = Theme.palette[item.color]
                        let s = RoundedRectangle(cornerRadius: 24, style: .continuous)
                        Image(systemName: Theme.shapes[item.shape])
                            .font(.system(size: 76))
                            .foregroundStyle(Theme.gradient(hue))
                            .shadow(color: hue.deep.opacity(0.35), radius: 4, y: 3)
                            .frame(width: 130, height: 130)
                            .background {
                                s.fill(Theme.card)
                                    .overlay(alignment: .topTrailing) {
                                        Circle().fill(Area.speed.color.opacity(0.08)).frame(width: 80, height: 80).offset(x: 30, y: -30)
                                    }
                                    .clipShape(s)
                                    .overlay(s.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                                    .shadow(color: .black.opacity(0.12), radius: 12, y: 6)
                            }
                            .id(trialID)
                            .transition(.asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity), removal: .opacity))
                    }
                }
                .accessibilityIdentifier("swipe.surface")
            }
        }
        .padding(16)
        .onAppear { if trial == nil { deal() } }
        .task(id: trialID) {
            guard !ready else { return }
            if await session.sleep(0.3) { withAnimation(Theme.motion(.snappy(duration: 0.15))) { ready = true } }
        }
    }

    private func deal() {
        let t = logic.next(level: session.level, using: &rng)
        withAnimation(Theme.motion(.spring(duration: 0.15, bounce: 0.35))) {
            trial = t
            ready = !t.ruleChanged
            trialID += 1
        }
        dealtAt = session.elapsed
    }

    private func answer(left: Bool) {
        // A second answer straight after a deal was meant for the item before it.
        guard ready, let trial, session.elapsed - dealtAt >= 0.15 else { resets += 1; return }
        if left == trial.goesLeft { session.correct() } else { session.wrong() }
        deal()
    }
}

private struct QuickSortBin: View {
    let rule: QuickSortLogic.Rule
    let matching: Bool
    let highlight: Bool

    var body: some View {
        let tint = Area.speed.color
        VStack(spacing: 6) { content }
            .padding(8)
            .frame(width: 104)
            .frame(minHeight: 220)
            .background {
                // A tray: card colour with a tint wash from the top, so the bins read as places to drop into.
                Theme.shape.fill(Theme.card)
                    .overlay(LinearGradient(colors: [tint.opacity(highlight ? 0.18 : 0.07), .clear],
                                            startPoint: .top, endPoint: .bottom))
                    .clipShape(Theme.shape)
                    .shadow(color: highlight ? tint.opacity(0.35) : .black.opacity(0.08), radius: 10, y: 4)
            }
            .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
            .overlay(Theme.shape.strokeBorder(Theme.gradient(tint), lineWidth: highlight ? 3 : 0))
    }

    @ViewBuilder private var content: some View {
        switch (rule.kind, matching) {
        case (.shape, _):
            shape(matching ? rule.a : rule.b, size: 56)
        case (.color, _):
            chip(matching ? rule.a : rule.b)
        case (.either, true), (.both, true):
            chip(rule.a)
            Text(rule.kind == .either ? "or" : "and")
                .font(Theme.body(15))
                .foregroundStyle(.secondary)
            shape(rule.b, size: 36)
        default:
            Text("Anything else")
                .font(Theme.body(17).weight(.bold))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private func shape(_ i: Int, size: CGFloat) -> some View {
        Image(systemName: Theme.shapes[i])
            .font(.system(size: size))
            .foregroundStyle(.primary)
            .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
    }

    private func chip(_ i: Int) -> some View {
        Text(Theme.paletteNames[i])
            .font(Theme.body(15).weight(.heavy))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.18), radius: 1, y: 1)
            .padding(.horizontal, 8)
            .padding(.vertical, 8)
            .background(Theme.gradient(Theme.palette[i]), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.22), lineWidth: 1))
            .shadow(color: Theme.palette[i].opacity(0.35), radius: 4, y: 2)
    }
}
