import SwiftUI

// Shape Shift - flexibility. Paradigm: hidden-rule card sorting with silent rule changes.

extension GameInfo {
    static let shapeShift = GameInfo(
        id: "shapeShift",
        name: String(localized: "Rule Hunt"),
        area: .flexibility,
        tagline: String(localized: "Crack the hidden rule. Then crack it again."),
        symbol: "square.stack.3d.up.fill",
        howTo: [
            HowToStep(symbol: "square.stack.3d.up.fill", title: String(localized: "Sort the card"),
                      text: String(localized: "Drag the card onto its pile, or tap the pile. It matches one pile by shape, one by colour and one by count.")),
            HowToStep(symbol: "questionmark.circle.fill", title: String(localized: "Crack the rule"),
                      text: String(localized: "Nobody tells you the rule. Read the Right and Wrong after each sort.")),
            HowToStep(symbol: "arrow.triangle.2.circlepath", title: String(localized: "It changes"),
                      text: String(localized: "After a run of right sorts, the rule switches without warning. The first miss after a switch is free.")),
        ],
        // ~42 sorts at ~1.4 s, ~7 rule changes (7 free misses) and ~4 real misses -> ~31 scored, level peaks near 7:
        // average level ~4 -> 31 x 10 x 4 = 1240
        refScore: 1300,
        makeView: { AnyView(ShapeShiftView(session: $0)) }
    )
}

struct ShapeShiftLogic {
    enum Rule: CaseIterable, Equatable { case shape, color, count }

    struct Card: Equatable {
        var shape: Int
        var color: Int
        var count: Int

        func value(_ rule: Rule) -> Int {
            switch rule {
            case .shape: shape
            case .color: color
            case .count: count
            }
        }
    }

    struct Result: Equatable {
        let isRight: Bool
        /// False for the very first sort and for a miss right after a silent rule change.
        let scored: Bool
    }

    /// Uses the first few entries of `Theme.shapes` (clearly different silhouettes).
    static let shapeNames = ["circle", "square", "triangle", "diamond", "star"]

    static func pileCount(level: Int) -> Int { level < 8 ? 3 : 4 }

    static func runRange(level: Int) -> ClosedRange<Int> {
        switch level {
        case ..<6: 4...7
        case ..<12: 4...6
        case ..<16: 3...5
        default: 3...4
        }
    }

    private(set) var piles: [Card] = []
    private(set) var card = Card(shape: 0, color: 0, count: 1)
    private(set) var rule: Rule
    private(set) var run = 0
    private(set) var runTarget: Int
    private var sorts = 0
    private var justChanged = false

    init<R: RandomNumberGenerator>(level: Int, using rng: inout R) {
        rule = Rule.allCases.randomElement(using: &rng)!
        runTarget = Int.random(in: Self.runRange(level: level), using: &rng)
        deal(level: level, using: &rng)
    }

    var answer: Int { pileIndex(matching: rule) }

    func pileIndex(matching rule: Rule) -> Int {
        piles.firstIndex { $0.value(rule) == card.value(rule) }!
    }

    mutating func deal<R: RandomNumberGenerator>(level: Int, using rng: inout R) {
        let n = Self.pileCount(level: level)
        if piles.count != n {
            let shapes = Array(0..<Self.shapeNames.count).shuffled(using: &rng)
            let colors = Array(0..<Theme.palette.count).shuffled(using: &rng)
            let counts = Array(1...n).shuffled(using: &rng)
            piles = (0..<n).map { Card(shape: shapes[$0], color: colors[$0], count: counts[$0]) }
        }
        // Each dimension points at a different pile, so every pile choice has one meaning.
        let who = Array(piles.indices).shuffled(using: &rng)
        card = Card(shape: piles[who[0]].shape, color: piles[who[1]].color, count: piles[who[2]].count)
    }

    mutating func sort<R: RandomNumberGenerator>(pile: Int, level: Int, using rng: inout R) -> Result {
        let isRight = pile == answer
        let neutral = sorts == 0 || (justChanged && !isRight)
        sorts += 1
        justChanged = false
        if isRight {
            run += 1
            if run >= runTarget {
                rule = Rule.allCases.filter { $0 != rule }.randomElement(using: &rng)!
                run = 0
                runTarget = Int.random(in: Self.runRange(level: level), using: &rng)
                justChanged = true
            }
        } else {
            run = 0
        }
        deal(level: level, using: &rng)
        return Result(isRight: isRight, scored: !neutral)
    }
}

struct ShapeShiftView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var logic: ShapeShiftLogic?
    @State private var cardID = 0
    @State private var last: ShapeShiftLogic.Result?
    @State private var lastID = 0
    @State private var drag: CGSize = .zero
    @State private var hover: Int?
    @State private var pileFrames: [Int: CGRect] = [:]

    private static let space = "shapeShift"

    var body: some View {
        VStack(spacing: 16) {
            Text("Drag the card to its pile.")
                .font(Theme.body(15))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(Area.flexibility.color.opacity(0.12), in: Capsule())
            Spacer(minLength: 0)
            if let logic {
                let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
                ShapeShiftFace(card: logic.card, size: 48)
                    .frame(width: 200, height: 230)
                    .background(Theme.card, in: shape)
                    .overlay(shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                    .shadow(color: .black.opacity(0.14), radius: 12, y: 6)
                    .scaleEffect(hover == nil ? 1 : 0.85)
                    .offset(drag)
                    .gesture(cardDrag)
                    .id(cardID)
                    .transition(.asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity),
                                            removal: .scale(scale: 0.5).combined(with: .opacity)))
                    .zIndex(1)
                    .accessibilityIdentifier("shapeShift.card")
            }
            feedback.frame(height: 30)
            Spacer(minLength: 0)
            if let logic {
                HStack(spacing: 10) {
                    ForEach(Array(logic.piles.enumerated()), id: \.offset) { i, pile in
                        let lit = hover == i
                        Button { sort(i) } label: {
                            ShapeShiftFace(card: pile, size: 24)
                        }
                        .buttonStyle(ShapeShiftPileStyle(lit: lit))
                        .accessibilityIdentifier("pile.\(i)")
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { pileFrames[i] = $0 }
                    }
                }
            }
        }
        .padding(16)
        .coordinateSpace(.named(Self.space))
        .task {
            if logic == nil { logic = ShapeShiftLogic(level: session.level, using: &rng) }
        }
    }

    /// Free drag: the card follows the finger, the pile under the finger lights up,
    /// letting go over a pile sorts to it and anywhere else springs the card back.
    private var cardDrag: some Gesture {
        DragGesture(coordinateSpace: .named(Self.space))
            .onChanged { v in
                drag = v.translation
                hover = pile(at: v.location)
            }
            .onEnded { v in
                if let target = pile(at: v.location) {
                    var t = Transaction()
                    t.disablesAnimations = true
                    withTransaction(t) {
                        drag = .zero
                        hover = nil
                    }
                    sort(target)
                } else {
                    hover = nil
                    withAnimation(Theme.motion(.spring(duration: 0.3, bounce: 0.35))) { drag = .zero }
                }
            }
    }

    private func pile(at p: CGPoint) -> Int? {
        logic?.piles.indices.first { pileFrames[$0]?.contains(p) == true }
    }

    @ViewBuilder private var feedback: some View {
        if let last {
            let c = last.isRight ? Theme.good : Theme.bad
            let a: CGFloat = last.isRight || Theme.reduceMotion ? 0 : 7
            Label(last.isRight ? "Right" : "Wrong", systemImage: last.isRight ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(Theme.title(20))
                .foregroundStyle(c)
                .padding(.horizontal, 14)
                .padding(.vertical, 2)
                .background(c.opacity(0.14), in: Capsule())
                // Plays once as each new result appears: a Wrong shakes, a Right just pops in.
                .keyframeAnimator(initialValue: CGFloat(0), repeating: false) { content, x in
                    content.offset(x: x)
                } keyframes: { _ in
                    KeyframeTrack {
                        LinearKeyframe(a, duration: 0.04)
                        LinearKeyframe(-a, duration: 0.06)
                        LinearKeyframe(a / 2, duration: 0.05)
                        LinearKeyframe(0, duration: 0.04)
                    }
                }
                .id(lastID)
                .transition(.scale(scale: 0.8).combined(with: .opacity))
                .accessibilityIdentifier("shapeShift.feedback")
        }
    }

    private func sort(_ pile: Int) {
        guard var l = logic else { return }
        let r = l.sort(pile: pile, level: session.level, using: &rng)
        if r.scored { if r.isRight { session.correct() } else { session.wrong() } }
        // Piles follow the level after scoring, so redeal if correct()/wrong() moved it across a pile-count step.
        if ShapeShiftLogic.pileCount(level: session.level) != l.piles.count { l.deal(level: session.level, using: &rng) }
        withAnimation(Theme.motion(.snappy(duration: 0.18))) {
            logic = l
            last = r
            lastID += 1
            cardID += 1
        }
    }
}

private struct ShapeShiftFace: View {
    let card: ShapeShiftLogic.Card
    let size: CGFloat

    var body: some View {
        let rows = card.count <= 2 ? [card.count] : card.count == 3 ? [1, 2] : [2, 2]
        VStack(spacing: size * 0.3) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, n in
                HStack(spacing: size * 0.3) {
                    ForEach(0..<n, id: \.self) { _ in
                        Image(systemName: Theme.shapes[card.shape]).font(.system(size: size))
                    }
                }
            }
        }
        // Lit-to-deep steps of the same hue only, so the colour still reads at a glance.
        .foregroundStyle(Theme.gradient(Theme.palette[card.color]))
        // One shadow per face, not one per symbol.
        .compositingGroup()
        .shadow(color: .black.opacity(0.15), radius: 1.5, y: 1.5)
        .accessibilityElement()
        .accessibilityLabel("\(card.count) \(Theme.paletteNames[card.color].lowercased()) \(ShapeShiftLogic.shapeNames[card.shape])")
    }
}

/// A pile is a raised tile on a darker lip that it sinks into when pressed, and glows while the card hovers over it.
/// Face plus lip keep the old 120 pt minimum height, so the tap and drop targets are unchanged.
private struct ShapeShiftPileStyle: ButtonStyle {
    let lit: Bool

    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        let tint = Area.flexibility.color
        configuration.label
            .frame(maxWidth: .infinity, minHeight: 116)
            .background(Theme.card, in: shape)
            .overlay(shape.strokeBorder(lit ? AnyShapeStyle(Theme.gradient(tint)) : AnyShapeStyle(Color.primary.opacity(0.1)),
                                        lineWidth: lit ? 3 : 1))
            .offset(y: down ? 4 : 0)
            .background(Color(.systemGray3), in: shape.offset(y: 4))
            .padding(.bottom, 4)
            .shadow(color: lit ? tint.opacity(0.45) : .black.opacity(0.08), radius: lit ? 10 : 4, y: 3)
            .contentShape(shape)
            .scaleEffect(lit ? 1.05 : 1)
            .animation(Theme.motion(.snappy(duration: 0.12)), value: lit)
            .animation(.snappy(duration: 0.1), value: down)
    }
}
