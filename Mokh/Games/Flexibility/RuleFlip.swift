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
        makeView: { AnyView(RuleFlipView(session: $0)) }
    )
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
            case .even: "EVEN?"
            case .high: "MORE THAN 5?"
            case .triple: "MULTIPLE OF 3?"
            }
        }

        var symbol: String {
            switch self {
            case .even: "circle.grid.2x1.fill"
            case .high: "greaterthan.circle.fill"
            case .triple: "3.circle.fill"
            }
        }

        var color: Color {
            switch self {
            case .even: Theme.palette[1]
            case .high: Theme.palette[5]
            case .triple: Theme.palette[4]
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
            FlexDeadlineBar(session: session, start: start, duration: deadline)
            SwipeSurface(labels: [.left: "No", .right: "Yes"], tint: Area.flexibility.color,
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

    private func frame(_ t: RuleFlipLogic.Trial) -> some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        return VStack(spacing: 0) {
            Label(t.rule.question, systemImage: t.rule.symbol)
                .font(Theme.title(24))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.2), radius: 1, y: 1)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 10)
                .padding(.vertical, 14)
                // The rule colour as a lit band with two soft circles, like the home cards.
                .background {
                    ZStack {
                        Theme.gradient(t.rule.color)
                        Circle().fill(.white.opacity(0.14)).frame(width: 90).offset(x: 100, y: -26)
                        Circle().fill(.white.opacity(0.10)).frame(width: 50).offset(x: -92, y: 22)
                    }
                }
                .clipped()
                .accessibilityIdentifier("ruleFlip.rule")
            Text("\(t.digit)")
                .font(Theme.number(150))
                .shadow(color: .black.opacity(0.12), radius: 3, y: 3)
                .frame(maxWidth: .infinity, minHeight: 280)
                .accessibilityIdentifier("ruleFlip.digit")
        }
        .background(Theme.card)
        .clipShape(shape)
        .overlay(shape.strokeBorder(Theme.gradient(t.rule.color), lineWidth: 6))
        .shadow(color: t.rule.color.opacity(0.3), radius: 14, y: 8)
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

    var body: some View {
        let left = duration > 0 ? 1 - (session.elapsed - start) / duration : 0
        let fraction = min(max(left, 0), 1)
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.08))
                Capsule().fill(Theme.gradient(Area.flexibility.color))
                    .frame(width: max(8, g.size.width * fraction))
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}
