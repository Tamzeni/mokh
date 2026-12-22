import SwiftUI

// Hold Fire - attention. Paradigm: go/no-go (response inhibition).

extension GameInfo {
    static let holdFire = GameInfo(
        id: "holdFire",
        name: String(localized: "Hair Trigger"),
        area: .attention,
        tagline: String(localized: "Tap fast. Hold fire on the exceptions."),
        symbol: "hand.raised.fill",
        howTo: [
            HowToStep(symbol: "hand.tap.fill", title: String(localized: "Tap to fire"),
                      text: String(localized: "Shapes pop up one at a time. Tap anywhere before each one vanishes.")),
            HowToStep(symbol: "hand.raised.fill", title: String(localized: "Hold on the exception"),
                      text: String(localized: "The rule at the top names what to let pass. When one shows up, do nothing.")),
            HowToStep(symbol: "arrow.triangle.2.circlepath", title: String(localized: "Watch the rule"),
                      text: String(localized: "It speeds up, throws in look-alikes and two-part rules, and the rule can switch. A new rule shows at the top.")),
        ],
        refScore: 7600, // ~83 trials of ~0.72 s, ~76 correct at a mean level of ~10: 76 x 10 x 10
        makeView: { AnyView(HoldFireView(session: $0)) }
    )
}

struct HoldFireLogic {
    struct Item: Equatable {
        var shape: Int
        var color: Int
    }

    /// The no-go set: items matching the rule must not be tapped.
    enum Rule: Equatable {
        case color(Int)
        case shape(Int)
        case both(shape: Int, color: Int)

        var isConjunction: Bool { if case .both = self { true } else { false } }

        func isNoGo(_ item: Item) -> Bool {
            switch self {
            case .color(let c): item.color == c
            case .shape(let s): item.shape == s
            case .both(let s, let c): item.shape == s && item.color == c
            }
        }

        var text: String {
            switch self {
            case .color(let c): "anything \(HoldFireLogic.colorName(c))"
            case .shape(let s): "all \(HoldFireLogic.shapeNames[s])"
            case .both(let s, let c): "\(HoldFireLogic.colorName(c)) \(HoldFireLogic.shapeNames[s])"
            }
        }
    }

    struct Trial {
        var item: Item
        var isGo: Bool
        var rule: Rule
        /// True when this trial starts a new rule (not for the very first rule).
        var ruleChanged: Bool
    }

    static let shapes = ["circle.fill", "square.fill", "triangle.fill", "diamond.fill",
                         "hexagon.fill", "star.fill", "seal.fill", "pentagon.fill"]
    static let shapeNames = ["circles", "squares", "triangles", "diamonds",
                             "hexagons", "stars", "badges", "pentagons"]
    /// Nearest-looking other shape: circle-badge, square-diamond, triangle-star, hexagon-pentagon.
    static let lookalikeShape = [6, 3, 5, 1, 7, 2, 0, 4]
    /// Nearest-looking other colour, indexed like `Theme.palette`.
    static let lookalikeColor = [5, 4, 5, 1, 1, 0]
    static let goShare = 0.75

    static func colorName(_ c: Int) -> String { Theme.paletteNames[c].lowercased() }
    /// 1.1 s at level 1 down to 0.45 s at level 20.
    static func window(level: Int) -> TimeInterval { 1.1 - 0.65 * Double(min(max(level, 1), 20) - 1) / 19 }
    static func lookalikeChance(level: Int) -> Double { level < 3 ? 0 : min(0.6, 0.04 * Double(level)) }
    static func conjunction(level: Int) -> Bool { level >= 7 }
    static func switching(level: Int) -> Bool { level >= 10 }

    private(set) var rule: Rule?
    private var untilChange = 0

    mutating func next<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Trial {
        let wantsBoth = Self.conjunction(level: level)
        var changed = false
        if rule == nil || rule?.isConjunction != wantsBoth || (Self.switching(level: level) && untilChange <= 0) {
            let old = rule
            var r: Rule
            repeat { r = Self.makeRule(conjunction: wantsBoth, using: &rng) } while r == old
            rule = r
            changed = old != nil
            untilChange = Int.random(in: 8...14, using: &rng)
        }
        untilChange -= 1
        let rule = self.rule!
        let isGo = Double.random(in: 0..<1, using: &rng) < Self.goShare
        let item = isGo ? Self.goItem(for: rule, level: level, using: &rng) : Self.noGoItem(for: rule, using: &rng)
        return Trial(item: item, isGo: isGo, rule: rule, ruleChanged: changed)
    }

    static func makeRule<R: RandomNumberGenerator>(conjunction: Bool, using rng: inout R) -> Rule {
        let s = Int.random(in: 0..<shapes.count, using: &rng)
        let c = Int.random(in: 0..<Theme.palette.count, using: &rng)
        if conjunction { return .both(shape: s, color: c) }
        return Bool.random(using: &rng) ? .color(c) : .shape(s)
    }

    static func randomItem<R: RandomNumberGenerator>(using rng: inout R) -> Item {
        Item(shape: Int.random(in: 0..<shapes.count, using: &rng),
             color: Int.random(in: 0..<Theme.palette.count, using: &rng))
    }

    static func noGoItem<R: RandomNumberGenerator>(for rule: Rule, using rng: inout R) -> Item {
        var item = randomItem(using: &rng)
        switch rule {
        case .color(let c): item.color = c
        case .shape(let s): item.shape = s
        case .both(let s, let c): item = Item(shape: s, color: c)
        }
        return item
    }

    /// A go item; with a level-dependent chance it is a look-alike of the no-go set.
    static func goItem<R: RandomNumberGenerator>(for rule: Rule, level: Int, using rng: inout R) -> Item {
        let lookalike = Double.random(in: 0..<1, using: &rng) < lookalikeChance(level: level)
        var item: Item
        repeat {
            item = randomItem(using: &rng)
            guard lookalike else { continue }
            switch rule {
            case .color(let c): item.color = lookalikeColor[c]
            case .shape(let s): item.shape = lookalikeShape[s]
            case .both(let s, let c):
                // Shares exactly one feature with the no-go item.
                if Bool.random(using: &rng) { item.shape = s } else { item.color = c }
            }
        } while rule.isNoGo(item)
        return item
    }
}

struct HoldFireView: View {
    let session: GameSession
    @State private var logic = HoldFireLogic()
    @State private var rng = SystemRandomNumberGenerator()
    @State private var rule: HoldFireLogic.Rule?
    @State private var trial: HoldFireLogic.Trial?
    @State private var window: TimeInterval = 1.1
    @State private var newRule = false
    @State private var ruleCount = 0
    @State private var shown = 0
    @State private var serial = 0
    @State private var touchStart: CGPoint?

    var body: some View {
        VStack(spacing: 16) {
            ruleBanner
            ZStack {
                if let trial {
                    let c = Theme.palette[trial.item.color]
                    Image(systemName: HoldFireLogic.shapes[trial.item.shape])
                        .font(.system(size: 130))
                        .foregroundStyle(Theme.gradient(c))
                        .shadow(color: c.deep.opacity(0.35), radius: 8, y: 5)
                        // A soft pool of its own colour underneath. A radial gradient, not a blur.
                        .background {
                            Circle()
                                .fill(RadialGradient(colors: [c.opacity(0.22), .clear], center: .center,
                                                     startRadius: 0, endRadius: 130))
                                .frame(width: 260, height: 260)
                        }
                        .id(shown)
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Tap area")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("answer.tap")
            Text("Tap anywhere")
                .font(Theme.body(15))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(Area.attention.color.opacity(0.10), in: Capsule())
        }
        .padding(16)
        .contentShape(Rectangle())
        // Fires on touch down, so reaction time is not padded by the lift.
        .gesture(DragGesture(minimumDistance: 0).onChanged { v in
            guard v.startLocation != touchStart else { return }
            touchStart = v.startLocation
            tap()
        }.onEnded { _ in touchStart = nil })
        .sensoryFeedback(.warning, trigger: ruleCount)
        .task(id: serial) { await step() }
    }

    private var ruleBanner: some View {
        HStack(spacing: 14) {
            if let rule {
                ruleIcon(rule)
                    .font(.system(size: 26, weight: .semibold))
                    .shadow(color: .black.opacity(0.15), radius: 1.5, y: 1)
                    .frame(width: 48, height: 48)
                    .background(Color.primary.opacity(0.06), in: Circle())
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(newRule ? "NEW RULE - tap everything except" : "Tap everything except")
                    .font(Theme.text(.caption, .heavy))
                    .foregroundStyle(newRule ? Area.attention.ink : .secondary)
                Text(rule?.text ?? " ")
                    .font(Theme.title(24))
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .card()
        .overlay {
            Theme.shape.strokeBorder(Theme.gradient(Area.attention.color), lineWidth: newRule ? 4 : 0)
        }
        // A new rule glows in the area colour.
        .shadow(color: Area.attention.color.opacity(newRule ? 0.45 : 0), radius: 12, y: 4)
        .scaleEffect(newRule ? 1.04 : 1)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("holdFire.rule")
    }

    @ViewBuilder private func ruleIcon(_ rule: HoldFireLogic.Rule) -> some View {
        switch rule {
        case .color(let c):
            Image(systemName: "paintbrush.pointed.fill").foregroundStyle(Theme.gradient(Theme.palette[c]))
        case .shape(let s):
            Image(systemName: HoldFireLogic.shapes[s]).foregroundStyle(Theme.gradient(Color(.systemGray)))
        case .both(let s, let c):
            Image(systemName: HoldFireLogic.shapes[s]).foregroundStyle(Theme.gradient(Theme.palette[c]))
        }
    }

    private func tap() {
        guard let trial else { return }
        if trial.isGo { session.correct() } else { session.wrong() }
        clear()
    }

    private func clear() {
        withAnimation(Theme.motion(.snappy(duration: 0.08))) { trial = nil }
        serial += 1
    }

    private func step() async {
        if let trial {
            let s = serial
            guard await session.sleep(window), serial == s else { return }
            // No tap in time: a miss on go, a correct hold on no-go.
            if trial.isGo { session.wrong() } else { session.correct() }
            clear()
            return
        }
        guard await session.sleep(0.2) else { return }
        let level = session.level
        let t = logic.next(level: level, using: &rng)
        // The first rule is announced too, before item 1 appears.
        if t.ruleChanged || rule == nil {
            withAnimation(Theme.motion(.snappy)) {
                rule = t.rule
                newRule = true
            }
            ruleCount += 1
            guard await session.sleep(1.0) else { return }
        }
        rule = t.rule
        window = HoldFireLogic.window(level: level)
        withAnimation(Theme.motion(.snappy(duration: 0.1))) {
            newRule = false
            trial = t
            shown += 1
        }
        serial += 1
    }
}
